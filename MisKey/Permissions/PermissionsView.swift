import SwiftUI

struct PermissionsView: View {
    @EnvironmentObject var permissions: PermissionsManager

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("MisKey needs two permissions to work.")
                .font(.headline)

            PermissionRow(
                title: "Accessibility",
                description: "Read and replace text in other apps.",
                granted: permissions.hasAccessibility,
                settingsURL: PermissionsManager.accessibilitySettingsURL
            )

            PermissionRow(
                title: "Input Monitoring",
                description: "Track keystrokes to build the last-word buffer.",
                granted: permissions.hasInputMonitoring,
                settingsURL: PermissionsManager.inputMonitoringSettingsURL
            )

            if permissions.allGranted {
                Label("All permissions granted", systemImage: "checkmark.seal.fill")
                    .foregroundColor(.green)
            }

            Divider()

            HStack {
                Button("Quit & Relaunch") { relaunch() }
                    .help("Sometimes required after the first Accessibility grant.")
                Spacer()
                Button("Done") { NSApp.keyWindow?.close() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!permissions.allGranted)
            }
        }
        .padding(24)
        .frame(width: 420)
        .onAppear { permissions.startPolling() }
        .onDisappear { permissions.stopPolling() }
    }

    private func relaunch() {
        let url = Bundle.main.bundleURL
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = [url.path]
        try? task.run()
        NSApp.terminate(nil)
    }
}

private struct PermissionRow: View {
    let title: String
    let description: String
    let granted: Bool
    let settingsURL: URL

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: granted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(granted ? .green : .red)
                .font(.title2)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                Text(description).font(.caption).foregroundColor(.secondary)
            }

            Spacer()

            if !granted {
                Button("Open Settings") { NSWorkspace.shared.open(settingsURL) }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
    }
}
