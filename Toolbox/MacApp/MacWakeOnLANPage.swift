#if os(macOS)
import SwiftUI

/// Mac page for Wake-on-LAN: saved devices with a plus button in the header
/// that opens the add form as a sheet.
struct MacWakeOnLANPage: View {
    @Binding var showSettings: Bool

    @StateObject private var store = WakeDeviceStore()

    @State private var isAddingDevice = false
    @State private var feedback: String?
    @State private var feedbackIsError = false
    @State private var errorTopic: WakeHelpTopic = .general
    @State private var errorSystem: ShutdownSystem?
    @State private var help: WakeErrorHelp?
    @State private var editingDevice: WakeDevice?
    @State private var shutdownRequests: Set<UUID> = []

    var body: some View {
        MacPage(title: "Wake-on-LAN",
                subtitle: "Wake devices in the local network",
                showSettings: $showSettings,
                actionSystemImage: "plus",
                actionLabel: "Add device",
                action: { isAddingDevice = true }) {
            devicesCard
                .frame(maxWidth: .infinity, alignment: .leading)
                .macGlassCard(tint: MacTheme.mint.opacity(0.10))
        }
        .sheet(isPresented: $isAddingDevice) {
            MacAddWakeDeviceSheet(store: store)
        }
        .alert(
            Text(help?.title ?? ""),
            isPresented: Binding(
                get: { help != nil },
                set: { if !$0 { help = nil } }
            ),
            presenting: help
        ) { help in
            if let help, let command = help.copyCommand {
                Button("Copy command") { copyToPasteboard(command) }
            }
            Button("Okay", role: .cancel) { self.help = nil }
        } message: { help in
            Text(help?.message ?? "")
        }
    }

    // MARK: Devices

    private var devicesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            MacCardHeader(title: "DEVICES", systemImage: "power", tint: MacTheme.mint)

            if store.devices.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "power")
                        .font(.system(size: 20, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("No devices yet")
                        .font(.system(size: 11.5, weight: .medium))
                    Text("Add a device with its MAC address to wake it.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.devices) { device in
                        deviceRow(device)
                    }
                }
            }

            if let feedback {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(feedback)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(feedbackIsError ? .red : MacTheme.mint)
                        .fixedSize(horizontal: false, vertical: true)
                    if feedbackIsError {
                        Button {
                            help = WakeErrorHelp(topic: errorTopic, system: errorSystem)
                        } label: {
                            Image(systemName: "info.circle")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.red)
                        }
                        .buttonStyle(.plain)
                        .help("Info")
                        .accessibilityLabel(Text("Info"))
                    }
                }
            }

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.system(size: 10.5))
                VStack(alignment: .leading, spacing: 4) {
                    Text("To wake a Mac, turn on “Wake for network access” in that Mac’s Energy settings. On Apple silicon Macs, Wi-Fi handles this.")
                    Text("To shut down a device, set up SSH access for it with the gear button.")
                }
                .font(.system(size: 10.5))
                .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .sheet(item: $editingDevice) { device in
            ShutdownSettingsSheet(store: store, device: device)
        }
    }

    private func deviceRow(_ device: WakeDevice) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            deviceRowContent(device)
            if !device.canShutDown {
                Button {
                    editingDevice = device
                } label: {
                    Label("Set up SSH access", systemImage: "key")
                        .font(.system(size: 10.5, weight: .semibold))
                }
                .buttonStyle(.glass)
                .controlSize(.small)
                .padding(.leading, 10)
                .padding(.bottom, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
    }

    private func deviceRowContent(_ device: WakeDevice) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                Text(device.macAddress)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                Text(device.effectiveBroadcast)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 6)

            ActionFeedbackButton(
                title: "Wake",
                systemImage: "power",
                prominent: true,
                tint: MacTheme.mint,
                action: { try wake(device) },
                onStart: {
                    feedback = nil
                    feedbackIsError = false
                },
                onError: { error in
                    feedbackIsError = true
                    errorTopic = WakeHelpTopic.topic(for: error)
                    errorSystem = device.ssh?.system
                    feedback = error.localizedDescription
                }
            )

            ActionFeedbackButton(
                title: "Shut down",
                systemImage: "poweroff",
                prominent: false,
                confirmTitle: "Confirm",
                showsProgressWhileRunning: true,
                isEnabled: device.canShutDown,
                externalTrigger: Binding(
                    get: { shutdownRequests.contains(device.id) },
                    set: { if !$0 { shutdownRequests.remove(device.id) } }
                ),
                action: { try await performShutdown(device) },
                onStart: {
                    feedback = nil
                    feedbackIsError = false
                },
                onError: { error in
                    feedbackIsError = true
                    errorTopic = WakeHelpTopic.topic(for: error)
                    errorSystem = device.ssh?.system
                    feedback = error.localizedDescription
                }
            )
            .help(device.canShutDown
                  ? "Shuts the device down over SSH."
                  : "Set up SSH access for this device first.")

            Button {
                editingDevice = device
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 10.5, weight: .semibold))
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help("Shutdown access")

            Button {
                store.remove(device)
                if store.devices.isEmpty {
                    feedback = nil
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 10.5, weight: .semibold))
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help("Delete")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    // MARK: Actions

    private func wake(_ device: WakeDevice) throws {
        try MagicPacket.send(macAddress: device.macAddress, broadcastAddress: device.effectiveBroadcast)
    }

    private func performShutdown(_ device: WakeDevice) async throws {
        try await SSHShutdownService.shutdown(device)
    }
}

/// Sheet that adds a Wake-on-LAN device on the Mac. Opens from the plus button.
private struct MacAddWakeDeviceSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: WakeDeviceStore

    @State private var name = ""
    @State private var macAddress = ""
    @State private var broadcastAddress = ""
    @State private var formError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            MacCardHeader(title: "ADD DEVICE", systemImage: "plus.circle.fill", tint: MacTheme.cyan)

            MacField(title: "Name",
                     placeholder: "e.g. Living room PC",
                     text: $name)

            MacField(title: "MAC address",
                     placeholder: "AA-BB-CC-DD-EE-FF",
                     formatsAsMACAddress: true,
                     text: $macAddress)
            WakeMACAddressHint()
                .padding(.top, -8)

            MacField(title: "Broadcast address (optional)",
                     placeholder: "255.255.255.255",
                     text: $broadcastAddress)

            if let formError {
                Text(formError)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Setup for shutdown and wake")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            WakeSetupHintsView()

            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(.glass)
                Spacer()
                Button("Add") {
                    addDevice()
                }
                .buttonStyle(.glassProminent)
                .tint(MacTheme.cyan)
            }
        }
        .padding(24)
        .frame(width: 380)
    }

    private func addDevice() {
        do {
            try store.add(name: name, macAddress: macAddress, broadcastAddress: broadcastAddress)
            dismiss()
        } catch {
            formError = error.localizedDescription
        }
    }
}
#endif
