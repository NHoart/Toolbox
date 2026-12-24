#if os(macOS)
import SwiftUI

/// Mac page for Wake-on-LAN: saved devices on the left, add form on the right.
struct MacWakeOnLANPage: View {
    @Binding var showSettings: Bool

    @StateObject private var store = WakeDeviceStore()

    @State private var name = ""
    @State private var macAddress = ""
    @State private var broadcastAddress = ""
    @State private var formError: String?
    @State private var feedback: String?
    @State private var feedbackIsError = false

    var body: some View {
        MacPage(title: "Wake-on-LAN",
                subtitle: "Wake devices in the local network",
                showSettings: $showSettings) {
            HStack(alignment: .top, spacing: 18) {
                devicesCard
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .macGlassCard(tint: MacTheme.mint.opacity(0.10))

                addCard
                    .frame(width: 300, alignment: .leading)
                    .macGlassCard(tint: MacTheme.cyan.opacity(0.10))
            }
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
                Text(feedback)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(feedbackIsError ? .red : MacTheme.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.system(size: 10.5))
                Text("To wake a Mac, turn on “Wake for network access” in that Mac’s Energy settings. On Apple silicon Macs, Wi-Fi handles this.")
                    .font(.system(size: 10.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func deviceRow(_ device: WakeDevice) -> some View {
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

            Button {
                wake(device)
            } label: {
                Label("Wake", systemImage: "power")
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .buttonStyle(.glassProminent)
            .tint(MacTheme.mint)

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
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
    }

    // MARK: Add form

    private var addCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            MacCardHeader(title: "ADD DEVICE", systemImage: "plus.circle.fill", tint: MacTheme.cyan)

            MacField(title: "Name",
                     placeholder: "e.g. Living room PC",
                     text: $name)

            MacField(title: "MAC address",
                     placeholder: "AA-BB-CC-DD-EE-FF",
                     formatsAsMACAddress: true,
                     text: $macAddress)

            MacField(title: "Broadcast address (optional)",
                     placeholder: "255.255.255.255",
                     text: $broadcastAddress)

            if let formError {
                Text(formError)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()
                Button("Add") {
                    addDevice()
                }
                .buttonStyle(.glassProminent)
                .tint(MacTheme.cyan)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: Actions

    private func addDevice() {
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
            feedbackIsError = false
            feedback = String(localized: "Magic packet sent to \(device.name) (\(address)).")
        } catch {
            feedbackIsError = true
            feedback = error.localizedDescription
        }
    }
}
#endif
