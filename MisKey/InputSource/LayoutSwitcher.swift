import Carbon.HIToolbox
import Foundation

final class LayoutSwitcher {

    // Ordered preference lists — first match wins.
    private static let englishIDs = [
        "com.apple.keylayout.US",
        "com.apple.keylayout.ABC",
        "com.apple.keylayout.USInternational-PC",
        "com.apple.keylayout.British",
    ]
    private static let russianIDs = [
        "com.apple.keylayout.Russian",
        "com.apple.keylayout.RussianWin",
        "com.apple.keylayout.Russian-Phonetic",
    ]

    func switchToEnglish() { selectFirstAvailable(from: Self.englishIDs) }
    func switchToRussian() { selectFirstAvailable(from: Self.russianIDs) }

    private func selectFirstAvailable(from candidates: [String]) {
        guard let cfList = TISCreateInputSourceList(nil, false)?.takeRetainedValue() else { return }
        let count = CFArrayGetCount(cfList)

        for candidate in candidates {
            for i in 0..<count {
                guard let ptr = CFArrayGetValueAtIndex(cfList, i) else { continue }
                let source = Unmanaged<TISInputSource>.fromOpaque(ptr).takeUnretainedValue()
                let id = InputSourceWatcher.sourceID(of: source)
                if id == candidate {
                    TISSelectInputSource(source)
                    return
                }
            }
        }
    }
}
