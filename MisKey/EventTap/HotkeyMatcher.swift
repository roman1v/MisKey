import CoreGraphics
import Foundation

/// Detects a clean solo tap of the configured trigger modifier key.
///
/// A tap fires when the trigger key is pressed and released within `tapThreshold`
/// with no other key, modifier, or mouse event in between.
/// flagsChanged events are never consumed (we return passThrough always);
/// the conversion is triggered as a side effect.
final class HotkeyMatcher {

    enum Action {
        case fire       // hotkey matched — trigger conversion
        case passThrough
    }

    var tapThreshold: TimeInterval = 0.35
    /// Virtual keycode of the modifier used as the trigger. Defaults to Right Option (61).
    var triggerKeyCode: Int = 61

    private var candidateDown = false
    private var candidateTime: Date?
    private var invalidated = false  // other event happened while trigger held

    // MARK: - Event handlers (called from EventTapController)

    /// keyCode: CGEvent's kCGKeyboardEventKeycode field.
    /// newFlags: the modifier flags as reported by the flagsChanged event.
    func handleFlagsChanged(keyCode: Int64, newFlags: CGEventFlags) -> Action {
        if Int(keyCode) == triggerKeyCode {
            let mask = TriggerKey.flagMask(for: triggerKeyCode)
            let isDown = (newFlags.rawValue & mask) != 0
            if isDown {
                candidateDown = true
                candidateTime = Date()
                invalidated = false
            } else {
                defer { candidateDown = false; candidateTime = nil; invalidated = false }
                if candidateDown,
                   !invalidated,
                   let t = candidateTime,
                   Date().timeIntervalSince(t) < tapThreshold {
                    return .fire
                }
            }
        } else if candidateDown {
            // Another modifier changed while the trigger was held.
            invalidated = true
        }
        return .passThrough
    }

    /// Any key press while right-Option is held cancels the tap.
    func handleKeyDown() -> Action {
        if candidateDown { invalidated = true }
        return .passThrough
    }

    /// Any mouse press while right-Option is held cancels the tap.
    func handleMouseDown() -> Action {
        if candidateDown { invalidated = true }
        return .passThrough
    }

    func reset() {
        candidateDown = false
        candidateTime = nil
        invalidated = false
    }
}
