import Foundation
import Combine

// MARK: - Modell

/// A saved device that can be woken with a magic packet.
struct WakeDevice: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    /// Normalized MAC address in the form `AA:BB:CC:DD:EE:FF`.
    var macAddress: String
    /// Optional IPv4 broadcast address; empty means `255.255.255.255`.
    var broadcastAddress: String

    static let defaultBroadcast = "255.255.255.255"

    init(id: UUID = UUID(), name: String, macAddress: String, broadcastAddress: String = "") {
        self.id = id
        self.name = name
        self.macAddress = macAddress
        self.broadcastAddress = broadcastAddress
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
        }
    }
}

// MARK: - MAC-Adresse

enum MACAddress {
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

    func remove(_ device: WakeDevice) {
        devices.removeAll { $0.id == device.id }
        save()
    }
}
