import Foundation

/// Un versículo del listado curado (`verses-of-day.json`, incrustado en la extensión).
struct DailyVerse: Codable, Hashable {
    let ref: String        // «Juan 3:16»
    let book: Int
    let chapter: Int
    let verse: Int
    let text: String

    static let fallback = DailyVerse(
        ref: "Juan 3:16", book: 43, chapter: 3, verse: 16,
        text: "Porque tanto amó Dios al mundo, que dio a su Hijo unigénito, para que todo el que crea en él no perezca, sino que tenga vida eterna.")

    /// URL de enlace profundo para abrir este pasaje en la app.
    var url: URL {
        var c = URLComponents()
        c.scheme = "biblia"
        c.host = "goto"
        c.queryItems = [URLQueryItem(name: "ref", value: ref)]
        return c.url ?? URL(string: "biblia://goto")!
    }
}

enum VerseOfDayStore {
    static let all: [DailyVerse] = {
        guard let url = Bundle.main.url(forResource: "verses-of-day", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([DailyVerse].self, from: data),
              !list.isEmpty else {
            return [DailyVerse.fallback]
        }
        return list
    }()

    /// Versículo determinista para una fecha (mismo versículo todo el día; rota cada día).
    static func verse(for date: Date, calendar: Calendar = .current) -> DailyVerse {
        let list = all
        guard !list.isEmpty else { return .fallback }
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return list[((day % list.count) + list.count) % list.count]
    }
}
