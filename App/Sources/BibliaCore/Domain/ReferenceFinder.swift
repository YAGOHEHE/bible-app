import Foundation

/// Localiza citas bíblicas dentro de un texto corrido («como dice Romanos 5:8, 10»), para convertirlas en enlaces.
/// (`ReferenceParser` interpreta un texto que es, entero, una referencia.)
public enum ReferenceFinder {
    public struct Match: Equatable {
        public var range: NSRange
        public var ref: BibleRef
    }

    /// Solo cuentan las citas con libro y las que las continúan («Juan 3:16, 18; 4:24»): un «3:16» suelto es ambiguo.
    /// `chapterCounts`: capítulos por libro (índice = libro − 1); se descartan las citas a capítulos que no existen.
    public static func find(in text: String, chapterCounts: [Int]) -> [Match] {
        let ns = text as NSString
        var out: [Match] = []

        func add(_ range: NSRange, book: Int, chapter: Int, _ verse: Int?, _ to: Int?) -> Bool {
            guard let last = chapterCounts[safe: book - 1], chapter >= 1, chapter <= last, verse != 0 else { return false }
            out.append(Match(range: range, ref: BibleRef(book: book, chapter: chapter, verseFrom: verse,
                                                         verseTo: verse.map { max($0, to ?? $0) })))
            return true
        }

        for m in head.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            func number(_ group: String) -> Int? { Self.number(ns, m, group) }
            let short = m.range(withName: "full").location == NSNotFound
            let name = ns.substring(with: m.range(withName: short ? "short" : "full"))
            guard let book = names[key(name)], var chapter = number("c") else { continue }
            var verse = number("v")
            if verse == nil {
                if short { continue }   // «Is 7» o «约3»: demasiado corto para estar seguros
                // Libros de un solo capítulo: «Judas 9» es el versículo 9.
                if chapter > 1, chapterCounts[safe: book - 1] == 1 { verse = chapter; chapter = 1 }
            }
            guard add(m.range, book: book, chapter: chapter, verse, number("to")) else { continue }

            var end = NSMaxRange(m.range)
            while let t = tail.firstMatch(in: text, options: .anchored, range: NSRange(location: end, length: ns.length - end)) {
                let link = t.range(withName: "link")
                if let c = Self.number(ns, t, "c") {
                    chapter = c; verse = Self.number(ns, t, "v")
                    guard add(link, book: book, chapter: c, verse, Self.number(ns, t, "to")) else { break }
                } else {
                    guard verse != nil,
                          add(link, book: book, chapter: chapter, Self.number(ns, t, "w"), Self.number(ns, t, "wto")) else { break }
                }
                end = NSMaxRange(t.range)
            }
        }
        return out
    }

    private static func number(_ s: NSString, _ m: NSTextCheckingResult, _ group: String) -> Int? {
        let r = m.range(withName: group)
        return r.location == NSNotFound ? nil : Int(s.substring(with: r))
    }

    // MARK: nombres

    /// Otros nombres de libro completos que se usan en español y en inglés.
    private static let otherNames: [(Int, String)] = [
        (19, "Salmo"), (19, "Psalm"), (22, "Cantar de los Cantares"), (22, "Cantar"), (22, "Song of Solomon"),
        (62, "约翰壹书"), (63, "约翰贰书"), (64, "约翰叁书"), (62, "約翰壹書"), (63, "約翰貳書"), (64, "約翰叁書"),
    ]
    /// Abreviaturas corrientes. Lista cerrada: aceptar cualquier principio de nombre convertiría «De 3:16» en Deuteronomio.
    private static let abbreviations: [(Int, String)] = [
        (1, "Gn Gen Gén"), (2, "Ex Éx Exo Éxo"), (3, "Lv Lev"), (4, "Nm Nu Num Núm"), (5, "Dt Deut"), (6, "Jos Josh"),
        (7, "Jue Judg"), (8, "Rt"), (15, "Esd"), (16, "Neh"), (17, "Est"), (19, "Sal Ps"), (20, "Pr Prov"),
        (21, "Ec Ecl Eccl"), (22, "Cnt Song"), (23, "Is Isa"), (24, "Jer"), (25, "Lm Lam"), (26, "Ez Ezek"),
        (27, "Dn Dan"), (28, "Os Hos"), (29, "Jl"), (30, "Am"), (31, "Abd"), (32, "Jon"), (33, "Mi Miq Mic"), (34, "Nah"),
        (35, "Hab"), (36, "Sof Zeph"), (37, "Hag"), (38, "Zac Zech"), (39, "Mal"), (40, "Mt Mat Matt"), (41, "Mr Mc Mk"),
        (42, "Lc Lk"), (43, "Jn"), (44, "Hch"), (45, "Ro Rom Rm"), (48, "Ga Gá Gal Gál"), (49, "Ef Eph"),
        (50, "Fil Flp Phil"), (51, "Col"), (56, "Tit"), (57, "Flm Phlm"), (58, "He Heb"), (59, "Stg Sant Jas"), (66, "Ap Apoc Rev"),
    ]
    /// Las de los libros numerados, sin el número (que se suma al primero de la serie).
    private static let numbered: [(Int, String)] = [
        (9, "S Sam"), (11, "R Re Kgs"), (13, "Cr Cro Chr"), (46, "Co Cor"), (52, "Ts Tes Thess"), (54, "Ti Tim"),
        (60, "P Pe Pet"), (62, "Jn"),
    ]

    private typealias Names = [(Int, String)]
    private static let traditional: [(full: String, short: String)] = ReferenceParser.traditional.map { ($0.0, $0.1) }

    private static let fullLatin: Names = {
        var out: Names = otherNames.filter { $0.1.first!.isASCII }
        for b in ReferenceParser.books { out += [(b.0, b.1), (b.0, b.2)] }
        return out
    }()
    private static let fullHan: Names = {
        var out: Names = otherNames.filter { !$0.1.first!.isASCII }
        for (i, b) in ReferenceParser.books.enumerated() { out += [(b.0, b.3), (b.0, traditional[i].full)] }
        return out
    }()
    private static let short: Names = {
        var out: Names = []
        for (book, list) in abbreviations { for a in list.split(separator: " ") { out.append((book, String(a))) } }
        for (first, list) in numbered {
            for n in 1...(first == 62 ? 3 : 2) { for a in list.split(separator: " ") { out.append((first + n - 1, "\(n) \(a)")) } }
        }
        for (i, b) in ReferenceParser.books.enumerated() { out += [(b.0, b.4), (b.0, traditional[i].short)] }
        return out
    }()

    private static let names: [String: Int] =
        Dictionary((fullLatin + fullHan + short).map { (key($0.1), $0.0) }, uniquingKeysWith: { a, _ in a })

    private static func key(_ name: String) -> String { ReferenceParser.norm(name.replacingOccurrences(of: "ª", with: "")) }

    // MARK: patrones

    /// Nombres como alternativas, los largos primero; «1 Juan» admite también «1Juan» y «1.ª Juan».
    private static func any(_ list: Names) -> String {
        Set(list.map(\.1)).sorted { ($0.count, $0) > ($1.count, $1) }.map { name in
            let words = name.split(separator: " ").map { NSRegularExpression.escapedPattern(for: String($0)) }
            guard words.count > 1, Int(words[0]) != nil else { return words.joined(separator: #"\h"#) }
            return words[0] + #"(?:\.?ª)?\h?"# + words.dropFirst().joined(separator: #"\h"#)
        }.joined(separator: "|")
    }

    /// Versículo con rango opcional: en el capítulo («16-18») o hasta otro («16–4:2», del que solo cuenta el principio).
    private static func verses(_ from: String, _ to: String) -> String {
        #"(?<\#(from)>\d{1,3})[a-d]?(?:\h?[-–—]\h?(?:\d{1,3}[:：]\d{1,3}|(?<\#(to)>\d{1,3})[a-d]?))?"#
    }
    private static let stop = #"(?![\p{Latin}\p{N}]|[:：.]\d)"#

    private static let head = try! NSRegularExpression(pattern:
        #"(?=[\p{Lu}\p{Han}1-3])(?:(?<full>(?<![\p{Latin}\p{N}])(?:\#(any(fullLatin)))|\#(any(fullHan)))"#
        + #"|(?<short>(?<![\p{L}\p{N}])(?:\#(any(short))))\.?)"#
        + #"\h*第?\h*(?<c>\d{1,3})(?:\h?[:：]\h?\#(verses("v", "to"))|\h?[-–—]\h?\d{1,3})?"# + stop)

    /// «; 4:24-26» o, sin capítulo, «, 18-20», que solo vale si no sigue una palabra («Juan 3:16, 2 personas»).
    private static let tail = try! NSRegularExpression(pattern:
        #"(?:\h?[,;，；、]\h?(?:(?:y|and)\h)?|\h(?:y|e|and)\h)(?<link>(?<c>\d{1,3})[:：]\#(verses("v", "to"))\#(stop)"#
        + #"|\#(verses("w", "wto"))(?=\h*(?:$|[^\h\p{L}\p{N}]|\p{Han}|(?:y|e|and)\h)))"#)
}

/// Enlace a un pasaje dentro de la app: `passage://43/3/16/18` (libro, capítulo y, si los hay, versículos).
public enum PassageLink {
    public static let scheme = "passage"

    public static func url(_ ref: BibleRef) -> URL {
        let parts = [ref.chapter, ref.verseFrom, ref.verseTo].compactMap { $0 }.map(String.init)
        return URL(string: "\(scheme)://\(ref.book)/" + parts.joined(separator: "/"))!
    }

    public static func parse(_ url: URL) -> BibleRef? {
        let n = url.pathComponents.dropFirst().compactMap { Int($0) }
        guard url.scheme == scheme, let book = Int(url.host ?? ""), let chapter = n.first else { return nil }
        return BibleRef(book: book, chapter: chapter, verseFrom: n[safe: 1], verseTo: n[safe: 2] ?? n[safe: 1])
    }
}
