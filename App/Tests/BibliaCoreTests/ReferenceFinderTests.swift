import Foundation
import Testing
@testable import BibliaCore

/// Capítulos de los 66 libros.
private let counts = [50, 40, 27, 36, 34, 24, 21, 4, 31, 24, 22, 25, 29, 36, 10, 13, 10, 42, 150, 31, 12, 8, 66, 52, 5, 48, 12, 14, 3,
                      9, 1, 4, 7, 3, 3, 3, 2, 14, 4, 28, 16, 24, 21, 28, 16, 16, 13, 6, 6, 4, 4, 5, 3, 6, 4, 3, 1, 13, 5, 5, 3, 5, 1, 1, 1, 22]

/// «texto→libro.capítulo.desde-hasta» de cada cita encontrada.
private func found(_ s: String) -> [String] {
    ReferenceFinder.find(in: s, chapterCounts: counts).map { m in
        let r = m.ref
        let v = r.verseFrom.map { ".\($0)" + (r.verseTo == $0 ? "" : "-\(r.verseTo!)") } ?? ""
        return (s as NSString).substring(with: m.range) + "→\(r.book).\(r.chapter)\(v)"
    }
}

@Suite struct ReferenceFinderTests {
    @Test(arguments: [
        ("Lo dice Juan 3:16.", ["Juan 3:16→43.3.16"]),
        ("(Romanos 8:38-39)", ["Romanos 8:38-39→45.8.38-39"]),
        ("ver 1 Juan 4:9–10 y 1Corintios 13:4", ["1 Juan 4:9–10→62.4.9-10", "1Corintios 13:4→46.13.4"]),
        ("1.ª Pedro 2:9 y 1ª Juan 1:9", ["1.ª Pedro 2:9→60.2.9", "1ª Juan 1:9→62.1.9"]),
        ("Salmo 91:3 y el Cantar de los Cantares 2:4", ["Salmo 91:3→19.91.3", "Cantar de los Cantares 2:4→22.2.4"]),
        ("Hechos 2 cuenta Pentecostés; Isaías 36–39", ["Hechos 2→44.2", "Isaías 36–39→23.36"]),
        ("Judas 9 y Filemón 6, pero Judas 1", ["Judas 9→65.1.9", "Filemón 6→57.1.6", "Judas 1→65.1"]),
        ("Génesis 1:1–2:3", ["Génesis 1:1–2:3→1.1.1"]),
        ("Mateo 27:5a", ["Mateo 27:5a→40.27.5"]),
        ("**Juan 3:16**, «Lucas 15:20»", ["Juan 3:16→43.3.16", "Lucas 15:20→42.15.20"]),
        ("Psalm 23:1; Revelation 20:2-7; Song of Songs 1:2",
         ["Psalm 23:1→19.23.1", "Revelation 20:2-7→66.20.2-7", "Song of Songs 1:2→22.1.2"]),
        ("神爱世人（约翰福音3:16），参罗马书5：8；約翰福音3:17中", ["约翰福音3:16→43.3.16", "罗马书5：8→45.5.8", "約翰福音3:17→43.3.17"]),
    ])
    func citasConLibro(_ text: String, _ expected: [String]) { #expect(found(text) == expected) }

    @Test(arguments: [
        ("Génesis 1:5, 8, 13.", ["Génesis 1:5→1.1.5", "8→1.1.8", "13→1.1.13"]),
        ("(1 Corintios 14:26-33, 40)", ["1 Corintios 14:26-33→46.14.26-33", "40→46.14.40"]),
        ("(Hechos 2:38, 41; 8:12; 10:44-48)", ["Hechos 2:38→44.2.38", "41→44.2.41", "8:12→44.8.12", "10:44-48→44.10.44-48"]),
        ("Romanos 5:8, 10 y lo repite", ["Romanos 5:8→45.5.8", "10→45.5.10"]),
        ("Hechos 4:31 y 33.", ["Hechos 4:31→44.4.31", "33→44.4.33"]),
        ("Jeremías 28:2-4; 29:8-9 lo cuentan", ["Jeremías 28:2-4→24.28.2-4", "29:8-9→24.29.8-9"]),
        ("Juan 3:16; 1 Juan 4:9 y 2 Pedro 3:8", ["Juan 3:16→43.3.16", "1 Juan 4:9→62.4.9", "2 Pedro 3:8→61.3.8"]),
        ("Juan 3:16, 2 personas y 3 días", ["Juan 3:16→43.3.16"]),
        ("Hechos 2, 3 veces", ["Hechos 2→44.2"]),
        ("1. Juan 3:16\n2. Lucas 1:1", ["Juan 3:16→43.3.16", "Lucas 1:1→42.1.1"]),
    ])
    func continuaciones(_ text: String, _ expected: [String]) { #expect(found(text) == expected) }

    @Test func abreviaturasSoloConVersiculo() {
        #expect(found("Jn 3:16; Sal. 91:3; 1 Co 13:4; Flp 4:13; Éx 20:3; 1 P 2:9")
                == ["Jn 3:16→43.3.16", "Sal. 91:3→19.91.3", "1 Co 13:4→46.13.4", "Flp 4:13→50.4.13", "Éx 20:3→2.20.3", "1 P 2:9→60.2.9"])
        #expect(found("参约3:16") == [])        // pegada a otra palabra no se puede saber
        #expect(found("（约3:16）") == ["约3:16→43.3.16"])
        #expect(found("Is 7 y Jn 3 y 约3") == [])
    }

    @Test(arguments: ["a las 3:16", "(4:11)", "v. 15", "De 3:16 en adelante", "La 3:16", "Juan 40:3", "Juan 0:1", "Juan 3:0",
                      "Juan tiene 3 hijos", "según Juan\n3 razones", "SanJuan 3:16", "Juan 3.16", "Mateo 2026"])
    func noSonCitas(_ text: String) { #expect(found(text) == []) }

    @Test func enlaceDeIdaYVuelta() {
        for ref in [BibleRef(book: 43, chapter: 3), BibleRef(book: 43, chapter: 3, verseFrom: 16, verseTo: 16),
                    BibleRef(book: 19, chapter: 119, verseFrom: 1, verseTo: 8)] {
            #expect(PassageLink.parse(PassageLink.url(ref)) == ref)
        }
        #expect(PassageLink.parse(URL(string: "https://43/3/16")!) == nil)
    }
}
