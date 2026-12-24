#if os(macOS)
import AppKit
import Combine
import Foundation
import Security
import SwiftUI

// MARK: - Systemabfrage

/// Reads and changes the macOS sleep setting for a closed lid.
/// `disablesleep` is the only reliable switch for a closed lid; `caffeinate`
/// is not enough there. Only this one setting is changed – all other power
/// settings stay untouched.
nonisolated enum LidAwakeSystem {
    /// Reads `SleepDisabled` from `pmset -g`; no administrator rights needed.
    static func isSleepDisabled() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-g"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            return false
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let text = String(data: data, encoding: .utf8) ?? ""
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(whereSeparator: \.isWhitespace)
            if parts.count >= 2, parts[0] == "SleepDisabled" {
                return parts[1] == "1"
            }
        }
        return false
    }
}

// MARK: - Adminrechte

/// Runs `pmset -a disablesleep 0|1` with administrator rights.
/// The authorization is kept for the whole app session, so the password
/// dialog appears once and not on every toggle.
nonisolated final class LidAwakeAdmin: @unchecked Sendable {
    static let shared = LidAwakeAdmin()

    /// `AuthorizationExecuteWithPrivileges` is unavailable in Swift because it
    /// is deprecated, but still exists in the Security framework. It is loaded
    /// at runtime so the app can run `pmset` once with admin rights and reuse
    /// that authorization.
    private typealias ExecuteWithPrivileges = @convention(c) (
        AuthorizationRef?,
        UnsafePointer<CChar>,
        UInt32,
        UnsafePointer<UnsafeMutablePointer<CChar>>?,
        UnsafeMutablePointer<UnsafeMutablePointer<FILE>?>?
    ) -> OSStatus

    private static let executeWithPrivileges: ExecuteWithPrivileges? = {
        guard let handle = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_LAZY),
              let symbol = dlsym(handle, "AuthorizationExecuteWithPrivileges") else {
            return nil
        }
        return unsafeBitCast(symbol, to: ExecuteWithPrivileges.self)
    }()

    private let lock = NSLock()
    private var authorization: AuthorizationRef?

    private init() {}

    /// - Parameter allowInteraction: `false` while the app quits, so it never
    ///   shows a password dialog during termination.
    func setSleepDisabled(_ disabled: Bool, allowInteraction: Bool) -> OSStatus {
        lock.lock()
        defer { lock.unlock() }

        let arguments = ["-a", "disablesleep", disabled ? "1" : "0"]
        return execute(arguments: arguments, allowInteraction: allowInteraction)
    }

    private func execute(arguments: [String], allowInteraction: Bool) -> OSStatus {
        let auth: AuthorizationRef
        if let existing = authorization {
            auth = existing
        } else {
            var created: AuthorizationRef?
            var flags: AuthorizationFlags = [.extendRights]
            if allowInteraction {
                flags.formUnion([.interactionAllowed, .preAuthorize])
            }

            let status = AuthorizationCreate(nil, nil, flags, &created)
            guard status == errAuthorizationSuccess, let created else { return status }
            authorization = created
            auth = created
        }

        // Ask for the execute right once; later calls reuse the cached right.
        let rightStatus = kAuthorizationRightExecute.withCString { name -> OSStatus in
            var item = AuthorizationItem(name: name, valueLength: 0, value: nil, flags: 0)
            return withUnsafeMutablePointer(to: &item) { itemPointer -> OSStatus in
                var rights = AuthorizationRights(count: 1, items: itemPointer)
                var flags: AuthorizationFlags = [.extendRights]
                if allowInteraction {
                    flags.formUnion([.interactionAllowed, .preAuthorize])
                }
                return AuthorizationCopyRights(auth, &rights, nil, flags, nil)
            }
        }
        guard rightStatus == errAuthorizationSuccess else { return rightStatus }

        let buffer = UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>.allocate(capacity: arguments.count + 1)
        for (index, argument) in arguments.enumerated() {
            buffer[index] = strdup(argument)
        }
        buffer[arguments.count] = nil
        defer {
            for index in 0..<arguments.count {
                free(buffer[index])
            }
            buffer.deallocate()
        }

        guard let execute = Self.executeWithPrivileges else {
            return errAuthorizationDenied
        }

        var pipe: UnsafeMutablePointer<FILE>?
        let execStatus = buffer.withMemoryRebound(
            to: UnsafeMutablePointer<CChar>.self,
            capacity: arguments.count + 1
        ) { pointer in
            execute(
                auth,
                "/usr/bin/pmset",
                0,
                pointer,
                &pipe
            )
        }

        if let pipe {
            let handle = FileHandle(fileDescriptor: fileno(pipe), closeOnDealloc: false)
            _ = handle.readDataToEndOfFile()
            fclose(pipe)
        }

        return execStatus
    }
}

// MARK: - Controller

/// State of the "keep awake with the lid closed" switch.
@MainActor
final class LidAwakeController: ObservableObject {
    static let shared = LidAwakeController()
    static let defaultsKey = "lidAwakeEnabled"

    @Published private(set) var isActive = false
    @Published private(set) var isBusy = false
    @Published var errorMessage: String?

    private init() {}

    /// Reads the real system state and syncs the switch with it.
    func refresh() {
        let active = LidAwakeSystem.isSleepDisabled()
        isActive = active
        if !active {
            UserDefaults.standard.set(false, forKey: Self.defaultsKey)
        }
    }

    /// Turns the closed-lid sleep prevention on or off.
    func setEnabled(_ enabled: Bool) {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil

        Task {
            let result = await Task.detached(priority: .userInitiated) {
                let status = LidAwakeAdmin.shared.setSleepDisabled(!enabled, allowInteraction: true)
                let active = LidAwakeSystem.isSleepDisabled()
                return (status, active)
            }.value

            apply(result.0, active: result.1, wanted: enabled)
        }
    }

    private func apply(_ status: OSStatus, active: Bool, wanted: Bool) {
        isBusy = false
        isActive = active

        if status == errAuthorizationSuccess && active == wanted {
            UserDefaults.standard.set(wanted, forKey: Self.defaultsKey)
            errorMessage = nil
        } else {
            if !active {
                UserDefaults.standard.set(false, forKey: Self.defaultsKey)
            }
            errorMessage = Self.message(for: status)
        }
    }

    private static func message(for status: OSStatus) -> String {
        switch status {
        case errAuthorizationCanceled:
            return String(localized: "Administrator approval was canceled. The setting was not changed.")
        case errAuthorizationDenied:
            return String(localized: "Administrator approval was denied. Toolbox needs administrator rights to change the lid sleep setting.")
        default:
            return String(localized: "The lid sleep setting could not be changed.")
        }
    }

    /// Restores normal sleep behavior when the app quits and the switch is on.
    /// Runs without a password dialog.
    func restoreOnQuit() {
        guard UserDefaults.standard.bool(forKey: Self.defaultsKey) else { return }

        guard LidAwakeSystem.isSleepDisabled() else {
            UserDefaults.standard.set(false, forKey: Self.defaultsKey)
            return
        }

        let status = LidAwakeAdmin.shared.setSleepDisabled(true, allowInteraction: false)
        if status == errAuthorizationSuccess, !LidAwakeSystem.isSleepDisabled() {
            UserDefaults.standard.set(false, forKey: Self.defaultsKey)
        }
    }
}

// MARK: - App-Delegate

/// Resets the sleep setting on a normal quit so the Mac never stays awake
/// unnoticed.
final class MacAppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillTerminate(_ notification: Notification) {
        LidAwakeController.shared.restoreOnQuit()
    }
}

// MARK: - Seite

struct MacLidAwakePage: View {
    @Binding var showSettings: Bool
    @ObservedObject private var controller = LidAwakeController.shared

    private var toggleBinding: Binding<Bool> {
        Binding(
            get: { controller.isActive },
            set: { controller.setEnabled($0) }
        )
    }

    var body: some View {
        MacPage(title: "Keep awake",
                subtitle: "Stay awake with the lid closed",
                showSettings: $showSettings) {
            HStack(alignment: .top, spacing: 18) {
                controlCard
                    .frame(maxWidth: .infinity, alignment: .leading)

                statusCard
                    .frame(width: 268)
            }
        }
        .onAppear { controller.refresh() }
    }

    private var controlCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            MacCardHeader(title: "LID CLOSED", systemImage: "moon.zzz.fill", tint: MacTheme.mint)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Keep Mac awake with the lid closed")
                        .font(.system(size: 13, weight: .semibold))
                    Text("While on, the Mac does not sleep when the lid is closed. Turning it off restores normal sleep behavior.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                if controller.isBusy {
                    ProgressView()
                        .controlSize(.small)
                }

                Toggle("", isOn: toggleBinding)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .disabled(controller.isBusy)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(height: 1)

            Text("Requires administrator approval. Toolbox asks only once per session.")
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let error = controller.errorMessage {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color.red.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
            }
        }
        .macGlassCard(tint: MacTheme.mint.opacity(0.10))
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MacCardHeader(title: "STATUS", systemImage: "power", tint: MacTheme.mint)

            HStack(spacing: 8) {
                Circle()
                    .fill(controller.isActive ? MacTheme.mint : Color.secondary.opacity(0.45))
                    .frame(width: 9, height: 9)
                    .shadow(color: controller.isActive ? MacTheme.mint.opacity(0.6) : .clear, radius: 5)

                Text(controller.isActive ? "Active" : "Off")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(controller.isActive ? MacTheme.mint : Color.secondary)
            }

            Text(controller.isActive
                 ? "The Mac stays awake with the lid closed."
                 : "The Mac sleeps normally when the lid is closed.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .macGlassCard(tint: MacTheme.mint.opacity(0.12))
    }
}
#endif
