import XCTest
@testable import MisKey

final class KeystrokeBufferTests: XCTestCase {

    private var buf: KeystrokeBuffer!

    override func setUp() {
        buf = KeystrokeBuffer()
    }

    // MARK: - lastWord basic extraction

    func testEmptyBufferReturnsNil() {
        XCTAssertNil(buf.lastWord())
    }

    func testSingleWordNoSpaces() {
        "ghbdtn".forEach { buf.append($0) }
        XCTAssertEqual(buf.lastWord(), "ghbdtn")
    }

    func testLastWordAfterSpace() {
        "hello world".forEach { buf.append($0) }
        XCTAssertEqual(buf.lastWord(), "world")
    }

    func testLastWordAfterMultipleSpaces() {
        "foo  bar baz".forEach { buf.append($0) }
        XCTAssertEqual(buf.lastWord(), "baz")
    }

    func testOnlySpaceReturnsNil() {
        buf.append(" ")
        XCTAssertNil(buf.lastWord())
    }

    func testWordWithDigitsAndPunctuation() {
        "test.123".forEach { buf.append($0) }
        XCTAssertEqual(buf.lastWord(), "test.123")
    }

    // MARK: - Reset triggers

    func testResetClearsBuffer() {
        "hello".forEach { buf.append($0) }
        buf.reset()
        XCTAssertNil(buf.lastWord())
    }

    func testResetOnModifiedKeyClearsBuffer() {
        "hello".forEach { buf.append($0) }
        buf.resetOnModifiedKey()
        XCTAssertNil(buf.lastWord())
    }

    func testResetOnFocusChangeClearsBuffer() {
        "hello".forEach { buf.append($0) }
        buf.resetOnFocusChange()
        XCTAssertNil(buf.lastWord())
    }

    func testResetOnNavigationKeyClearsBuffer() {
        "hello".forEach { buf.append($0) }
        buf.resetOnNavigationKey()
        XCTAssertNil(buf.lastWord())
    }

    // MARK: - Capacity

    func testCapacityDoesNotCrash() {
        // Fill well past the 256-char capacity.
        for _ in 0..<300 {
            buf.append("a")
        }
        let word = buf.lastWord()
        XCTAssertNotNil(word)
        // The last word is all "a"s — length capped at 256.
        XCTAssertLessThanOrEqual(word!.count, 256)
    }

    // MARK: - Append after reset

    func testAppendAfterReset() {
        "hello".forEach { buf.append($0) }
        buf.reset()
        "world".forEach { buf.append($0) }
        XCTAssertEqual(buf.lastWord(), "world")
    }
}
