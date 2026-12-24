import Foundation
import CryptoKit

// MARK: - Cipher state

/// AES-128-GCM state for one direction of an SSH connection.
/// The nonce is 4 fixed bytes from the initial IV plus an 8-byte invocation
/// counter, as defined by the OpenSSH aes128-gcm@openssh.com cipher.
final class SSHCipher {
    let key: SymmetricKey
    private let fixed: Data
    private var counter: UInt64

    init(key: Data, iv: Data) {
        self.key = SymmetricKey(data: key)
        self.fixed = iv.prefix(4)
        var value: UInt64 = 0
        for byte in iv.suffix(8) {
            value = (value << 8) | UInt64(byte)
        }
        self.counter = value
    }

    func nextNonce() -> AES.GCM.Nonce {
        var nonce = Data(fixed)
        var big = counter.bigEndian
        nonce.append(Data(bytes: &big, count: 8))
        counter &+= 1
        return try! AES.GCM.Nonce(data: nonce)
    }
}

// MARK: - Buffered reader

/// Buffered byte source for one SSH socket.
final class SSHByteReader {
    private var buffer = Data()

    var available: Int { buffer.count }

    var firstNewlineIndex: Int? {
        guard let index = buffer.firstIndex(of: 0x0A) else { return nil }
        return buffer.distance(from: buffer.startIndex, to: index)
    }

    func append(_ data: Data) {
        buffer.append(data)
    }

    func take(_ count: Int) -> Data {
        let prefix = buffer.prefix(count)
        buffer.removeFirst(min(count, buffer.count))
        return Data(prefix)
    }
}

// MARK: - Data helpers

extension Data {
    var uint32BE: UInt32 {
        var value: UInt32 = 0
        for byte in prefix(4) {
            value = (value << 8) | UInt32(byte)
        }
        return value
    }
}

/// Reads SSH wire-format values from a payload.
struct SSHPayloadReader {
    private var data: Data
    private var offset: Int

    init(_ data: Data) {
        self.data = data
        self.offset = data.startIndex
    }

    mutating func readByte() throws -> UInt8 {
        guard offset < data.endIndex else {
            throw SSHFailure.protocolFailure("Unexpected end of SSH message")
        }
        let value = data[offset]
        offset += 1
        return value
    }

    mutating func readUInt32() throws -> UInt32 {
        guard offset + 4 <= data.endIndex else {
            throw SSHFailure.protocolFailure("Unexpected end of SSH message")
        }
        var value: UInt32 = 0
        for index in 0..<4 {
            value = (value << 8) | UInt32(data[offset + index])
        }
        offset += 4
        return value
    }

    mutating func readString() throws -> Data {
        let length = Int(try readUInt32())
        guard length >= 0, offset + length <= data.endIndex else {
            throw SSHFailure.protocolFailure("Unexpected end of SSH message")
        }
        let value = data[offset..<(offset + length)]
        offset += length
        return Data(value)
    }

    mutating func take(_ count: Int) throws -> Data {
        guard offset + count <= data.endIndex else {
            throw SSHFailure.protocolFailure("Unexpected end of SSH message")
        }
        let value = data[offset..<(offset + count)]
        offset += count
        return Data(value)
    }
}

// MARK: - OpenSSH key

/// Parses an unencrypted ssh-ed25519 private key in OpenSSH format
/// ("-----BEGIN OPENSSH PRIVATE KEY-----").
enum OpenSSHKey {
    static func parseEd25519(_ text: String) throws -> (privateKey: Curve25519.Signing.PrivateKey, publicBlob: Data) {
        let lines = text
            .replacingOccurrences(of: "\r", with: "")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let begin = lines.firstIndex(where: { $0.contains("BEGIN OPENSSH PRIVATE KEY") }),
              let end = lines.firstIndex(where: { $0.contains("END OPENSSH PRIVATE KEY") }),
              end > begin else {
            throw SSHFailure.authentication("Invalid SSH key")
        }
        let base64 = lines[(begin + 1)..<end].joined()
        guard let blob = Data(base64Encoded: base64) else {
            throw SSHFailure.authentication("Invalid SSH key")
        }

        var reader = SSHPayloadReader(blob)
        let magic = try reader.take(15)
        guard magic == Data("openssh-key-v1\0".utf8) else {
            throw SSHFailure.authentication("Invalid SSH key")
        }
        let cipher = String(decoding: try reader.readString(), as: UTF8.self)
        let kdf = String(decoding: try reader.readString(), as: UTF8.self)
        _ = try reader.readString() // kdf options
        guard cipher == "none", kdf == "none" else {
            throw SSHFailure.authentication("The SSH key is encrypted")
        }
        let keyCount = try reader.readUInt32()
        guard keyCount == 1 else {
            throw SSHFailure.authentication("The SSH key file contains more than one key")
        }
        _ = try reader.readString() // public key blob
        let privateBlob = try reader.readString()

        var privateReader = SSHPayloadReader(privateBlob)
        let check1 = try privateReader.readUInt32()
        let check2 = try privateReader.readUInt32()
        guard check1 == check2 else {
            throw SSHFailure.authentication("Invalid SSH key")
        }
        let keyType = String(decoding: try privateReader.readString(), as: UTF8.self)
        let publicKey = try privateReader.readString()
        let privateKeyBytes = try privateReader.readString()
        guard keyType == "ssh-ed25519", publicKey.count == 32, privateKeyBytes.count >= 32 else {
            throw SSHFailure.authentication("Only Ed25519 SSH keys are supported")
        }

        let seed = privateKeyBytes.prefix(32)
        let signingKey = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
        var publicBlob = Data()
        var length = UInt32(11).bigEndian
        publicBlob.append(Data(bytes: &length, count: 4))
        publicBlob.append(Data("ssh-ed25519".utf8))
        var keyLength = UInt32(publicKey.count).bigEndian
        publicBlob.append(Data(bytes: &keyLength, count: 4))
        publicBlob.append(publicKey)
        return (signingKey, publicBlob)
    }
}
