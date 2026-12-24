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
                try SSHClient(configuration: connection).run(command)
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
