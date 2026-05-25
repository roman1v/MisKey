import CoreGraphics
import Foundation

enum Replacer {
    private static let backspaceKeyCode: CGKeyCode = 0x33
    private static let chunkSize = 16
    private static let backspaceDelay: UInt32 = 1_500  // microseconds

    /// Deletes `deleteCount` characters then types `text`.
    /// Call from the main thread only (synthetic events are posted to the session).
    static func replace(deleteCount: Int, with text: String) {
        let src = CGEventSource(stateID: .combinedSessionState)

        for _ in 0..<deleteCount {
            postKey(keyCode: backspaceKeyCode, down: true, source: src)
            postKey(keyCode: backspaceKeyCode, down: false, source: src)
            usleep(backspaceDelay)
        }

        let utf16 = Array(text.utf16)
        stride(from: 0, to: utf16.count, by: chunkSize).forEach { start in
            let end = min(start + chunkSize, utf16.count)
            let chunk = Array(utf16[start..<end])
            postUnicode(chunk, source: src)
        }
    }

    private static func postKey(keyCode: CGKeyCode, down: Bool, source: CGEventSource?) {
        guard let e = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: down) else { return }
        e.post(tap: .cgAnnotatedSessionEventTap)
    }

    private static func postUnicode(_ utf16: [UniChar], source: CGEventSource?) {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
              let up   = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false)
        else { return }

        utf16.withUnsafeBufferPointer { ptr in
            down.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: ptr.baseAddress!)
            up  .keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: ptr.baseAddress!)
        }
        down.post(tap: .cgAnnotatedSessionEventTap)
        up  .post(tap: .cgAnnotatedSessionEventTap)
    }
}
