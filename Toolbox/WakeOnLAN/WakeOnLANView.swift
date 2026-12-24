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
}
