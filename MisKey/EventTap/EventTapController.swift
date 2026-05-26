import CoreGraphics
import Foundation

protocol EventTapDelegate: AnyObject {
    func hotkeyFired()
    /// Called on every keyDown that is not the hotkey trigger.
    func nonHotkeyKeyDown()
}

final class EventTapController {
    weak var delegate: EventTapDelegate?
    let buffer: KeystrokeBuffer
    let hotkey: HotkeyMatcher

    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var tapThread: Thread?
    private var tapRunLoop: CFRunLoop?

    init(buffer: KeystrokeBuffer, hotkey: HotkeyMatcher) {
        self.buffer = buffer
        self.hotkey = hotkey
    }

    func start() {
        let mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: eventTapCallback,
            userInfo: Unmanaged.passRetained(self).toOpaque()
        ) else {
            log.error("CGEvent.tapCreate failed — Accessibility permission not granted?")
            return
        }

        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.runLoopSource = source

        let thread = Thread { [weak self] in
            guard let self else { return }
            self.tapRunLoop = CFRunLoopGetCurrent()
            CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
            CFRunLoopRun()
        }
        thread.name = "com.miskey.eventtap"
        thread.qualityOfService = QualityOfService.userInteractive
        tapThread = thread
        thread.start()
    }

    func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let src = runLoopSource, let rl = tapRunLoop {
            CFRunLoopRemoveSource(rl, src, .commonModes)
            CFRunLoopStop(rl)
        }
        tap = nil
        runLoopSource = nil
        tapRunLoop = nil
    }

    // Re-enable the tap if it times out (macOS disables slow taps automatically).
    func reenable() {
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    // MARK: - Callback dispatch

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            reenable()
            return Unmanaged.passRetained(event)

        case .flagsChanged:
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let action = hotkey.handleFlagsChanged(keyCode: keyCode, newFlags: event.flags)
            if action == .fire {
                DispatchQueue.main.async { [weak self] in self?.delegate?.hotkeyFired() }
            }
            return Unmanaged.passRetained(event)

        case .keyDown:
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let flags = event.flags
            let hasCmd  = flags.contains(.maskCommand)
            let hasCtrl = flags.contains(.maskControl)

            _ = hotkey.handleKeyDown()
            DispatchQueue.main.async { [weak self] in self?.delegate?.nonHotkeyKeyDown() }

            if hasCmd || hasCtrl {
                buffer.resetOnModifiedKey()
            } else if [36, 48, 53, 123, 124, 125, 126].contains(Int(keyCode)) {
                // Return, Tab, Esc, Left/Right/Down/Up arrows
                buffer.resetOnNavigationKey()
            } else if let chars = unicodeString(from: event) {
                for ch in chars { buffer.append(ch) }
            }
            return Unmanaged.passRetained(event)

        case .leftMouseDown, .rightMouseDown:
            _ = hotkey.handleMouseDown()
            buffer.resetOnFocusChange()
            return Unmanaged.passRetained(event)

        default:
            return Unmanaged.passRetained(event)
        }
    }

    private func unicodeString(from event: CGEvent) -> String? {
        // Use a fixed buffer of 8 UniChars — sufficient for any single keypress.
        var buf = [UniChar](repeating: 0, count: 8)
        var actualLength: Int = 0
        event.keyboardGetUnicodeString(maxStringLength: 8,
                                       actualStringLength: &actualLength,
                                       unicodeString: &buf)
        guard actualLength > 0 else { return nil }
        return String(utf16CodeUnits: Array(buf.prefix(actualLength)), count: actualLength)
    }
}

// C-compatible tap callback — must be a global function.
private func eventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    refcon: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let refcon else { return Unmanaged.passRetained(event) }
    let controller = Unmanaged<EventTapController>.fromOpaque(refcon).takeUnretainedValue()
    return controller.handle(type: type, event: event)
}
