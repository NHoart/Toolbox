import Foundation
import Combine

// MARK: - Modell

/// Operating system of a target device. It selects the shutdown command.
enum ShutdownSystem: String, Codable, CaseIterable, Identifiable {
    case macos
    case windows
    case linux

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .macos: String(localized: "macOS")
        case .windows: String(localized: "Windows")
        case .linux: String(localized: "Linux")
        }
    }

    /// Command that runs on the target over SSH.
    var shutdownCommand: String {
        switch self {
        case .macos:
            "osascript -e 'tell application \"System Events\" to shut down' || /usr/bin/sudo -n shutdown -h now"
        case .windows:
            "shutdown /s /t 0"
        case .linux:
            "/usr/bin/sudo -n shutdown -h now || shutdown -h now"
        }
    }

    /// Short setup instructions for the target system, shown in the SSH sheet.
    var setupHint: String {
        switch self {
        case .windows:
            String(localized: "Windows: Settings → System → Optional features → Add an optional feature → OpenSSH Server. Start the service in PowerShell (admin): Start-Service sshd")
        case .macos:
            String(localized: "Mac: System Settings → General → Sharing → Remote Login. Allow the shutdown command without a password in /etc/sudoers.d so it can run unattended.")
                + "\n"
                + String(localized: "Example for a passwordless rule in /etc/sudoers.d/toolbox: %admin ALL=(ALL) NOPASSWD: /sbin/shutdown")
        case .linux:
            String(localized: "Linux: install and start an SSH server (for example: sudo apt install openssh-server). Allow the shutdown command without a password in /etc/sudoers.d.")
                + "\n"
                + String(localized: "Example for a passwordless rule in /etc/sudoers.d/toolbox: %admin ALL=(ALL) NOPASSWD: /sbin/shutdown")
        }
    }

    /// Terminal command that installs the passwordless shutdown rule on the
    /// target. Only macOS has a copyable command; the hint text covers the
    /// other systems.
    var setupCommand: String? {
        switch self {
        case .macos:
            Self.macSetupCommand
        case .windows, .linux:
            nil
        }
    }

    /// Full command for the Mac: writes the sudoers rule for the real path
    /// `/sbin/shutdown` and sets the required permissions.
    static let macSetupCommand = "echo '%admin ALL=(ALL) NOPASSWD: /sbin/shutdown' | sudo tee /etc/sudoers.d/toolbox && sudo chmod 440 /etc/sudoers.d/toolbox"
}

/// How Toolbox logs in to the target over SSH.
enum SSHAuthMethod: String, Codable, CaseIterable, Identifiable {
    case password
    case key

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .password: String(localized: "Password")
        case .key: String(localized: "SSH key")
        }
    }
}

/// SSH access for shutting a device down. The password or key is never stored
/// here; it lives in the Keychain and `hasSecret` only records that it exists.
struct SSHConfiguration: Codable, Equatable {
    var host: String
    var port: Int
    var username: String
    var system: ShutdownSystem
    var auth: SSHAuthMethod
    var hasSecret: Bool

    static let defaultPort = 22

    init(host: String = "",
         port: Int = SSHConfiguration.defaultPort,
         username: String = "",
         system: ShutdownSystem = .windows,
         auth: SSHAuthMethod = .password,
         hasSecret: Bool = false) {
        self.host = host
        self.port = port
        self.username = username
        self.system = system
        self.auth = auth
        self.hasSecret = hasSecret
    }
}

/// A saved device that can be woken with a magic packet.
struct WakeDevice: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    /// Normalized MAC address in the form `AA:BB:CC:DD:EE:FF`.
    var macAddress: String
    /// Optional IPv4 broadcast address; empty means `255.255.255.255`.
    var broadcastAddress: String
    /// Optional SSH access for shutting the device down.
    var ssh: SSHConfiguration?

    static let defaultBroadcast = "255.255.255.255"

    init(id: UUID = UUID(),
         name: String,
         macAddress: String,
         broadcastAddress: String = "",
         ssh: SSHConfiguration? = nil) {
        self.id = id
        self.name = name
        self.macAddress = macAddress
        self.broadcastAddress = broadcastAddress
        self.ssh = ssh
    }

    var canShutDown: Bool {
        guard let ssh else { return false }
        return ssh.hasSecret && !ssh.host.isEmpty && !ssh.username.isEmpty
    }

    var effectiveBroadcast: String {
        broadcastAddress.isEmpty ? Self.defaultBroadcast : broadcastAddress
    }
}

// MARK: - Fehler

enum WakeOnLANError: LocalizedError {
    case emptyName
    case invalidMAC
    case invalidBroadcast
    case sendFailed(String)
    case invalidHost
    case invalidPort
    case invalidUsername
    case missingSecret
    case secretStorageFailed(String)

    var errorDescription: String? {
        switch self {
        case .emptyName:
            String(localized: "Enter a name.")
        case .invalidMAC:
            String(localized: "Enter a valid MAC address.")
        case .invalidBroadcast:
            String(localized: "Enter a valid IPv4 address for the broadcast address.")
        case .sendFailed(let detail):
            String(localized: "Could not send the magic packet: \(detail)")
        case .invalidHost:
            String(localized: "Enter a host name or IP address for SSH.")
        case .invalidPort:
            String(localized: "Enter a valid SSH port (1–65535).")
        case .invalidUsername:
            String(localized: "Enter a user name for SSH.")
        case .missingSecret:
            String(localized: "Enter a password or an SSH key.")
        case .secretStorageFailed(let detail):
            String(format: String(localized: "The password or key could not be saved in the Keychain: %@"), detail)
        }
    }
}

// MARK: - MAC-Adresse

enum MACAddress {
    static let maxInputHexDigits = 12

    /// Formats a MAC address while typing: keeps hex digits only, uppercases
    /// them and joins pairs with `-` (for example `AA-BB-CC-DD-EE-FF`).
    static func formatInput(_ input: String) -> String {
        let digits = Array(input.uppercased().filter { isHex($0) }.prefix(maxInputHexDigits))
        return formatHexDigits(digits)
    }

    /// Number of hex digits in the text.
    static func hexDigitCount(in text: String) -> Int {
        text.reduce(into: 0) { count, character in
            if isHex(character) { count += 1 }
        }
    }

    /// Character offset in formatted text after `count` hex digits.
    static func caretIndex(in formatted: String, afterHexDigits count: Int) -> Int {
        guard count > 0 else { return 0 }
        var seen = 0
        for (offset, character) in formatted.enumerated() where isHex(character) {
            seen += 1
            if seen == count { return offset + 1 }
        }
        return formatted.count
    }

    /// Applies one edit to a field that shows the dashed format.
    /// `previous` is the formatted text before the edit, `raw` the field content
    /// after the edit and `rawCaret` the caret offset (UTF-16) in `raw`.
    static func applyEdit(previous: String, raw: String, rawCaret: Int) -> (text: String, caret: Int) {
        let oldHexCount = hexDigitCount(in: previous)
        let newDigits = Array(raw.uppercased().filter { isHex($0) }.prefix(maxInputHexDigits))

        // Deleting a separator removes the hex digit before it, so backspace
        // over a hyphen feels like deleting a normal character.
        if newDigits.count == oldHexCount, raw.count < previous.count,
           let dashIndex = firstDashDifference(previous: previous, raw: raw) {
            let beforeDash = hexDigitCount(in: String(previous[..<dashIndex]))
            if beforeDash > 0, beforeDash <= newDigits.count {
                var trimmed = newDigits
                trimmed.remove(at: beforeDash - 1)
                let formatted = formatHexDigits(trimmed)
                return (formatted, caretIndex(in: formatted, afterHexDigits: beforeDash - 1))
            }
        }

        let nsRaw = raw as NSString
        let safeCaret = min(max(0, rawCaret), nsRaw.length)
        let prefix = nsRaw.substring(to: safeCaret)
        let hexBeforeCaret = hexDigitCount(in: prefix)
        let formatted = formatInput(raw)
        return (formatted, caretIndex(in: formatted, afterHexDigits: hexBeforeCaret))
    }

    private static func isHex(_ character: Character) -> Bool {
        character.isASCII && character.isHexDigit
    }

    private static func formatHexDigits(_ digits: [Character]) -> String {
        var result = ""
        for (index, character) in digits.enumerated() {
            if index > 0 && index % 2 == 0 { result.append("-") }
            result.append(character)
        }
        return result
    }

    private static func firstDashDifference(previous: String, raw: String) -> String.Index? {
        var left = previous.startIndex
        var right = raw.startIndex
        while left < previous.endIndex, right < raw.endIndex, previous[left] == raw[right] {
            left = previous.index(after: left)
            right = raw.index(after: right)
        }
        guard left < previous.endIndex, previous[left] == "-" else { return nil }
        return left
    }

    /// Accepts `AA:BB:CC:DD:EE:FF`, `AA-BB-CC-DD-EE-FF`, `AABB.CCDD.EEFF` and
    /// plain 12 hex digits. Returns the normalized uppercase colon form.
    static func normalize(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let allowedSeparators = CharacterSet(charactersIn: ":-. ")
        let strippedScalars = trimmed.unicodeScalars.filter { !allowedSeparators.contains($0) }
        let hex = String(String.UnicodeScalarView(strippedScalars))
        guard hex.count == 12, hex.allSatisfy({ $0.isHexDigit }) else { return nil }

        let upper = hex.uppercased()
        var parts: [String] = []
        var index = upper.startIndex
        for _ in 0..<6 {
            let next = upper.index(index, offsetBy: 2)
            parts.append(String(upper[index..<next]))
            index = next
        }
        return parts.joined(separator: ":")
    }

    static func bytes(_ normalized: String) -> [UInt8]? {
        let parts = normalized.split(separator: ":")
        guard parts.count == 6 else { return nil }
        var result: [UInt8] = []
        for part in parts {
            guard let value = UInt8(part, radix: 16) else { return nil }
            result.append(value)
        }
        return result
    }
}

// MARK: - IPv4

enum IPv4Address {
    static func isValid(_ input: String) -> Bool {
        let parts = input.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return false }
        for part in parts {
            guard !part.isEmpty, part.count <= 3,
                  part.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let value = Int(part), value <= 255 else {
                return false
            }
        }
        return true
    }
}

// MARK: - Magic Packet

enum MagicPacket {
    /// 6 bytes `0xFF` followed by the MAC address repeated 16 times (102 bytes).
    static func build(for macAddress: String) -> Data? {
        guard let mac = MACAddress.bytes(macAddress) else { return nil }
        var packet = Data(repeating: 0xFF, count: 6)
        for _ in 0..<16 {
            packet.append(contentsOf: mac)
        }
        return packet
    }

    /// Sends the packet as UDP broadcast to port 9 and port 7.
    /// Success means that at least one broadcast was handed to the network stack.
    static func send(macAddress: String, broadcastAddress: String) throws {
        guard let packet = build(for: macAddress) else {
            throw WakeOnLANError.invalidMAC
        }
        let address = broadcastAddress.isEmpty ? WakeDevice.defaultBroadcast : broadcastAddress
        guard IPv4Address.isValid(address) else {
            throw WakeOnLANError.invalidBroadcast
        }

        var lastError: String?
        for port: UInt16 in [9, 7] {
            do {
                try send(packet: packet, to: address, port: port)
                return
            } catch {
                lastError = (error as? WakeOnLANError)?.errorDescription ?? error.localizedDescription
            }
        }
        throw WakeOnLANError.sendFailed(lastError ?? String(localized: "Unknown error"))
    }

    private static func send(packet: Data, to address: String, port: UInt16) throws {
        let descriptor = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard descriptor >= 0 else {
            throw WakeOnLANError.sendFailed(String(cString: strerror(errno)))
        }
        defer { close(descriptor) }

        var enable: Int32 = 1
        setsockopt(descriptor, SOL_SOCKET, SO_BROADCAST, &enable, socklen_t(MemoryLayout<Int32>.size))

        var target = sockaddr_in()
        target.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        target.sin_family = sa_family_t(AF_INET)
        target.sin_port = port.bigEndian
        guard inet_pton(AF_INET, address, &target.sin_addr) == 1 else {
            throw WakeOnLANError.invalidBroadcast
        }

        let sent = packet.withUnsafeBytes { bytes -> Int in
            var socketAddress = target
            return withUnsafePointer(to: &socketAddress) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { addressPointer in
                    sendto(
                        descriptor,
                        bytes.baseAddress,
                        bytes.count,
                        0,
                        addressPointer,
                        socklen_t(MemoryLayout<sockaddr_in>.size)
                    )
                }
            }
        }

        guard sent == packet.count else {
            throw WakeOnLANError.sendFailed(String(cString: strerror(errno)))
        }
    }
}

// MARK: - Speicher

/// Keeps the saved wake devices in `UserDefaults` so they survive an app restart.
final class WakeDeviceStore: ObservableObject {
    static let defaultsKey = "wakeOnLAN.devices"

    @Published private(set) var devices: [WakeDevice] = []

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    private func load() {
        guard let data = defaults.data(forKey: Self.defaultsKey),
              let decoded = try? JSONDecoder().decode([WakeDevice].self, from: data) else {
            devices = []
            return
        }
        devices = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(devices) else { return }
        defaults.set(data, forKey: Self.defaultsKey)
    }

    @discardableResult
    func add(name: String, macAddress: String, broadcastAddress: String) throws -> WakeDevice {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw WakeOnLANError.emptyName }
        guard let normalized = MACAddress.normalize(macAddress) else {
            throw WakeOnLANError.invalidMAC
        }
        let trimmedBroadcast = broadcastAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedBroadcast.isEmpty, !IPv4Address.isValid(trimmedBroadcast) {
            throw WakeOnLANError.invalidBroadcast
        }

        let device = WakeDevice(
            name: trimmedName,
            macAddress: normalized,
            broadcastAddress: trimmedBroadcast
        )
        devices.append(device)
        save()
        return device
    }

    /// Saves the broadcast address of a device. An empty value resets the
    /// device to the default broadcast address.
    @discardableResult
    func updateBroadcast(for device: WakeDevice, broadcastAddress: String) throws -> WakeDevice {
        let trimmed = broadcastAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty, !IPv4Address.isValid(trimmed) {
            throw WakeOnLANError.invalidBroadcast
        }
        guard let index = devices.firstIndex(where: { $0.id == device.id }) else {
            return device
        }
        devices[index].broadcastAddress = trimmed
        save()
        return devices[index]
    }

    /// Saves the SSH settings of a device. `secret` is the password or the
    /// private key and goes to the Keychain, never to UserDefaults. Pass an
    /// empty secret to keep the one that is already stored.
    @discardableResult
    func updateShutdown(for device: WakeDevice, configuration: SSHConfiguration, secret: String?) throws -> WakeDevice {
        let trimmedHost = configuration.host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedHost.isEmpty, !trimmedHost.contains(where: \.isWhitespace) else {
            throw WakeOnLANError.invalidHost
        }
        guard (1...65535).contains(configuration.port) else {
            throw WakeOnLANError.invalidPort
        }
        let trimmedUser = configuration.username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUser.isEmpty else {
            throw WakeOnLANError.invalidUsername
        }

        let newSecret = secret?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let keepsExisting = newSecret.isEmpty && WakeKeychain.readSecret(for: device.id) != nil
        if !keepsExisting {
            guard !newSecret.isEmpty else { throw WakeOnLANError.missingSecret }
            if configuration.auth == .key, !newSecret.uppercased().contains("PRIVATE KEY") {
                throw WakeOnLANError.missingSecret
            }
            do {
                try WakeKeychain.saveSecret(newSecret, for: device.id)
            } catch {
                throw WakeOnLANError.secretStorageFailed(error.localizedDescription)
            }
        }

        var updated = configuration
        updated.host = trimmedHost
        updated.username = trimmedUser
        updated.hasSecret = true

        guard let index = devices.firstIndex(where: { $0.id == device.id }) else {
            throw WakeOnLANError.invalidUsername
        }
        devices[index].ssh = updated
        save()
        return devices[index]
    }

    func remove(_ device: WakeDevice) {
        devices.removeAll { $0.id == device.id }
        WakeKeychain.deleteSecret(for: device.id)
        save()
    }
}
