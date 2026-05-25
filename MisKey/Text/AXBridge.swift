import ApplicationServices

enum AXBridge {
    /// Returns selected text from the focused UI element, or nil if unavailable/empty.
    static func selectedText() -> String? {
        let system = AXUIElementCreateSystemWide()

        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let el = focused
        else { return nil }

        let axEl = unsafeBitCast(el, to: AXUIElement.self)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axEl,
                                            kAXSelectedTextAttribute as CFString,
                                            &value) == .success,
              let text = value as? String,
              !text.isEmpty
        else { return nil }

        return text
    }
}
