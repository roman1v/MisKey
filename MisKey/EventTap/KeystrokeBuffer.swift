import Foundation

/// Accumulates characters produced by key events. Provides last-word extraction.
/// Thread-safety: all public methods must be called from the same serial queue (the tap queue).
final class KeystrokeBuffer {
    private var storage = ""
    private static let capacity = 256
    private var lastActivityDate = Date()
    private let idleInterval: TimeInterval = 5.0

    // MARK: - Append

    func append(_ char: Character) {
        idleCheckAndReset()
        if storage.count >= Self.capacity {
            storage.removeFirst()
        }
        storage.append(char)
        lastActivityDate = Date()
    }

    // MARK: - Reset triggers

    func reset() {
        storage = ""
    }

    /// Call when a key with Cmd or Ctrl held is pressed.
    func resetOnModifiedKey() { reset() }

    /// Called on focus/app change.
    func resetOnFocusChange() { reset() }

    /// Called on Return, Tab, Esc, arrow keys.
    func resetOnNavigationKey() { reset() }

    // MARK: - Query

    /// Returns the last sequence of non-whitespace characters (the "last word").
    func lastWord() -> String? {
        idleCheckAndReset()
        guard !storage.isEmpty else { return nil }
        var word = ""
        for char in storage.reversed() {
            if char.isWhitespace { break }
            word.insert(char, at: word.startIndex)
        }
        return word.isEmpty ? nil : word
    }

    // MARK: - Private

    private func idleCheckAndReset() {
        if Date().timeIntervalSince(lastActivityDate) >= idleInterval {
            reset()
        }
    }
}
