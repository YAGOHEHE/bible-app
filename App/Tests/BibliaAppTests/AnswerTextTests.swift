import AppKit
import BibliaCore
import SwiftUI
import Testing
@testable import BibliaApp

@Suite @MainActor struct AnswerTextTests {
    static let counts = ReferenceParser.books.map { _ in 150 }
    static let sample = """
    **Sí, lo más natural es entenderlos como un período real de mil años.** Los creyentes lo entienden de tres formas:

    - **Premilenialismo:** Cristo vuelve *antes* de los mil años (Apocalipsis 19:11-21; 20:1-6).
    - **Amilenialismo:** son una figura del tiempo actual (Mateo 12:29).

    El texto no dice cuándo comenzará (Hechos 1:7).
    """

    /// La respuesta en una ventana sin mostrar, con el ancho indicado.
    static func host(width: CGFloat, palette: ThemePalette = .light, streaming: Bool = false,
                     open: @escaping (BibleRef) -> Void = { _ in }) -> (NSWindow, NSTextView) {
        let view = AnswerText(text: ChatLogic.markdown(sample, chapterCounts: counts), color: palette.textPrimary,
                              linkColor: palette.accent, cursorColor: palette.brassFill, isStreaming: streaming, open: open)
            .frame(width: width).fixedSize(horizontal: false, vertical: true)
            .frame(maxHeight: .infinity, alignment: .top).padding(12).background(palette.surface)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width + 24, height: 600), styleMask: [.titled],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.contentView!.layoutSubtreeIfNeeded()
        func find(_ v: NSView) -> NSTextView? { v as? NSTextView ?? v.subviews.lazy.compactMap(find).first }
        return (window, find(window.contentView!)!)
    }

    @Test(arguments: [CGFloat(240), 300, 680], [false, true])
    func cabeEnteraSinHueco(width: CGFloat, streaming: Bool) throws {
        let (_, text) = Self.host(width: width, streaming: streaming)
        let layout = try #require(text.layoutManager), container = try #require(text.textContainer)
        layout.ensureLayout(for: container)
        let used = layout.usedRect(for: container).height
        #expect(text.frame.width == width)
        #expect(text.frame.height >= used.rounded(.down) && text.frame.height <= used + 6, "\(text.frame.height) \(used)")
    }

    @Test func pulsarUnaCitaAbreElPasajeYSePuedeSeleccionar() throws {
        var opened: [BibleRef] = []
        let (_, text) = Self.host(width: 300) { opened.append($0) }
        #expect(text.isSelectable && !text.isEditable)
        let storage = try #require(text.textStorage)
        storage.enumerateAttribute(.link, in: NSRange(location: 0, length: storage.length)) { link, range, _ in
            if let link { text.clicked(onLink: link, at: range.location) }
        }
        #expect(opened == [BibleRef(book: 66, chapter: 19, verseFrom: 11, verseTo: 21),
                           BibleRef(book: 66, chapter: 20, verseFrom: 1, verseTo: 6),
                           BibleRef(book: 40, chapter: 12, verseFrom: 29, verseTo: 29),
                           BibleRef(book: 44, chapter: 1, verseFrom: 7, verseTo: 7)])
    }
}
