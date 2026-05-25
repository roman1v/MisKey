import XCTest
import CoreGraphics
@testable import MisKey

final class HotkeyMatcherTests: XCTestCase {

    private var matcher: HotkeyMatcher!

    override func setUp() {
        matcher = HotkeyMatcher()
        matcher.tapThreshold = 0.35
    }

    // Helpers: simulate flagsChanged for right/left Option.
    // NX_DEVICERALTKEYMASK = 0x40, NX_DEVICELALTKEYMASK = 0x20, maskAlternate = 0x00080000

    private func rightOptDown() -> HotkeyMatcher.Action {
        let flags = CGEventFlags(rawValue: 0x00080000 | 0x40) // maskAlternate | right-device-bit
        return matcher.handleFlagsChanged(keyCode: 61, newFlags: flags)
    }

    private func rightOptUp() -> HotkeyMatcher.Action {
        return matcher.handleFlagsChanged(keyCode: 61, newFlags: CGEventFlags(rawValue: 0))
    }

    private func leftOptDown() -> HotkeyMatcher.Action {
        let flags = CGEventFlags(rawValue: 0x00080000 | 0x20) // left-device-bit, no right
        return matcher.handleFlagsChanged(keyCode: 58, newFlags: flags)
    }

    // MARK: - Clean solo tap fires

    func testSoloRightOptionTapFires() {
        XCTAssertEqual(rightOptDown(), .passThrough)
        XCTAssertEqual(rightOptUp(), .fire)
    }

    func testFlagChangedAlwaysPassThrough_down() {
        XCTAssertEqual(rightOptDown(), .passThrough)
    }

    // MARK: - Left Option never fires

    func testLeftOptionDoesNotFire() {
        XCTAssertEqual(leftOptDown(), .passThrough)
        // Release left opt
        let action = matcher.handleFlagsChanged(keyCode: 58, newFlags: CGEventFlags(rawValue: 0))
        XCTAssertEqual(action, .passThrough)
    }

    // MARK: - Other key while held cancels tap

    func testKeyDownWhileHeldCancelsTap() {
        _ = rightOptDown()
        _ = matcher.handleKeyDown()  // another key pressed
        XCTAssertEqual(rightOptUp(), .passThrough)  // should NOT fire
    }

    // MARK: - Mouse down while held cancels tap

    func testMouseDownWhileHeldCancelsTap() {
        _ = rightOptDown()
        _ = matcher.handleMouseDown()
        XCTAssertEqual(rightOptUp(), .passThrough)
    }

    // MARK: - Another modifier while held cancels tap

    func testOtherModifierWhileHeldCancelsTap() {
        _ = rightOptDown()
        // Shift key down (keyCode 56)
        _ = matcher.handleFlagsChanged(keyCode: 56, newFlags: CGEventFlags(rawValue: 0x00080002))
        XCTAssertEqual(rightOptUp(), .passThrough)
    }

    // MARK: - Slow tap does not fire

    func testTapTooSlowDoesNotFire() {
        matcher.tapThreshold = 0.01  // 10 ms threshold
        _ = rightOptDown()
        Thread.sleep(forTimeInterval: 0.05)  // 50 ms — over threshold
        XCTAssertEqual(rightOptUp(), .passThrough)
    }

    // MARK: - Two consecutive taps both fire

    func testTwoConsecutiveTapsBothFire() {
        _ = rightOptDown()
        XCTAssertEqual(rightOptUp(), .fire)
        _ = rightOptDown()
        XCTAssertEqual(rightOptUp(), .fire)
    }

    // MARK: - Reset clears state

    func testResetPreventsFire() {
        _ = rightOptDown()
        matcher.reset()
        XCTAssertEqual(rightOptUp(), .passThrough)
    }
}
