import SwiftUI

/// Minimal hotkey display — shows the configured key. Full recording is future work.
struct HotkeyRecorderView: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        HStack {
            Text("Trigger key")
            Spacer()
            Text(keyLabel)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 5).stroke(Color.secondary))
                .foregroundColor(.secondary)
        }
    }

    private var keyLabel: String {
        switch store.hotkeyKeyCode {
        case 61: return "Right ⌥"
        default: return "keycode \(store.hotkeyKeyCode)"
        }
    }
}
