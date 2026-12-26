import SwiftUI

/// Sheet for the SSH access of one saved device. Shared by iPhone, iPad,
/// Vision Pro and Mac.
struct ShutdownSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var store: WakeDeviceStore
    let device: WakeDevice

    @State private var broadcastAddress: String
    @State private var system: ShutdownSystem
    @State private var host: String
    @State private var port: String
    @State private var username: String
    @State private var auth: SSHAuthMethod
    @State private var secret: String = ""
    @State private var errorMessage: String?

    init(store: WakeDeviceStore, device: WakeDevice) {
        self.store = store
        self.device = device
        let existing = device.ssh
        _broadcastAddress = State(initialValue: device.effectiveBroadcast)
        _system = State(initialValue: existing?.system ?? .windows)
        _host = State(initialValue: existing?.host ?? "")
        _port = State(initialValue: String(existing?.port ?? SSHConfiguration.defaultPort))
        _username = State(initialValue: existing?.username ?? "")
        _auth = State(initialValue: existing?.auth ?? .password)
    }

    private var hasSavedSecret: Bool {
        device.ssh?.hasSecret == true && (device.ssh?.auth == auth)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Wake-on-LAN") {
                    TextField("Broadcast address", text: $broadcastAddress)
                        #if os(iOS)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        #endif
                    Text("Default: 255.255.255.255")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Shutdown (SSH)") {
                    Text("Only needed for shutdown")
                        .font(.footnote.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Waking with Wake-on-LAN needs no SSH setup.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Toolbox logs in to the device over SSH and runs one shutdown command. The password or key is stored in the Keychain.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Target device") {
                    Picker("System", selection: $system) {
                        ForEach(ShutdownSystem.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }

                    TextField("Host name or IP address", text: $host)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        #endif

                    TextField("Port", text: $port)
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif

                    TextField("User name", text: $username)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
                }

                Section("Login") {
                    Picker("Login method", selection: $auth) {
                        ForEach(SSHAuthMethod.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)

                    if auth == .password {
                        SecureField(hasSavedSecret ? "Password (leave empty to keep it)" : "Password",
                                    text: $secret)
                    } else {
                        if hasSavedSecret {
                            Text("A key is already saved. Leave the field empty to keep it.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        TextEditor(text: $secret)
                            .font(.system(.caption, design: .monospaced))
                            .frame(minHeight: 110)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                        Text("Paste an unencrypted Ed25519 key in OpenSSH format (BEGIN OPENSSH PRIVATE KEY).")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Command and setup") {
                    Text(String(format: String(localized: "Command: %@"), system.shutdownCommand))
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                    Text("Only needed for shutdown")
                        .font(.footnote.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Waking with Wake-on-LAN needs no SSH setup.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(system.setupHint)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let command = system.setupCommand {
                        Text("Run this command in Terminal on the Mac and enter the Mac password once:")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        SetupCommandCopyView(command: command)
                    }
                    Text("Host/IP and port must be correct. Enter the user name and a password or an SSH key in the gear settings.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(Text("Shutdown access"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
    }

    private func save() {
        do {
            try store.updateBroadcast(for: device, broadcastAddress: broadcastAddress)

            let wantsSSH = device.ssh != nil
                || !host.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !secret.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if wantsSSH {
                let trimmedPort = Int(port.trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
                let configuration = SSHConfiguration(
                    host: host,
                    port: trimmedPort,
                    username: username,
                    system: system,
                    auth: auth,
                    hasSecret: true
                )
                try store.updateShutdown(for: device, configuration: configuration, secret: secret)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
