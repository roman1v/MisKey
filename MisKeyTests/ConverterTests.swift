import XCTest
@testable import MisKey

final class ConverterTests: XCTestCase {

    private var converter: Converter!

    override func setUpWithError() throws {
        let raw: [String: String] = [
            "`": "ё", "q": "й", "w": "ц", "e": "у", "r": "к", "t": "е", "y": "н",
            "u": "г", "i": "ш", "o": "щ", "p": "з", "[": "х", "]": "ъ",
            "a": "ф", "s": "ы", "d": "в", "f": "а", "g": "п", "h": "р",
            "j": "о", "k": "л", "l": "д", ";": "ж", "'": "э",
            "z": "я", "x": "ч", "c": "с", "v": "м", "b": "и", "n": "т", "m": "ь",
            ",": "б", ".": "ю", "/": ".",
            "~": "Ё", "@": "\"", "#": "№", "$": ";", "^": ":", "&": "?",
            "{": "Х", "}": "Ъ", ":": "Ж", "\"": "Э", "<": "Б", ">": "Ю", "?": ","
        ]
        let map = try LayoutMap(from: raw)
        converter = Converter(map: map)
    }

    // MARK: - Direction detection

    func testDetectsLatinAsEnToRu() {
        XCTAssertEqual(converter.detectDirection(in: "hello"), .enToRu)
    }

    func testDetectsCyrillicAsRuToEn() {
        XCTAssertEqual(converter.detectDirection(in: "привет"), .ruToEn)
    }

    func testNoLettersReturnsNil() {
        XCTAssertNil(converter.detectDirection(in: "123!@#"))
        XCTAssertNil(converter.detectDirection(in: ""))
    }

    func testMixedFirstLetterWins() {
        // First cased letter is Latin → enToRu
        XCTAssertEqual(converter.detectDirection(in: "1a"), .enToRu)
        // First cased letter is Cyrillic → ruToEn
        XCTAssertEqual(converter.detectDirection(in: "1п"), .ruToEn)
    }

    // MARK: - Round-trip: every mapped letter

    func testEnToRuRoundTrip() throws {
        let latinAlpha = "qwertyuiopasdfghjklzxcvbnm"
        for ch in latinAlpha {
            let s = String(ch)
            let toRu = converter.convert(s, direction: .enToRu)
            let back = converter.convert(toRu, direction: .ruToEn)
            XCTAssertEqual(back, s, "Round-trip failed for '\(ch)'")
        }
    }

    func testUppercaseRoundTrip() {
        let upper = "QWERTY"
        let toRu = converter.convert(upper, direction: .enToRu)
        let back = converter.convert(toRu, direction: .ruToEn)
        XCTAssertEqual(back, upper)
    }

    // MARK: - Known word conversions

    func testGhbdtnToPrivet() {
        XCTAssertEqual(converter.convert("ghbdtn", direction: .enToRu), "привет")
    }

    func testPrivetToGhbdtn() {
        XCTAssertEqual(converter.convert("привет", direction: .ruToEn), "ghbdtn")
    }

    func testFacebookCyrillic() {
        // "афсуищщл" typed in Russian layout while English was intended
        XCTAssertEqual(converter.convert("афсуищщл", direction: .ruToEn), "facebook")
    }

    // MARK: - Unmapped characters pass through

    func testDigitsPassThrough() {
        XCTAssertEqual(converter.convert("abc123", direction: .enToRu), "фис123")
    }

    func testSpacePassesThrough() {
        XCTAssertEqual(converter.convert("hi world", direction: .enToRu),
                       converter.convert("hi", direction: .enToRu) + " " +
                       converter.convert("world", direction: .enToRu))
    }

    // MARK: - Auto-convert

    func testAutoConvertLatin() {
        let result = converter.autoConvert("ghbdtn")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.result, "привет")
        XCTAssertEqual(result?.direction, .enToRu)
    }

    func testAutoConvertCyrillic() {
        let result = converter.autoConvert("привет")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.result, "ghbdtn")
        XCTAssertEqual(result?.direction, .ruToEn)
    }

    func testAutoConvertNoLettersReturnsNil() {
        XCTAssertNil(converter.autoConvert("123"))
    }
}
