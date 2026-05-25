import Foundation

enum ConversionDirection {
    case enToRu, ruToEn
}

struct Converter {
    private let map: LayoutMap

    init(map: LayoutMap) {
        self.map = map
    }

    /// Returns nil when the text contains no cased letters (nothing to convert).
    func detectDirection(in text: String) -> ConversionDirection? {
        for char in text where char.isLetter {
            // All English letters are ASCII; Cyrillic is non-ASCII.
            return char.isASCII ? .enToRu : .ruToEn
        }
        return nil
    }

    func convert(_ text: String, direction: ConversionDirection) -> String {
        let table = direction == .enToRu ? map.enToRu : map.ruToEn
        return String(text.map { table[$0] ?? $0 })
    }

    /// Detects direction from the text itself and converts. Returns nil if no cased letters found.
    func autoConvert(_ text: String) -> (result: String, direction: ConversionDirection)? {
        guard let dir = detectDirection(in: text) else { return nil }
        return (convert(text, direction: dir), dir)
    }
}
