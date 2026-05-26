import Carbon.HIToolbox
import Foundation

final class InputSourceWatcher {
    private(set) var currentSourceID: String = ""
    /// True when active input source is an IME (not a plain keylayout).
    private(set) var isIME: Bool = false

    private var observer: UnsafeMutableRawPointer?

    func start() {
        updateCurrentSource()

        let selfPtr = Unmanaged.passRetained(self).toOpaque()
        observer = selfPtr

        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDistributedCenter(),
            selfPtr,
            inputSourceChangedCallback,
            kTISNotifySelectedKeyboardInputSourceChanged,
            nil,
            .deliverImmediately
        )
    }

    func stop() {
        guard let ptr = observer else { return }
        CFNotificationCenterRemoveObserver(
            CFNotificationCenterGetDistributedCenter(),
            ptr,
            nil,  // nil = remove from all; we only registered for one
            nil
        )
        Unmanaged<InputSourceWatcher>.fromOpaque(ptr).release()
        observer = nil
    }

    func updateCurrentSource() {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return }
        currentSourceID = Self.sourceID(of: source)
        isIME = !currentSourceID.hasPrefix("com.apple.keylayout.")
    }

    static func sourceID(of source: TISInputSource) -> String {
        guard let ptr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return "" }
        return Unmanaged<CFString>.fromOpaque(ptr).takeUnretainedValue() as String
    }
}

private func inputSourceChangedCallback(
    center: CFNotificationCenter?,
    observer: UnsafeMutableRawPointer?,
    name: CFNotificationName?,
    object: UnsafeRawPointer?,
    info: CFDictionary?
) {
    guard let observer else { return }
    Unmanaged<InputSourceWatcher>.fromOpaque(observer).takeUnretainedValue().updateCurrentSource()
}
