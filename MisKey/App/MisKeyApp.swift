import SwiftUI

@main
struct MisKeyApp: App {
    @StateObject private var coordinator = AppCoordinator()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent()
                .environmentObject(coordinator)
                .environmentObject(coordinator.store)
                .environmentObject(coordinator.permissions)
        } label: {
            Image(systemName: coordinator.store.enabled ? "keyboard" : "keyboard.badge.ellipsis")
        }
        .menuBarExtraStyle(.menu)

        Window("Permissions", id: "permissions") {
            PermissionsView()
                .environmentObject(coordinator.permissions)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Settings {
            SettingsView()
                .environmentObject(coordinator.store)
                .environmentObject(coordinator.permissions)
        }
    }

}
