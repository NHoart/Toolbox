import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// iPhone, iPad and Vision Pro view for Wake-on-LAN.
struct WakeOnLANView: View {
    @StateObject private var store = WakeDeviceStore()

    @State private var isAddingDevice = false
    @State private var feedback: String?
    @State private var errorTopic: WakeHelpTopic = .general
    @State private var errorSystem: ShutdownSystem?
    @State private var help: WakeErrorHelp?
    @State private var editingDevice: WakeDevice?
    @State private var shutdownRequests: Set<UUID> = []
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            Form {
                Section("Devices") {
                    if store.devices.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("No devices yet")
                                .font(.headline)
                            Text("Use the plus button at the top right to add a device with its MAC address.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    } else {
                        ForEach(store.devices) { device in
                            deviceRow(device)
                        }
                    }

                    if let feedback {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(feedback)
                                .font(.footnote)
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                            Button {
                                help = WakeErrorHelp(topic: errorTopic, system: errorSystem)
                            } label: {
                                Image(systemName: "info.circle")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(Text("Info"))
                        }
                    }
                }

                Section {
                    EmptyView()
                } footer: {
                    Text("To wake a Mac, turn on “Wake for network access” in that Mac’s Energy settings. On Apple silicon Macs, Wi-Fi handles this.")
                    Text("To shut down a device, set up SSH access for it with the gear button.")
                }

            }
            .navigationTitle("Wake-on-LAN")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isAddingDevice = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Text("Add device"))
                }
            }
            .macSettingsToolbar()
            .sheet(item: $editingDevice) { device in
                ShutdownSettingsSheet(store: store, device: device)
            }
            .sheet(isPresented: $isAddingDevice) {
                AddWakeDeviceSheet(store: store)
            }
            .sheet(item: $help) { help in
                WakeErrorHelpSheet(help: help)
            }
        }
    }

    private func deviceRow(_ device: WakeDevice) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name)
                        .font(.headline)
                    Text(device.macAddress)
                        .font(.caption)
                        .monospaced()
                        .foregroundStyle(.secondary)
                    Text(device.effectiveBroadcast)
                        .font(.caption2)
                        .monospaced()
                        .foregroundStyle(.tertiary)
                }

                Spacer(minLength: 8)

                Button {
                    editingDevice = device
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel(Text("Shutdown access"))
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    wakeButton(device)
                    shutdownButton(device)
                }
            } else {
                HStack(spacing: 10) {
                    wakeButton(device)
                    shutdownButton(device)
                }
            }

            if !device.canShutDown {
                Button {
                    editingDevice = device
                } label: {
                    Label("Set up SSH access", systemImage: "key")
                        .font(.footnote.weight(.semibold))
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 2)
        .swipeActions(edge: .trailing) {
            Button("Delete", role: .destructive) {
                store.remove(device)
            }
        }
    }

    private func wakeButton(_ device: WakeDevice) -> some View {
        ActionFeedbackButton(
            title: "Wake",
            prominent: true,
            compact: true,
            wrapsLabel: true,
            labelFont: .subheadline.weight(.semibold),
            action: { try wake(device) },
            onStart: { feedback = nil },
            onError: { error in
                errorTopic = WakeHelpTopic.topic(for: error)
                errorSystem = device.ssh?.system
                feedback = error.localizedDescription
            }
        )
        .frame(maxWidth: .infinity)
    }

    private func shutdownButton(_ device: WakeDevice) -> some View {
        ActionFeedbackButton(
            title: "Shut down",
            prominent: false,
            compact: true,
            wrapsLabel: true,
            confirmTitle: "Confirm",
            labelFont: .subheadline.weight(.semibold),
            showsProgressWhileRunning: true,
            isEnabled: device.canShutDown,
            externalTrigger: Binding(
                get: { shutdownRequests.contains(device.id) },
                set: { if !$0 { shutdownRequests.remove(device.id) } }
            ),
            action: { try await performShutdown(device) },
            onStart: { feedback = nil },
            onError: { error in
                errorTopic = WakeHelpTopic.topic(for: error)
                errorSystem = device.ssh?.system
                feedback = error.localizedDescription
            }
        )
        .frame(maxWidth: .infinity)
        .accessibilityHint(device.canShutDown
            ? Text("Shuts the device down over SSH.")
            : Text("Set up SSH access for this device first."))
    }

    private func wake(_ device: WakeDevice) throws {
        try MagicPacket.send(macAddress: device.macAddress, broadcastAddress: device.effectiveBroadcast)
    }

    private func performShutdown(_ device: WakeDevice) async throws {
        try await SSHShutdownService.shutdown(device)
    }
}

/// Setup instructions shared by the add-device form and the SSH settings.
enum WakeSetupHints {
    static var wake: String {
        String(localized: "To wake: the device must be in the same network and wake-on-LAN must be on. On a Mac, turn on “Wake for network access” in Energy settings.")
    }

    static var shutdown: [String] {
        [
            String(localized: "Windows: Settings → System → Optional features → Add an optional feature → OpenSSH Server. Start the service in PowerShell (admin): Start-Service sshd"),
            String(localized: "Mac: System Settings → General → Sharing → Remote Login. Allow the shutdown command without a password in /etc/sudoers.d so it can run unattended."),
            String(localized: "Host/IP and port must be correct. Enter the user name and a password or an SSH key in the gear settings.")
        ]
    }

    static var macLookup: String {
        String(localized: "Where to find the MAC address: Mac: System Settings → Network → Wi-Fi/Ethernet → Details → Hardware address, or in Terminal: ifconfig en0 | grep ether. Windows: Settings → Network & Internet → Properties of the connection → “Physical address”, or in Command Prompt: ipconfig /all.")
    }
}

/// Bullet list of setup hints.
struct WakeSetupHintList: View {
    let hints: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(hints, id: \.self) { hint in
                HStack(alignment: .top, spacing: 6) {
                    Text("•")
                    Text(verbatim: hint)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
    }
}

/// Wake hint first, then the SSH hints marked as only needed for shutdown.
struct WakeSetupHintsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            WakeSetupHintList(hints: [WakeSetupHints.wake])
            Text("Only needed for shutdown")
                .font(.footnote.weight(.semibold))
                .padding(.top, 4)
                .accessibilityAddTraits(.isHeader)
            Text("Waking with Wake-on-LAN needs no SSH setup.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            WakeSetupHintList(hints: WakeSetupHints.shutdown)
            if let command = ShutdownSystem.macos.setupCommand {
                Text("Run this command in Terminal on the Mac and enter the Mac password once:")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                SetupCommandCopyView(command: command)
            }
        }
    }
}

/// Shows a shell command with a copy button and a short confirmation.
struct SetupCommandCopyView: View {
    let command: String
    @State private var copied = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(verbatim: command)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button {
                copyToPasteboard(command)
                copied = true
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    copied = false
                }
            } label: {
                Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel(Text(copied ? "Copied" : "Copy command"))
        }
        .padding(.vertical, 2)
    }
}

/// Sheet for a failed wake or shutdown action. It keeps the copyable setup
/// command and the "Copied" confirmation visible after a tap.
struct WakeErrorHelpSheet: View {
    @Environment(\.dismiss) private var dismiss
    let help: WakeErrorHelp

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(help.title)
                        .font(.headline)
                    Text(help.message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    if let command = help.copyCommand {
                        Text("Run this command in Terminal on the Mac and enter the Mac password once:")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        SetupCommandCopyView(command: command)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
            }
            .navigationTitle(Text("Info"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Okay") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(width: 460, height: 360)
        #else
        .presentationDetents([.medium, .large])
        #endif
    }
}

/// Copies a string to the system pasteboard on iOS, iPadOS, visionOS and macOS.
func copyToPasteboard(_ text: String) {
    #if os(macOS)
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    #else
    UIPasteboard.general.string = text
    #endif
}

/// Small info element next to the MAC address field.
struct WakeMACAddressHint: View {
    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "info.circle")
                .accessibilityHidden(true)
            Text(verbatim: WakeSetupHints.macLookup)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}

/// Sheet that adds a Wake-on-LAN device. Opens from the plus button.
private struct AddWakeDeviceSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ObservedObject var store: WakeDeviceStore

    @State private var name = ""
    @State private var macAddress = ""
    @State private var broadcastAddress = ""
    @State private var formError: String?
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("Add device") {
                    TextField("Name", text: $name)
                        .focused($isInputFocused)

                    macAddressField
                    WakeMACAddressHint()

                    TextField("Broadcast address (optional)", text: $broadcastAddress)
                        .focused($isInputFocused)
                        #if os(iOS)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        #endif
                    Text("Default: 255.255.255.255")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    if let formError {
                        Text(formError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section("Setup for shutdown and wake") {
                    WakeSetupHintsView()
                }
            }
            // The sheet's native navigation bar sits lower than the bar of the
            // view behind it. This header keeps Cancel and Add at the same
            // height as the back button and title of the main navigation bar.
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack(spacing: 8) {
                    Button("Cancel") { dismiss() }
                        .buttonStyle(.glass)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 4)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Text("Add device")
                            .font(.headline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    Spacer(minLength: 4)
                    Button("Add") { addDevice() }
                        .buttonStyle(.glass)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(.bar)
            }
            .ignoresSafeArea(.container, edges: .top)
        }
    }

    @ViewBuilder
    private var macAddressField: some View {
        #if os(iOS)
        MACAddressField(text: $macAddress)
            .frame(maxWidth: .infinity)
            .accessibilityLabel(Text("MAC address"))
        #else
        TextField("MAC address", text: $macAddress)
            .focused($isInputFocused)
            .onChange(of: macAddress) { _, newValue in
                let formatted = MACAddress.formatInput(newValue)
                if formatted != newValue { macAddress = formatted }
            }
        #endif
    }

    private func addDevice() {
        isInputFocused = false
        #if os(iOS)
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
        #endif
        do {
            try store.add(name: name, macAddress: macAddress, broadcastAddress: broadcastAddress)
            dismiss()
        } catch {
            formError = error.localizedDescription
        }
    }
}
