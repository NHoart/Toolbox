import SwiftUI
#if os(iOS)
import UIKit
#endif

/// iPhone, iPad and Vision Pro view for Wake-on-LAN.
struct WakeOnLANView: View {
    @StateObject private var store = WakeDeviceStore()

    @State private var name = ""
    @State private var macAddress = ""
    @State private var broadcastAddress = ""
    @State private var formError: String?
    @State private var feedback: String?
    @State private var editingDevice: WakeDevice?
    @State private var pendingShutdown: WakeDevice?
    @State private var shuttingDownID: UUID?
    @FocusState private var isInputFocused: Bool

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
                }

                Section {
                    EmptyView()
                } footer: {
                    Text("To wake a Mac, turn on “Wake for network access” in that Mac’s Energy settings. On Apple silicon Macs, Wi-Fi handles this.")
                    Text("To shut down a device, set up SSH access for it with the gear button.")
                }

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

                    Button("Add") {
                        addDevice()
                    }
                }
            }
            .navigationTitle("Wake-on-LAN")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Cancel") {
                        dismissKeyboard()
                    }
                }
            }
            .macSettingsToolbar()
            .alert("Wake-on-LAN", isPresented: feedbackBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(feedback ?? "")
            }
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
                    performShutdown(device)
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

    private var feedbackBinding: Binding<Bool> {
        Binding(
            get: { feedback != nil },
            set: { if !$0 { feedback = nil } }
        )
    }

    private func deviceRow(_ device: WakeDevice) -> some View {
        HStack(spacing: 12) {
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

            Button("Wake") {
                wake(device)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            Button {
                pendingShutdown = device
            } label: {
                if shuttingDownID == device.id {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text("Shut down")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(!device.canShutDown || shuttingDownID != nil)
            .accessibilityHint(device.canShutDown
                ? Text("Shuts the device down over SSH.")
                : Text("Set up SSH access for this device first."))

            Button {
                editingDevice = device
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel(Text("Shutdown access"))
        }
        .swipeActions(edge: .trailing) {
            Button("Delete", role: .destructive) {
                store.remove(device)
            }
        }
    }

    private func dismissKeyboard() {
        isInputFocused = false
        #if os(iOS)
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
        #endif
    }

    private func addDevice() {
        dismissKeyboard()
        do {
            try store.add(name: name, macAddress: macAddress, broadcastAddress: broadcastAddress)
            name = ""
            macAddress = ""
            broadcastAddress = ""
            formError = nil
        } catch {
            formError = error.localizedDescription
        }
    }

    private func wake(_ device: WakeDevice) {
        let address = device.effectiveBroadcast
        do {
            try MagicPacket.send(macAddress: device.macAddress, broadcastAddress: address)
            feedback = String(localized: "Magic packet sent to \(device.name) (\(address)).")
        } catch {
            feedback = error.localizedDescription
        }
    }

    private func performShutdown(_ device: WakeDevice) {
        shuttingDownID = device.id
        Task { @MainActor in
            do {
                try await SSHShutdownService.shutdown(device)
                feedback = String(format: String(localized: "%@ is shutting down."), device.name)
            } catch {
                feedback = error.localizedDescription
            }
            shuttingDownID = nil
        }
    }
}
