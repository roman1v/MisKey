import Foundation

struct TextSource {
    let text: String
    let deleteCount: Int   // backspaces needed to remove it before retyping
}

enum TextSourceResolver {
    static func resolve(buffer: KeystrokeBuffer) -> TextSource? {
        // AX selection takes priority.
        if let selected = AXBridge.selectedText() {
            // One backspace deletes the whole selection.
            return TextSource(text: selected, deleteCount: 1)
        }
        // Fall back to last word from the keystroke buffer.
        if let word = buffer.lastWord() {
            return TextSource(text: word, deleteCount: word.count)
        }
        return nil
    }
}
