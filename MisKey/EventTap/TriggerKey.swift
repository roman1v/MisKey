import Foundation

/// A modifier key that can be used as the conversion trigger.
///
/// Only modifier keys are supported because the trigger is detected as a clean
/// "solo tap" via flagsChanged events — a regular key would also type a
/// character. Each key carries its CGEvent virtual keycode and the
/// device-specific modifier bit (NX_DEVICE*KEYMASK) that flagsChanged reports.
struct TriggerKey: Identifiable, Hashable {
    let keyCode: Int
    let flagMask: UInt64
    let label: String

    var id: Int { keyCode }

    static let all: [TriggerKey] = [
        TriggerKey(keyCode: 61, flagMask: 0x40,   label: "Right \u{2325}"),   // ⌥
        TriggerKey(keyCode: 58, flagMask: 0x20,   label: "Left \u{2325}"),
        TriggerKey(keyCode: 54, flagMask: 0x10,   label: "Right \u{2318}"),   // ⌘
        TriggerKey(keyCode: 55, flagMask: 0x08,   label: "Left \u{2318}"),
        TriggerKey(keyCode: 60, flagMask: 0x04,   label: "Right \u{21E7}"),   // ⇧
        TriggerKey(keyCode: 56, flagMask: 0x02,   label: "Left \u{21E7}"),
        TriggerKey(keyCode: 62, flagMask: 0x2000, label: "Right \u{2303}"),   // ⌃
        TriggerKey(keyCode: 59, flagMask: 0x01,   label: "Left \u{2303}"),
    ]

    static func flagMask(for keyCode: Int) -> UInt64 {
        all.first { $0.keyCode == keyCode }?.flagMask ?? 0
    }
}
