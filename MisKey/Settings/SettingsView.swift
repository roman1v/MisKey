import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: SettingsStore
    @EnvironmentObject var permissions: PermissionsManager

    var body: some View {
        Form {
            Section("Behaviour") {
                Toggle("Enabled", isOn: $store.enabled)
                Toggle("Launch at login", isOn: $store.launchAtLogin)
                    .onChange(of: store.launchAtLogin) { _, new in
                        LoginItem.setEnabled(new)
                    }
            }

            Section("Hotkey") {
                HotkeyRecorderView(store: store)
            }

            Section("Permissions") {
                HStack {
                    Label("Accessibility",
                          systemImage: permissions.hasAccessibility ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(permissions.hasAccessibility ? .green : .red)
                    Spacer()
                    if !permissions.hasAccessibility {
                        Button("Open Settings") {
                            NSWorkspace.shared.open(PermissionsManager.accessibilitySettingsURL)
                        }.controlSize(.small)
                    }
                }
                HStack {
                    Label("Input Monitoring",
                          systemImage: permissions.hasInputMonitoring ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(permissions.hasInputMonitoring ? .green : .red)
                    Spacer()
                    if !permissions.hasInputMonitoring {
                        Button("Open Settings") {
                            NSWorkspace.shared.open(PermissionsManager.inputMonitoringSettingsURL)
                        }.controlSize(.small)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 360)
        .onAppear { permissions.startPolling() }
        .onDisappear { permissions.stopPolling() }
    }
}
