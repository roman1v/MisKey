import SwiftUI

struct MenuBarContent: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var store: SettingsStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Toggle("Enabled", isOn: $store.enabled)

        Divider()

        Button("Settings…") {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")

        if !coordinator.permissions.allGranted {
            Button("Fix Permissions…") { openWindow(id: "permissions") }
                .foregroundColor(.orange)
        }

        Divider()

        Button("Quit MisKey") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
