import Foundation
import CryptoKit
#if canImport(Darwin)
import Darwin
#endif

/// Connection settings for a minimal SSH client. Only what Toolbox needs:
/// key exchange with curve25519-sha256, an ssh-ed25519 host key and
/// aes128-gcm@openssh.com. No shell, only one command per connection.
struct SSHConnectionConfiguration {
    var host: String
    var port: Int = 22
    var username: String
    var password: String?
    var privateKey: String?
}

enum SSHFailure: LocalizedError {
    case invalidConfiguration(String)
    case connection(String)
    case hostKey(String)
    case authentication(String)
    case protocolFailure(String)
    case command(String)

    var errorDescription: String? {
        switch self {
        case .invalidConfiguration(let detail), .connection(let detail), .hostKey(let detail),
             .authentication(let detail), .protocolFailure(let detail), .command(let detail):
            return detail
        }
    }
}

/// Result of a remote command.
struct SSHCommandResult {
    var exitStatus: UInt32
    var standardOutput: String
    var standardError: String
}

/// Small blocking SSH-2 client written with CryptoKit only. It supports
/// password and ssh-ed25519 key login and runs one command per connection.
/// Use it from a background task, never from the main thread.
final class SSHClient {
    private let configuration: SSHConnectionConfiguration
    private let queue = DispatchQueue(label: "toolbox.ssh.socket")
    private var descriptor: Int32 = -1
    private var reader = SSHByteReader()

    private var inboundCipher: SSHCipher?
    private var outboundCipher: SSHCipher?
    private var inboundSequence: UInt32 = 0
    private var outboundSequence: UInt32 = 0

    private static let clientVersion = "SSH-2.0-Toolbox_1.0"

    init(configuration: SSHConnectionConfiguration) {
        self.configuration = configuration
    }

    deinit {
        closeConnection()
    }

    private func closeConnection() {
        if descriptor >= 0 {
            close(descriptor)
            descriptor = -1
        }
    }

    // MARK: - Command

    func run(_ command: String) throws -> SSHCommandResult {
        defer { closeConnection() }

        try connect()
        try handshake()
        try authenticate()
        let channel = try openSession()
        return try execute(command, on: channel)
    }

    // MARK: - Socket

    private func connect() throws {
        let host = configuration.host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !host.isEmpty, !host.contains(where: \.isWhitespace) else {
            throw SSHFailure.connection(String(localized: "Enter a valid host name or IP address."))
        }
        guard (1...65535).contains(configuration.port) else {
            throw SSHFailure.connection(String(localized: "Enter a valid SSH port (1–65535)."))
        }

        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        hints.ai_socktype = SOCK_STREAM
        hints.ai_protocol = IPPROTO_TCP

        var resolved: UnsafeMutablePointer<addrinfo>?
        let service = String(configuration.port)
        let status = getaddrinfo(host, service, &hints, &resolved)
        guard status == 0, let first = resolved else {
            throw SSHFailure.connection(
                String(format: String(localized: "Could not resolve the host name %@."), host)
            )
        }
        defer { freeaddrinfo(resolved) }

        var lastError = String(localized: "Connection refused")
        var pointer: UnsafeMutablePointer<addrinfo>? = first
        while let candidate = pointer {
            let address = candidate.pointee
            let fd = socket(address.ai_family, address.ai_socktype, address.ai_protocol)
            if fd < 0 {
                lastError = String(cString: strerror(errno))
                pointer = address.ai_next
                continue
            }

            var noSignal: Int32 = 1
            setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &noSignal, socklen_t(MemoryLayout<Int32>.size))

            let flags = fcntl(fd, F_GETFL, 0)
            _ = fcntl(fd, F_SETFL, flags | O_NONBLOCK)

            let result = Darwin.connect(fd, address.ai_addr, address.ai_addrlen)
            if result == 0 {
                _ = fcntl(fd, F_SETFL, flags)
                descriptor = fd
                break
            }

            if errno == EINPROGRESS {
                var pollDescriptor = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                let ready = poll(&pollDescriptor, 1, 10_000)
                if ready > 0 {
                    var socketError: Int32 = 0
                    var length = socklen_t(MemoryLayout<Int32>.size)
                    getsockopt(fd, SOL_SOCKET, SO_ERROR, &socketError, &length)
                    if socketError == 0 {
                        _ = fcntl(fd, F_SETFL, flags)
                        descriptor = fd
                        break
                    }
                    lastError = String(cString: strerror(socketError))
                } else if ready == 0 {
                    lastError = String(localized: "Connection timed out")
                } else {
                    lastError = String(cString: strerror(errno))
                }
            } else {
                lastError = String(cString: strerror(errno))
            }

            close(fd)
            pointer = address.ai_next
        }

        guard descriptor >= 0 else {
            throw SSHFailure.connection(lastError)
        }

        var timeout = timeval(tv_sec: 20, tv_usec: 0)
        setsockopt(descriptor, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(descriptor, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
    }

    private func readSome() throws -> Data {
        var buffer = [UInt8](repeating: 0, count: 16384)
        while true {
            let count = recv(descriptor, &buffer, buffer.count, 0)
            if count > 0 {
                return Data(buffer[0..<count])
            }
            if count == 0 {
                throw SSHFailure.connection(String(localized: "The connection was closed by the remote device."))
            }
            if errno == EINTR { continue }
            if errno == EAGAIN || errno == EWOULDBLOCK {
                throw SSHFailure.connection(String(localized: "The connection timed out."))
            }
            throw SSHFailure.connection(String(cString: strerror(errno)))
        }
    }

    private func writeAll(_ data: Data) throws {
        var offset = 0
        try data.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            while offset < data.count {
                let sent = send(descriptor, base.advanced(by: offset), data.count - offset, 0)
                if sent > 0 {
                    offset += sent
                } else if sent < 0, errno == EINTR {
                    continue
                } else {
                    throw SSHFailure.connection(String(cString: strerror(errno)))
                }
            }
        }
    }

    private func readExactly(_ count: Int) throws -> Data {
        guard count >= 0 else { throw SSHFailure.protocolFailure("Invalid length") }
        while reader.available < count {
            reader.append(try readSome())
        }
        return reader.take(count)
    }

    private func readLine() throws -> String {
        while true {
            if let index = reader.firstNewlineIndex {
                let line = reader.take(index + 1)
                var text = String(decoding: line.prefix(index), as: UTF8.self)
                if text.hasSuffix("\r") { text.removeLast() }
                return text
            }
            reader.append(try readSome())
        }
    }

    // MARK: - Handshake

    private func handshake() throws {
        try writeAll(Data((Self.clientVersion + "\r\n").utf8))

        let clientInit = makeKexInit()
        try writePacket(clientInit)

        var serverVersion = ""
        for _ in 0..<50 {
            let line = try readLine()
            if line.hasPrefix("SSH-") {
                serverVersion = line
                break
            }
        }
        guard !serverVersion.isEmpty else {
            throw SSHFailure.protocolFailure(String(localized: "The remote device did not answer with SSH."))
        }

        let serverInitPayload = try readMessage()
        guard let serverInitType = serverInitPayload.first, serverInitType == 20 else {
            throw SSHFailure.protocolFailure(String(localized: "Unexpected SSH handshake message."))
        }
        let serverInit = serverInitPayload.dropFirst()

        // Check that the server picked the algorithms we offered.
        let algorithms = parseKexInit(Data(serverInit))
        guard algorithms.kex.contains("curve25519-sha256") else {
            throw SSHFailure.hostKey(
                String(localized: "The remote device does not support the required SSH method (curve25519-sha256).")
            )
        }
        guard algorithms.hostKey.contains("ssh-ed25519") else {
            throw SSHFailure.hostKey(
                String(format: String(localized: "The remote device uses an unsupported host key (%@)."), algorithms.hostKey)
            )
        }
        guard algorithms.cipher.contains("aes128-gcm@openssh.com") else {
            throw SSHFailure.hostKey(
                String(format: String(localized: "The remote device uses an unsupported encryption method (%@)."), algorithms.cipher)
            )
        }

        // Key exchange: curve25519-sha256.
        let ephemeral = Curve25519.KeyAgreement.PrivateKey()
        let clientPublic = ephemeral.publicKey.rawRepresentation
        try writePacket(payload(30, string(clientPublic)))

        let replyPayload = try readMessage()
        guard let replyType = replyPayload.first, replyType == 31 else {
            throw SSHFailure.protocolFailure(String(localized: "Unexpected SSH key exchange message."))
        }
        var reply = SSHPayloadReader(Data(replyPayload.dropFirst()))
        let hostKeyBlob = try reply.readString()
        let serverPublic = try reply.readString()
        let signatureBlob = try reply.readString()
        guard serverPublic.count == 32 else {
            throw SSHFailure.hostKey(String(localized: "The remote device sent an invalid SSH key."))
        }

        guard let serverKey = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: serverPublic) else {
            throw SSHFailure.hostKey(String(localized: "The remote device sent an invalid SSH key."))
        }
        let sharedSecret = try ephemeral.sharedSecretFromKeyAgreement(with: serverKey)
        let secretBytes = sharedSecret.withUnsafeBytes { Data($0) }

        var hostKeyInfo = SSHPayloadReader(hostKeyBlob)
        let hostKeyType = try hostKeyInfo.readString()
        let hostKeyBytes = try hostKeyInfo.readString()
        guard String(decoding: hostKeyType, as: UTF8.self) == "ssh-ed25519", hostKeyBytes.count == 32 else {
            throw SSHFailure.hostKey(String(localized: "The remote device uses an unsupported host key."))
        }

        let exchangeHash = computeExchangeHash(
            clientVersion: Self.clientVersion,
            serverVersion: serverVersion,
            clientInit: clientInit,
            serverInit: serverInitPayload,
            hostKeyBlob: hostKeyBlob,
            clientPublic: clientPublic,
            serverPublic: serverPublic,
            sharedSecret: secretBytes
        )

        // Verify the host key signature over the exchange hash.
        var signatureReader = SSHPayloadReader(signatureBlob)
        let signatureType = String(decoding: try signatureReader.readString(), as: UTF8.self)
        let signatureBytes = try signatureReader.readString()
        guard signatureType == "ssh-ed25519", signatureBytes.count == 64,
              let hostKey = try? Curve25519.Signing.PublicKey(rawRepresentation: hostKeyBytes),
              hostKey.isValidSignature(signatureBytes, for: exchangeHash) else {
            throw SSHFailure.hostKey(String(localized: "The host key of the remote device is not valid."))
        }

        let sessionID = exchangeHash
        sessionIdentifier = sessionID
        let keyMaterial = SSHKeyMaterial(sharedSecret: secretBytes, exchangeHash: exchangeHash, sessionID: sessionID)

        try writePacket(payload(21)) // SSH_MSG_NEWKEYS
        outboundCipher = SSHCipher(key: keyMaterial.key(letter: "C", length: 16),
                                   iv: keyMaterial.key(letter: "A", length: 12))

        // The server's NEWKEYS is still unencrypted; activate the inbound
        // cipher only after it arrived.
        let serverNewKeys = try readMessage()
        guard serverNewKeys.first == 21 else {
            throw SSHFailure.protocolFailure(String(localized: "Unexpected SSH handshake message."))
        }
        inboundCipher = SSHCipher(key: keyMaterial.key(letter: "D", length: 16),
                                  iv: keyMaterial.key(letter: "B", length: 12))
    }

    private func makeKexInit() -> Data {
        var body = Data()
        var cookie = [UInt8](repeating: 0, count: 16)
        for index in cookie.indices {
            cookie[index] = UInt8.random(in: 0...255)
        }
        body.append(contentsOf: cookie)
        body.append(nameList(["curve25519-sha256"]))
        body.append(nameList(["ssh-ed25519"]))
        body.append(nameList(["aes128-gcm@openssh.com"]))
        body.append(nameList(["aes128-gcm@openssh.com"]))
        body.append(nameList(["hmac-sha2-256"]))
        body.append(nameList(["hmac-sha2-256"]))
        body.append(nameList(["none"]))
        body.append(nameList(["none"]))
        body.append(nameList([]))
        body.append(nameList([]))
        body.append(0) // first_kex_packet_follows
        body.append(be32(0))
        return payload(20, body)
    }

    private func parseKexInit(_ data: Data) -> (kex: [String], hostKey: [String], cipher: [String]) {
        var reader = SSHPayloadReader(data)
        _ = try? reader.take(16) // cookie
        let kex = (try? reader.readString()).map(algorithmList) ?? []
        let hostKey = (try? reader.readString()).map(algorithmList) ?? []
        let cipherClientToServer = (try? reader.readString()).map(algorithmList) ?? []
        return (kex, hostKey, cipherClientToServer)
    }

    private func algorithmList(_ list: Data) -> [String] {
        String(decoding: list, as: UTF8.self).split(separator: ",").map(String.init)
    }

    private func computeExchangeHash(
        clientVersion: String,
        serverVersion: String,
        clientInit: Data,
        serverInit: Data,
        hostKeyBlob: Data,
        clientPublic: Data,
        serverPublic: Data,
        sharedSecret: Data
    ) -> Data {
        var buffer = Data()
        buffer.append(string(Data(clientVersion.utf8)))
        buffer.append(string(Data(serverVersion.utf8)))
        buffer.append(string(clientInit))
        buffer.append(string(serverInit))
        buffer.append(string(hostKeyBlob))
        buffer.append(string(clientPublic))
        buffer.append(string(serverPublic))
        buffer.append(mpint(sharedSecret))
        return Data(SHA256.hash(data: buffer))
    }

    // MARK: - Authentication

    private func authenticate() throws {
        try writePacket(payload(5, string(Data("ssh-userauth".utf8))))

        // Wait for SERVICE_ACCEPT, skipping unrelated messages.
        for _ in 0..<10 {
            let message = try readMessage()
            guard let type = message.first else { continue }
            if type == 6 { break }
            if type == 1 || type == 2 || type == 3 || type == 4 || type == 7 { continue }
            throw SSHFailure.authentication(String(localized: "SSH authentication could not be started."))
        }

        let username = configuration.username
        guard !username.isEmpty else {
            throw SSHFailure.authentication(String(localized: "Enter a user name for SSH."))
        }

        var request = Data()
        request.append(string(Data(username.utf8)))
        request.append(string(Data("ssh-connection".utf8)))

        if let keyText = configuration.privateKey, !keyText.isEmpty {
            let key: (privateKey: Curve25519.Signing.PrivateKey, publicBlob: Data)
            do {
                key = try OpenSSHKey.parseEd25519(keyText)
            } catch {
                throw SSHFailure.authentication(
                    String(localized: "The SSH key could not be read. Paste an unencrypted Ed25519 key in OpenSSH format.")
                )
            }

            var signed = Data()
            signed.append(string(sessionIdentifier))
            signed.append(50)
            signed.append(string(Data(username.utf8)))
            signed.append(string(Data("ssh-connection".utf8)))
            signed.append(string(Data("publickey".utf8)))
            signed.append(1)
            signed.append(string(Data("ssh-ed25519".utf8)))
            signed.append(string(key.publicBlob))
            let signature = try key.privateKey.signature(for: signed)
            var signatureBlob = Data()
            signatureBlob.append(string(Data("ssh-ed25519".utf8)))
            signatureBlob.append(string(signature))

            request.append(string(Data("publickey".utf8)))
            request.append(1)
            request.append(string(Data("ssh-ed25519".utf8)))
            request.append(string(key.publicBlob))
            request.append(string(signatureBlob))
        } else if let password = configuration.password, !password.isEmpty {
            request.append(string(Data("password".utf8)))
            request.append(0)
            request.append(string(Data(password.utf8)))
        } else {
            throw SSHFailure.authentication(String(localized: "Enter a password or an SSH key."))
        }

        try writePacket(payload(50, request))

        for _ in 0..<20 {
            let message = try readMessage()
            guard let type = message.first else { continue }
            switch type {
            case 52:
                return
            case 51:
                throw SSHFailure.authentication(String(localized: "SSH login failed. Check the user name and password or key."))
            case 53, 60:
                continue
            case 1, 2, 3, 4, 7:
                continue
            default:
                throw SSHFailure.authentication(String(localized: "SSH login failed."))
            }
        }
        throw SSHFailure.authentication(String(localized: "SSH login failed."))
    }

    // MARK: - Channel

    private struct Channel {
        var local: UInt32
        var remote: UInt32
    }

    private func openSession() throws -> Channel {
        var request = Data()
        request.append(string(Data("session".utf8)))
        request.append(be32(0))
        request.append(be32(1_048_576))
        request.append(be32(32_768))
        try writePacket(payload(90, request))

        for _ in 0..<20 {
            let message = try readMessage()
            guard let type = message.first else { continue }
            var body = SSHPayloadReader(Data(message.dropFirst()))
            switch type {
            case 91:
                let local = try body.readUInt32()
                let remote = try body.readUInt32()
                return Channel(local: local, remote: remote)
            case 92:
                throw SSHFailure.protocolFailure(String(localized: "The remote device rejected the SSH session."))
            case 1, 2, 3, 4, 7:
                continue
            case 80:
                // Global request: not supported, ignore it.
                continue
            default:
                continue
            }
        }
        throw SSHFailure.protocolFailure(String(localized: "The remote device did not open an SSH session."))
    }

    private func execute(_ command: String, on channel: Channel) throws -> SSHCommandResult {
        var request = Data()
        request.append(be32(channel.remote))
        request.append(string(Data("exec".utf8)))
        request.append(1)
        request.append(string(Data(command.utf8)))
        try writePacket(payload(98, request))

        var output = Data()
        var errorOutput = Data()
        var exitStatus: UInt32?
        var sawClose = false
        var sawEof = false
        var requestRejected = false

        let deadline = Date().addingTimeInterval(25)
        while !(sawClose && exitStatus != nil), Date() < deadline {
            let message: Data
            do {
                message = try readMessage()
            } catch {
                if sawEof || sawClose { break }
                throw error
            }
            guard let type = message.first else { continue }
            var body = SSHPayloadReader(Data(message.dropFirst()))
            switch type {
            case 94:
                _ = try? body.readUInt32()
                if let data = try? body.readString() { output.append(data) }
            case 95:
                _ = try? body.readUInt32()
                _ = try? body.readUInt32()
                if let data = try? body.readString() { errorOutput.append(data) }
            case 96:
                sawEof = true
            case 97:
                sawClose = true
            case 98:
                _ = try? body.readUInt32()
                let requestType = (try? body.readString()).map { String(decoding: $0, as: UTF8.self) } ?? ""
                _ = try? body.readByte()
                if requestType == "exit-status", let status = try? body.readUInt32() {
                    exitStatus = status
                }
            case 99:
                break
            case 100:
                requestRejected = true
            case 1, 2, 3, 4, 7:
                continue
            default:
                continue
            }
        }

        if !sawClose {
            try? writePacket(payload(97, be32(channel.remote)))
        }

        if requestRejected {
            throw SSHFailure.command(String(localized: "The remote device rejected the shutdown command."))
        }

        return SSHCommandResult(
            exitStatus: exitStatus ?? 255,
            standardOutput: String(decoding: output, as: UTF8.self),
            standardError: String(decoding: errorOutput, as: UTF8.self)
        )
    }

    // MARK: - Messages

    private func readMessage() throws -> Data {
        let lengthBytes = try readExactly(4)
        let packetLength = Int(lengthBytes.uint32BE)
        guard packetLength > 0, packetLength <= 256 * 1024 else {
            throw SSHFailure.protocolFailure(String(localized: "The remote device sent an invalid SSH packet."))
        }

        if let cipher = inboundCipher {
            let ciphertext = try readExactly(packetLength)
            let tag = try readExactly(16)
            let packetNonce = cipher.nextNonce()
            do {
                let box = try AES.GCM.SealedBox(nonce: packetNonce, ciphertext: ciphertext, tag: tag)
                let plain = try AES.GCM.open(box, using: cipher.key, authenticating: lengthBytes)
                inboundSequence &+= 1
                return try extractPayload(plain)
            } catch {
                throw SSHFailure.protocolFailure(String(localized: "The encrypted SSH connection could not be verified."))
            }
        } else {
            let body = try readExactly(packetLength)
            inboundSequence &+= 1
            return try extractPayload(body)
        }
    }

    private func extractPayload(_ body: Data) throws -> Data {
        guard let paddingLength = body.first else {
            throw SSHFailure.protocolFailure(String(localized: "The remote device sent an invalid SSH packet."))
        }
        let pad = Int(paddingLength)
        guard pad >= 0, pad + 1 <= body.count else {
            throw SSHFailure.protocolFailure(String(localized: "The remote device sent an invalid SSH packet."))
        }
        return body.subdata(in: 1..<(body.count - pad))
    }

    private func writePacket(_ message: Data) throws {
        let blockSize = outboundCipher == nil ? 8 : 16
        // The 4-byte packet length counts for alignment when it is not part
        // of the encrypted data (plaintext and AEAD).
        let alignedLength = (outboundCipher == nil ? 4 : 0) + 1 + message.count
        var paddingLength = blockSize - (alignedLength % blockSize)
        if paddingLength < 4 { paddingLength += blockSize }

        var body = Data()
        body.append(UInt8(paddingLength))
        body.append(message)
        var padding = [UInt8](repeating: 0, count: paddingLength)
        for index in padding.indices {
            padding[index] = UInt8.random(in: 0...255)
        }
        body.append(contentsOf: padding)

        let lengthBytes = be32(UInt32(body.count))
        if let cipher = outboundCipher {
            let packetNonce = cipher.nextNonce()
            let sealed = try AES.GCM.seal(body, using: cipher.key, nonce: packetNonce, authenticating: lengthBytes)
            var packet = Data()
            packet.append(lengthBytes)
            packet.append(sealed.ciphertext)
            packet.append(sealed.tag)
            try writeAll(packet)
        } else {
            var packet = Data()
            packet.append(lengthBytes)
            packet.append(body)
            try writeAll(packet)
        }
        outboundSequence &+= 1
    }

    private var sessionIdentifier = Data()

    // MARK: - Encoding helpers

    private func be32(_ value: UInt32) -> Data {
        var big = value.bigEndian
        return Data(bytes: &big, count: 4)
    }

    private func string(_ data: Data) -> Data {
        var result = be32(UInt32(data.count))
        result.append(data)
        return result
    }

    private func nameList(_ names: [String]) -> Data {
        string(Data(names.joined(separator: ",").utf8))
    }

    private func payload(_ type: UInt8, _ rest: Data = Data()) -> Data {
        var result = Data([type])
        result.append(rest)
        return result
    }

    private func mpint(_ value: Data) -> Data {
        var bytes = value
        while let first = bytes.first, first == 0 {
            bytes.removeFirst()
        }
        if let first = bytes.first, first & 0x80 != 0 {
            bytes.insert(0, at: 0)
        }
        return string(bytes)
    }
}

// MARK: - Key material

private struct SSHKeyMaterial {
    let sharedSecret: Data
    let exchangeHash: Data
    let sessionID: Data

    func key(letter: String, length: Int) -> Data {
        var buffer = Data()
        buffer.append(mpint(sharedSecret))
        buffer.append(exchangeHash)
        buffer.append(contentsOf: Array(letter.utf8))
        buffer.append(sessionID)
        let hash = Data(SHA256.hash(data: buffer))
        if hash.count >= length { return hash.prefix(length) }
        var result = Data()
        var current = hash
        while result.count < length {
            result.append(current)
            var next = Data()
            next.append(mpint(sharedSecret))
            next.append(exchangeHash)
            next.append(result)
            current = Data(SHA256.hash(data: next))
        }
        return result.prefix(length)
    }

    private func mpint(_ value: Data) -> Data {
        var bytes = value
        while let first = bytes.first, first == 0 { bytes.removeFirst() }
        if let first = bytes.first, first & 0x80 != 0 { bytes.insert(0, at: 0) }
        var result = Data()
        var big = UInt32(bytes.count).bigEndian
        result.append(Data(bytes: &big, count: 4))
        result.append(bytes)
        return result
    }
}
