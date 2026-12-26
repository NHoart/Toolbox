import Foundation

/// User-facing errors of the shutdown action.
enum ShutdownError: LocalizedError {
    case notConfigured
    case missingCredentials
    case connectionFailed(host: String, port: Int, detail: String)
    case authenticationFailed(host: String, detail: String)
    case commandFailed(host: String, detail: String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            String(localized: "Set up SSH access for this device first.")
        case .missingCredentials:
            String(localized: "The saved password or key is missing from the Keychain. Enter it again in the SSH settings.")
        case .connectionFailed(let host, let port, let detail):
            String(format: String(localized: "Could not connect to %@ on port %@: %@"), host, String(port), detail)
        case .authenticationFailed(let host, let detail):
            String(format: String(localized: "SSH login on %@ failed: %@"), host, detail)
        case .commandFailed(let host, let detail):
            String(format: String(localized: "The shutdown command failed on %@: %@"), host, detail)
        }
    }
}

// MARK: - Fehlerhilfe

/// Topics for the info popup next to a failed wake or shutdown action.
enum WakeHelpTopic {
    case connection
    case connectionRefused
    case authentication
    case command
    case general

    /// Picks the help topic that matches a wake or shutdown error.
    static func topic(for error: Error) -> WakeHelpTopic {
        if let shutdown = error as? ShutdownError {
            switch shutdown {
            case .connectionFailed(_, _, let detail):
                return looksRefused(detail) ? .connectionRefused : .connection
            case .authenticationFailed:
                return .authentication
            case .commandFailed:
                return .command
            case .missingCredentials:
                return .authentication
            case .notConfigured:
                return .general
            }
        }
        return .general
    }

    private static func looksRefused(_ detail: String) -> Bool {
        let lower = detail.lowercased()
        return lower.contains("refused")
            || lower.contains("refus") // French « refusée »
            || lower.contains("abgelehnt")
            || lower.contains("rechazada")
            || lower.contains("econnrefused")
    }
}

/// Title and explanation shown in the info popup for a failed action.
struct WakeErrorHelp: Identifiable {
    let id = UUID()
    let topic: WakeHelpTopic
    /// Target system of the device that failed, when known.
    let system: ShutdownSystem?

    init(topic: WakeHelpTopic, system: ShutdownSystem? = nil) {
        self.topic = topic
        self.system = system
    }

    /// Copyable setup command for the info popup, only for a failed macOS
    /// shutdown command.
    var copyCommand: String? {
        guard topic == .command, system == .macos else { return nil }
        return ShutdownSystem.macos.setupCommand
    }

    var title: String {
        switch topic {
        case .connection:
            String(localized: "Connection failed")
        case .connectionRefused:
            String(localized: "Connection refused")
        case .authentication:
            String(localized: "Login failed")
        case .command:
            String(localized: "Command failed")
        case .general:
            String(localized: "Action failed")
        }
    }

    var message: String {
        switch topic {
        case .connection:
            return String(localized: "Toolbox could not reach the device.\n\nQuick checks: the device is on and not in standby, it is in the same network, check the IP address with ipconfig (Windows) or ipconfig getifaddr en0 (Mac), and turn off any VPN. The SSH server must run on the right port (usually 22).\n\nOn Windows, OpenSSH Server must be installed and started – the OpenSSH Authentication Agent or Client is not enough. In PowerShell as administrator:\nAdd-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0\nStart-Service sshd\nSet-Service -Name sshd -StartupType Automatic\nThen check in Services that “OpenSSH SSH Server” is running and allow port 22 in the firewall.\n\nOn a Mac, turn on Remote Login in System Settings.")
        case .connectionRefused:
            return String(localized: "The device answered, but rejected the SSH connection on this port. Check the port (usually 22) and that the SSH server is running. On Windows, start the OpenSSH Server service. On a Mac, turn on Remote Login in Sharing settings.")
        case .authentication:
            return String(localized: "The user name or the password or key is wrong. Check both in the SSH settings with the gear button. For a key, paste an unencrypted Ed25519 key in OpenSSH format. The user must be allowed to log in over SSH on the device.")
        case .command:
            var text = String(localized: "The login worked, but the shutdown command failed or is not allowed. On Mac and Linux, allow the shutdown command without a password, for example with a rule in /etc/sudoers.d (NOPASSWD). On a Mac, check that Remote Login allows this user. On Windows, use an administrator account.")
            if let command = copyCommand {
                text += "\n\n"
                    + String(localized: "Run this command in Terminal on the Mac and enter the Mac password once:")
                    + "\n"
                    + command
            }
            return text
        case .general:
            return String(localized: "Check the device settings and try again. To wake a device, it must be in the same network and wake-on-LAN must be on. To shut down, check the SSH settings with the gear button: host/IP, port, user name and password or key.")
        }
    }
}

/// Shuts a saved device down over SSH. The SSH connection is blocking and
/// runs on a background task, so the interface stays responsive.
enum SSHShutdownService {
    static func shutdown(_ device: WakeDevice) async throws {
        guard let config = device.ssh, config.hasSecret else {
            throw ShutdownError.notConfigured
        }
        guard let secret = WakeKeychain.readSecret(for: device.id), !secret.isEmpty else {
            throw ShutdownError.missingCredentials
        }

        let connection = SSHConnectionConfiguration(
            host: config.host,
            port: config.port,
            username: config.username,
            password: config.auth == .password ? secret : nil,
            privateKey: config.auth == .key ? secret : nil
        )
        let command = config.system.shutdownCommand
        let host = config.host
        let port = config.port

        do {
            let result = try await Task.detached(priority: .userInitiated) {
                try await SSHClient(configuration: connection).run(command)
            }.value

            guard result.exitStatus == 0 else {
                let detail = result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
                let fallback = String(format: String(localized: "The remote device answered with exit code %@."),
                                      String(result.exitStatus))
                throw ShutdownError.commandFailed(host: host, detail: detail.isEmpty ? fallback : detail)
            }
        } catch let error as ShutdownError {
            throw error
        } catch let failure as SSHFailure {
            let detail = failure.errorDescription ?? String(localized: "Unknown error")
            switch failure {
            case .authentication:
                throw ShutdownError.authenticationFailed(host: host, detail: detail)
            case .command:
                throw ShutdownError.commandFailed(host: host, detail: detail)
            case .invalidConfiguration:
                throw ShutdownError.connectionFailed(host: host, port: port, detail: detail)
            case .connection, .hostKey, .protocolFailure:
                throw ShutdownError.connectionFailed(host: host, port: port, detail: detail)
            }
        } catch {
            throw ShutdownError.connectionFailed(host: host, port: port, detail: error.localizedDescription)
        }
    }
}
