import SwiftUI
#if os(iOS)
import UIKit
#endif

/// iPhone, iPad and Vision Pro view for Wake-on-LAN.
struct WakeOnLANView: View {
    @StateObject private var store = WakeDeviceStore()

    @State private var isAddingDevice = false
    @State private var feedback: String?
    @State private var editingDevice: WakeDevice?
    @State private var pendingShutdown: WakeDevice?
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
                            Text("Add a device with its MAC address to wake it.")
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
                        Text(feedback)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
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
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("Cancel") {
                        dismissKeyboard()
                    }
                    Button {
                        isAddingDevice = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Text("Add device"))
                }
            }
            .macSettingsToolbar()
            .confirmationDialog(
                pendingShutdown.map { String(format: String(localized: "Shut down %@?"), $0.name) } ?? "",
                isPresented: Binding(
                    get: { pendingShutdown != nil },
                    set: { if !$0 { pendingShutdown = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingShutdown
            ) { device in
                Button("Shut down", role: .destructive) {
                    pendingShutdown = nil
                    shutdownRequests.insert(device.id)
                }
                Button("Cancel", role: .cancel) {
                    pendingShutdown = nil
                }
            } message: { device in
                Text(String(format: String(localized: "%@ will shut down now."), device.name))
            }
            .sheet(item: $editingDevice) { device in
                ShutdownSettingsSheet(store: store, device: device)
            }
            .sheet(isPresented: $isAddingDevice) {
                AddWakeDeviceSheet(store: store)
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
            onError: { feedback = $0 }
        )
        .frame(maxWidth: .infinity)
    }

    private func shutdownButton(_ device: WakeDevice) -> some View {
        ActionFeedbackButton(
            title: "Shut down",
            prominent: false,
            compact: true,
            wrapsLabel: true,
            labelFont: .subheadline.weight(.semibold),
            showsProgressWhileRunning: true,
            isEnabled: device.canShutDown,
            onTap: { pendingShutdown = device },
            externalTrigger: Binding(
                get: { shutdownRequests.contains(device.id) },
                set: { if !$0 { shutdownRequests.remove(device.id) } }
            ),
            action: { try await performShutdown(device) },
            onStart: { feedback = nil },
            onError: { feedback = $0 }
        )
        .frame(maxWidth: .infinity)
        .accessibilityHint(device.canShutDown
            ? Text("Shuts the device down over SSH.")
            : Text("Set up SSH access for this device first."))
    }

    private func dismissKeyboard() {
        #if os(iOS)
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
        #endif
    }

    private func wake(_ device: WakeDevice) throws {
        try MagicPacket.send(macAddress: device.macAddress, broadcastAddress: device.effectiveBroadcast)
    }

    private func performShutdown(_ device: WakeDevice) async throws {
        try await SSHShutdownService.shutdown(device)
    }
}

/// Sheet that adds a Wake-on-LAN device. Opens from the plus button.
private struct AddWakeDeviceSheet: View {
    @Environment(\.dismiss) private var dismiss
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

                    TextField("Broadcast address (optional)", text: $broadcastAddress)
                        .focused($isInputFocused)
                        #if os(iOS)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        #endif

                    if let formError {
                        Text(formError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(Text("Add device"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addDevice() }
                }
            }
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
