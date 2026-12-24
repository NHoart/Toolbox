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
    static let sudoPath = "/usr/bin/sudo"
    static let sudoersPath = "/etc/sudoers.d/toolbox-keep-awake"
    static let sudoersTempPath = "/etc/sudoers.d/.toolbox-keep-awake.tmp"

    /// Checks `which pmset` once so the sudoers rule contains the real path.
    static let pmsetPath: String = {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = ["pmset"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let path = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if process.terminationStatus == 0,
               path.hasPrefix("/"),
               FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        } catch {}

        return "/usr/bin/pmset"
    }()

    /// Reads `SleepDisabled` from `pmset -g`; no administrator rights needed.
    static func isSleepDisabled() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: pmsetPath)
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

    /// Runs `pmset` without a password through the installed sudoers rule.
    static func runPmsetWithSudo(disabled: Bool) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: sudoPath)
        process.arguments = ["-n", pmsetPath, "-a", "disablesleep", disabled ? "1" : "0"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            return false
        }

        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    /// Installs a narrow sudoers rule once, using the normal admin dialog.
    /// The rule allows only the current user and only the two exact pmset
    /// commands for `disablesleep 1` and `disablesleep 0`.
    static func installSudoRule() -> OSStatus {
        let user = NSUserName()
        guard !user.isEmpty,
              user.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil else {
            return errAuthorizationDenied
        }

        let rule = """
        # Managed by Toolbox: keep the Mac awake with the lid closed
        \(user) ALL=(root) NOPASSWD: \(pmsetPath) -a disablesleep 1, \(pmsetPath) -a disablesleep 0
        """

        let script = """
        set -e
        PATH=/usr/bin:/bin:/usr/sbin:/sbin
        TMP=\(shellQuoted(sudoersTempPath))
        printf '%s' \(shellQuoted(rule)) > "$TMP"
        /usr/sbin/visudo -cf "$TMP" >/dev/null
        /usr/sbin/chown root:wheel "$TMP"
        /bin/chmod 0440 "$TMP"
        /bin/mv -f "$TMP" \(shellQuoted(sudoersPath))
        """

        return LidAwakeAdmin.shared.runAsAdmin(
            tool: "/bin/sh",
            arguments: ["-c", script],
            allowInteraction: true
        )
    }

    private static func shellQuoted(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

// MARK: - Adminrechte

/// Runs a system tool once with administrator rights through the normal
/// system dialog. Used only to install the sudoers rule; fallback for
/// restoring the sleep setting on quit.
nonisolated final class LidAwakeAdmin: @unchecked Sendable {
    static let shared = LidAwakeAdmin()

    /// `AuthorizationExecuteWithPrivileges` is unavailable in Swift because it
    /// is deprecated, but still exists in the Security framework. It is loaded
    /// at runtime so the app can run a tool with admin rights.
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
    func runAsAdmin(tool: String, arguments: [String], allowInteraction: Bool) -> OSStatus {
        lock.lock()
        defer { lock.unlock() }
        return execute(tool: tool, arguments: arguments, allowInteraction: allowInteraction)
    }

    private func execute(tool: String, arguments: [String], allowInteraction: Bool) -> OSStatus {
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

        guard let run = Self.executeWithPrivileges else {
            return errAuthorizationDenied
        }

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

        var pipe: UnsafeMutablePointer<FILE>?
        let execStatus = tool.withCString { toolPath in
            buffer.withMemoryRebound(
                to: UnsafeMutablePointer<CChar>.self,
                capacity: arguments.count + 1
            ) { pointer in
                run(auth, toolPath, 0, pointer, &pipe)
            }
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
    static let enabledAtKey = "lidAwakeEnabledAt"

    @Published private(set) var isActive = false
    @Published private(set) var isBusy = false
    @Published var errorMessage: String?

    private init() {}

    /// Reads the real system state and syncs the switch with it.
    func refresh() {
        resetIfRebooted()
        let active = LidAwakeSystem.isSleepDisabled()
        isActive = active
        if !active {
            clearStoredState()
        }
    }

    /// Turns the closed-lid sleep prevention on or off. The first toggle asks
    /// once for admin approval to install the sudoers rule; all later toggles
    /// run without a dialog.
    func setEnabled(_ enabled: Bool) {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil

        Task {
            let result = await Task.detached(priority: .userInitiated) { () -> (OSStatus, Bool) in
                var status: OSStatus = errAuthorizationSuccess

                if !LidAwakeSystem.runPmsetWithSudo(disabled: !enabled) {
                    status = LidAwakeSystem.installSudoRule()
                    if status == errAuthorizationSuccess,
                       !LidAwakeSystem.runPmsetWithSudo(disabled: !enabled) {
                        status = errAuthorizationDenied
                    }
                }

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
            errorMessage = nil
            if wanted {
                UserDefaults.standard.set(true, forKey: Self.defaultsKey)
                UserDefaults.standard.set(Date(), forKey: Self.enabledAtKey)
            } else {
                clearStoredState()
            }
        } else {
            if !active {
                clearStoredState()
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
            clearStoredState()
            return
        }

        if !LidAwakeSystem.runPmsetWithSudo(disabled: true) {
            _ = LidAwakeAdmin.shared.runAsAdmin(
                tool: LidAwakeSystem.pmsetPath,
                arguments: ["-a", "disablesleep", "1"],
                allowInteraction: false
            )
        }

        if !LidAwakeSystem.isSleepDisabled() {
            clearStoredState()
        }
    }

    private func clearStoredState() {
        UserDefaults.standard.set(false, forKey: Self.defaultsKey)
        UserDefaults.standard.removeObject(forKey: Self.enabledAtKey)
    }

    /// A leftover `disablesleep 1` from before a reboot must not stay active
    /// unnoticed. The state is reset as soon as the app starts after a reboot.
    private func resetIfRebooted() {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: Self.defaultsKey),
              let enabledAt = defaults.object(forKey: Self.enabledAtKey) as? Date else {
            return
        }

        let bootDate = Date().addingTimeInterval(-ProcessInfo.processInfo.systemUptime)
        guard bootDate > enabledAt else { return }

        if LidAwakeSystem.isSleepDisabled() {
            _ = LidAwakeSystem.runPmsetWithSudo(disabled: true)
        }
        clearStoredState()
    }
}

// MARK: - App-Delegate

/// Resets the sleep setting on a normal quit and after a reboot so the Mac
/// never stays awake unnoticed.
final class MacAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        LidAwakeController.shared.refresh()
    }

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

            Text("The first time, macOS asks once for administrator approval. After that the switch works without a password.")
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
