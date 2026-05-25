import Foundation

struct LayoutMap {
    let enToRu: [Character: Character]
    let ruToEn: [Character: Character]

    static func load() throws -> LayoutMap {
        guard let url = Bundle.main.url(forResource: "en_ru", withExtension: "json",
                                        subdirectory: "layouts")
        else { throw Error.resourceNotFound }

        let raw = try JSONDecoder().decode(
            [String: String].self,
            from: Data(contentsOf: url)
        )
        return try LayoutMap(from: raw)
    }

    init(from raw: [String: String]) throws {
        var en2ru: [Character: Character] = [:]
        var ru2en: [Character: Character] = [:]

        for (enStr, ruStr) in raw {
            guard enStr.count == 1, ruStr.count == 1 else {
                throw Error.invalidEntry(enStr, ruStr)
            }
            let en = enStr.first!, ru = ruStr.first!
            en2ru[en] = ru
            ru2en[ru] = en
        }

        // Derive uppercase letter pairs automatically
        for (en, ru) in en2ru where en.isLetter && ru.isLetter {
            let enUp = Character(en.uppercased())
            let ruUp = Character(ru.uppercased())
            if en2ru[enUp] == nil { en2ru[enUp] = ruUp }
            if ru2en[ruUp] == nil { ru2en[ruUp] = enUp }
        }

        enToRu = en2ru
        ruToEn = ru2en
    }

    enum Error: Swift.Error {
        case resourceNotFound
        case invalidEntry(String, String)
    }
}
