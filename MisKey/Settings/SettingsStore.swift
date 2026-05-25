import Foundation
import SwiftUI

final class SettingsStore: ObservableObject {
    @AppStorage("enabled") var enabled: Bool = true
    @AppStorage("launchAtLogin") var launchAtLogin: Bool = false
    // Hotkey stored as virtual key code. 61 = right Option.
    @AppStorage("hotkeyKeyCode") var hotkeyKeyCode: Int = 61
}
