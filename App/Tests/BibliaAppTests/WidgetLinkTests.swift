import Testing
import Foundation
@testable import BibliaApp
@testable import BibliaCore

private let hasDB = BibleDatabase.bundledPath() != nil

/// Los widgets abren pasajes con `biblia://goto?ref=…`: toda referencia que puedan mostrar debe llevar a su sitio.
@Suite(.enabled(if: hasDB)) @MainActor struct WidgetLinkTests {
    private func makeState(ready: Bool = true) throws -> (AppState, BibleDatabase) {
        let d = try #require(UserDefaults(suiteName: "wl-\(UUID().uuidString)"))
        let st = AppState(settings: AppSettings(defaults: d), defaults: d)
        st.user = try UserStore(path: NSTemporaryDirectory() + "wl-\(UUID().uuidString).sqlite")
        let db = try BibleDatabase(path: try #require(BibleDatabase.bundledPath()))
        if ready { try st.bootstrap(db: db) }
        return (st, db)
    }

    @Test func everyBookLabelResumesItsChapter() throws {
        let (st, db) = try makeState()
        for id in ["RV1909", "CUV", "KJV"] {
            st.setTranslation(id)
            for (book, name) in try TranslationRepository(db: db).bookNames(language: "es").map({ ($0.book, $0.name) }) {
                #expect(st.goTo("\(name) 1") == .went(BibleRef(book: book, chapter: 1, verseFrom: nil, verseTo: nil)), "\(id) \(name)")
            }
        }
    }

    @Test func everyVerseOfTheDayOpens() throws {
        struct V: Decodable { let ref: String; let book, chapter, verse: Int }
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../Sources/BibliaWidgets/Resources/verses-of-day.json").standardizedFileURL
        let list = try JSONDecoder().decode([V].self, from: Data(contentsOf: url))
        #expect(list.count > 90)
        let (st, _) = try makeState()
        for v in list {
            #expect(st.goTo(v.ref) == .went(BibleRef(book: v.book, chapter: v.chapter, verseFrom: v.verse, verseTo: v.verse)), "\(v.ref)")
        }
    }

    /// Con la app cerrada, el pasaje del widget se abre al terminar de arrancar, y solo esa vez.
    @Test func aLinkReceivedWhileLaunchingOpensOnce() throws {
        let (st, db) = try makeState(ready: false)
        st.goToWhenReady("Salmos 23:1")
        #expect(st.position != ChapterPosition(book: 19, chapter: 23))
        try st.bootstrap(db: db)
        #expect(st.position == ChapterPosition(book: 19, chapter: 23) && st.anchorVerse == 1)
        st.jump(book: 1, chapter: 2)
        try st.bootstrap(db: db)
        #expect(st.position == ChapterPosition(book: 1, chapter: 2))
    }
}
