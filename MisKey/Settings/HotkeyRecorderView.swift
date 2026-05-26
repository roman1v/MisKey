import SwiftUI

/// Lets the user choose which modifier key triggers a conversion.
///
/// Only modifier keys are offered because the trigger is detected as a clean
/// solo tap — see `TriggerKey`.
struct HotkeyRecorderView: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        Picker("Trigger key", selection: $store.hotkeyKeyCode) {
            ForEach(TriggerKey.all) { key in
                Text(key.label).tag(key.keyCode)
            }
        }
    }
}
