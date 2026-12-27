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

    /// Result of one privileged call: success flag plus stderr detail.
    struct CommandResult {
        let ok: Bool
        let detail: String?
    }

    /// Runs `pmset` without a password through the installed sudoers rule.
    /// `disabled` is the value written to `disablesleep` (`true` = 1).
    static func runPmsetWithSudo(disabled: Bool) -> CommandResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: sudoPath)
        process.arguments = ["-n", pmsetPath, "-a", "disablesleep", disabled ? "1" : "0"]
        let errorPipe = Pipe()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorPipe

        do {
            try process.run()
        } catch {
            return CommandResult(ok: false, detail: error.localizedDescription)
        }

        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let errorText = String(data: errorData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return CommandResult(
            ok: process.terminationStatus == 0,
            detail: (errorText?.isEmpty == false) ? errorText : nil
        )
    }

    /// Installs a narrow sudoers rule once, using the normal admin dialog.
    /// The rule allows only the current user and only the two exact pmset
    /// commands for `disablesleep 1` and `disablesleep 0`.
    static func installSudoRule() -> LidAwakeAdmin.Result {
        let user = NSUserName()
        guard !user.isEmpty,
              user.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil else {
            return LidAwakeAdmin.Result(status: errAuthorizationDenied, detail: "Invalid user name.")
        }

        let rule = """
        # Managed by Toolbox: keep the Mac awake with the lid closed
        \(user) ALL=(root) NOPASSWD: \(pmsetPath) -a disablesleep 1, \(pmsetPath) -a disablesleep 0
        """

        let script = """
        set -e
        PATH=/usr/bin:/bin:/usr/sbin:/sbin
        TMP=\(shellQuoted(sudoersTempPath))
        trap 'rm -f "$TMP"' EXIT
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
/// system dialog. Uses `osascript … with administrator privileges`, which is
/// stable on macOS 27 unlike the deprecated `AuthorizationExecuteWithPrivileges`.
/// The shell script is passed as an argument, so the AppleScript layer never
/// re-parses it.
nonisolated final class LidAwakeAdmin: @unchecked Sendable {
    static let shared = LidAwakeAdmin()

    struct Result {
        let status: OSStatus
        let detail: String?
    }

    private static let osascriptPath = "/usr/bin/osascript"

    private init() {}

    /// - Parameter allowInteraction: `false` while the app quits, so it never
    ///   shows a password dialog during termination.
    func runAsAdmin(tool: String, arguments: [String], allowInteraction: Bool) -> Result {
        guard allowInteraction else {
            return Result(
                status: errAuthorizationInteractionNotAllowed,
                detail: "Administrator approval is not allowed while the app quits."
            )
        }

        let command = ([tool] + arguments)
            .map(Self.shellQuoted)
            .joined(separator: " ")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: Self.osascriptPath)
        process.arguments = [
            "-e", "on run argv",
            "-e", "do shell script (item 1 of argv) with administrator privileges",
            "-e", "end run",
            command
        ]
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
        } catch {
            return Result(status: errAuthorizationToolExecuteFailure, detail: error.localizedDescription)
        }

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        if process.terminationStatus == 0 {
            return Result(status: errAuthorizationSuccess, detail: nil)
        }

        let errorText = String(data: errorData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let outputText = String(data: outputData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let combined = errorText.isEmpty ? outputText : errorText

        if combined.contains("(-128)")
            || combined.lowercased().contains("cancel")
            || combined.contains("abgebrochen")
            || combined.contains("annulé")
            || combined.contains("cancelado") {
            return Result(status: errAuthorizationCanceled, detail: nil)
        }

        let lastLine = combined
            .split(whereSeparator: \.isNewline)
            .last
            .map(String.init) ?? combined
        let detail = lastLine.isEmpty
            ? "osascript exit status \(process.terminationStatus)"
            : String(lastLine.prefix(200))
        return Result(status: errAuthorizationToolExecuteFailure, detail: detail)
    }

    private static func shellQuoted(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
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
        if active {
            // Keep the quit restore active even if the stored state was lost.
            if !UserDefaults.standard.bool(forKey: Self.defaultsKey) {
                UserDefaults.standard.set(true, forKey: Self.defaultsKey)
                UserDefaults.standard.set(Date(), forKey: Self.enabledAtKey)
            }
        } else {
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
            let result = await Task.detached(priority: .userInitiated) { () -> (OSStatus, Bool, String?) in
                var status: OSStatus = errAuthorizationSuccess
                var detail: String?

                let sudoResult = LidAwakeSystem.runPmsetWithSudo(disabled: enabled)
                if !sudoResult.ok {
                    let install = LidAwakeSystem.installSudoRule()
                    status = install.status
                    detail = install.detail
                    if status == errAuthorizationSuccess {
                        let retry = LidAwakeSystem.runPmsetWithSudo(disabled: enabled)
                        if !retry.ok {
                            status = errAuthorizationToolExecuteFailure
                            detail = retry.detail ?? sudoResult.detail
                        }
                    }
                }

                let active = LidAwakeSystem.isSleepDisabled()
                if status == errAuthorizationSuccess && active != enabled {
                    detail = "SleepDisabled is \(active ? 1 : 0), expected \(enabled ? 1 : 0)."
                }
                return (status, active, detail)
            }.value

            apply(result.0, active: result.1, wanted: enabled, detail: result.2)
        }
    }

    private func apply(_ status: OSStatus, active: Bool, wanted: Bool, detail: String?) {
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
            errorMessage = Self.message(for: status, detail: detail)
        }
    }

    private static func message(for status: OSStatus, detail: String?) -> String {
        let base: String
        switch status {
        case errAuthorizationCanceled:
            base = String(localized: "Administrator approval was canceled. The setting was not changed.")
        case errAuthorizationDenied:
            base = String(localized: "Administrator approval was denied. Toolbox needs administrator rights to change the lid sleep setting.")
        default:
            base = String(localized: "The lid sleep setting could not be changed.")
        }

        var extra: [String] = []
        if status != errAuthorizationSuccess {
            extra.append("Status \(status)")
        }
        if let detail, !detail.isEmpty {
            extra.append(detail)
        }
        return extra.isEmpty ? base : "\(base) (\(extra.joined(separator: ", ")))"
    }

    /// Restores normal sleep behavior when the app quits and the switch is on.
    /// Runs without a password dialog.
    func restoreOnQuit() {
        guard UserDefaults.standard.bool(forKey: Self.defaultsKey) else { return }

        guard LidAwakeSystem.isSleepDisabled() else {
            clearStoredState()
            return
        }

        if !LidAwakeSystem.runPmsetWithSudo(disabled: false).ok {
            _ = LidAwakeAdmin.shared.runAsAdmin(
                tool: LidAwakeSystem.pmsetPath,
                arguments: ["-a", "disablesleep", "0"],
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
            _ = LidAwakeSystem.runPmsetWithSudo(disabled: false)
            // If the reset failed, keep the stored state so quit and the next
            // launch try again instead of leaving disablesleep 1 unmanaged.
            if LidAwakeSystem.isSleepDisabled() {
                return
            }
        }
        clearStoredState()
    }
}

// MARK: - Menüleiste

#if os(macOS)
extension Notification.Name {
    /// Asks the running Mac app to open the settings sheet.
    static let macOpenSettings = Notification.Name("Toolbox.macOpenSettings")
}

/// Content of the menu bar symbol for "Keep awake". Uses the shared controller
/// so the menu and the switch in the app always show the same state.
struct MacKeepAwakeMenuBarContent: View {
    @ObservedObject private var controller = LidAwakeController.shared
    @Environment(\.openWindow) private var openWindow

    private var toggleBinding: Binding<Bool> {
        Binding(
            get: { controller.isActive },
            set: { controller.setEnabled($0) }
        )
    }

    var body: some View {
        Text(controller.isActive ? "Keep awake active" : "Keep awake off")

        Toggle("Keep awake", isOn: toggleBinding)
            .disabled(controller.isBusy)

        Divider()

        Button("Open Toolbox") {
            openToolbox()
        }

        Button("Settings…") {
            openToolbox()
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .macOpenSettings, object: nil)
            }
        }
    }

    private func openToolbox() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
#endif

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
                    Text("While on, the Mac does not sleep when the lid is closed. Turning it off or quitting Toolbox restores normal sleep behavior.")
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

            Text("The first time, macOS asks once for your Mac password to install the rule. After that, the switch works without a password.")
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
