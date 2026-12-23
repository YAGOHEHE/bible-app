import BibliaCore
import SwiftUI
import AppKit

/// S03: vista paralela. Una sola lista de filas por versículo con N celdas (desplazamiento sincronizado).
struct ParallelView: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            // Fuera del contenido: también con una sola versión se puede pasar a «Intercalado».
            ParallelModeBar()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(theme.palette.background)
        .overlay(alignment: .bottom) { ToastView() }
        .overlay(alignment: .topTrailing) { SearchTermsChip() }
        .verseActionBarDock()
    }

    private var content: some View {
        Group {
            if !state.glossMode && state.parallelColumns.count < 2 {
                EmptyState(title: "Activa otra versión para comparar", symbol: "rectangle.split.2x1",
                           detail: "La vista paralela necesita al menos dos versiones activas. Actívalas en el gestor de versiones.") {
                    Button("Abrir gestor de versiones") { state.showVersions = true }.buttonStyle(.biblia(.primary))
                }
            } else if (state.glossMode ? state.glossRows : state.parallelRows).isEmpty {
                EmptyState(title: "Capítulo no disponible", symbol: "book.closed",
                           detail: "Ninguna de las versiones activas incluye \(state.bookName(state.book)) \(state.chapter).")
            } else {
                GeometryReader { geo in
                    // BUG-002: ancho realmente disponible (tras barra lateral e inspector), no el de la ventana.
                    let stacked = ParallelMetrics.isStacked(availableWidth: geo.size.width,
                                                            columns: state.parallelColumns.count,
                                                            layout: state.parallelLayout)
                    // Identidad distinta por estilo: el LazyVStack no reutiliza filas de columnas como filas de glosas.
                    ParallelContent(stacked: stacked).id(stacked)
                }
                .id(state.chapterKey + state.parallelColumns.map(\.id).joined() + state.glossColumns.map(\.id).joined()
                    + (state.glossMode ? "g" : "c"))
            }
        }
    }
}

/// Franja bajo la barra de herramientas: «Columnas | Intercalado» y, en intercalado, el menú «Glosas».
private struct ParallelModeBar: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 12) {
            SegmentedChoice(options: ParallelLayout.allCases.map { (value: $0, label: $0.label) },
                            selection: Binding(get: { state.parallelLayout }, set: { state.setParallelLayout($0) }))
                .fixedSize()
                .help("Columnas o intercalado")
                .accessibilityLabel("Disposición de la vista paralela")
            if state.parallelLayout == .interleaved { GlossMenu() }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 42)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.palette.border).frame(height: 1) }
    }
}

enum ParallelMetrics {
    static let minColumn: CGFloat = 300
    /// «Códice»: 36 pt entre columnas, margen común de 44 pt para el número de versículo.
    static let columnGap: CGFloat = 36
    static let gutter: CGFloat = 44
    static let sidePadding: CGFloat = 48
    /// Estilo «Principal + glosas»: 6 pt entre versiones de un versículo y 18 pt entre versículos.
    static let glossVersionGap: CGFloat = 6
    static let glossVerseGap: CGFloat = 18

    /// Ancho por columna dado el ancho disponible del panel de lectura.
    static func columnWidth(availableWidth: CGFloat, columns: Int) -> CGFloat {
        let n = CGFloat(max(1, columns))
        return (availableWidth - sidePadding - gutter - (n - 1) * columnGap) / n
    }

    /// ¿Disposición apilada? Si el usuario eligió intercalado o cada columna cabría en < 300 pt.
    static func isStacked(availableWidth: CGFloat, columns: Int, layout: ParallelLayout) -> Bool {
        layout == .interleaved || columnWidth(availableWidth: availableWidth, columns: columns) < minColumn
    }
}

/// Reglas de las cabeceras de columna (puras).
enum ParallelColumnRules {
    /// La columna principal no se puede quitar (su × no se muestra); las demás sí.
    static func canRemove(_ id: String, primary: String) -> Bool { id != primary }
}

/// Banda de fondo de una fila: UNA sola para todas las columnas (y el margen del número).
enum ParallelBand {
    /// La selección gana (mezclada con el resaltado de usuario); luego el resaltado; luego el destello de salto.
    static func fill(selected: Bool, highlight: HighlightColor?, flashAlpha: Double, palette: ThemePalette) -> Color? {
        if selected { return highlight.flatMap { palette.highlightSelected[$0] } ?? palette.selection }
        if let h = highlight, let c = palette.highlight[h] { return c }
        if flashAlpha > 0 { return palette.selection.opacity(flashAlpha) }
        return nil
    }
}

/// Alineación vertical por la primera línea del texto (el número del margen cae sobre la línea base del versículo,
/// aunque una columna tenga un título de sección encima).
extension VerticalAlignment {
    private enum VerseBase: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d[.top] } }
    static let verseBase = VerticalAlignment(VerseBase.self)
}

private struct ParallelContent: View {
    @Environment(AppState.self) private var state
    @Environment(AppSettings.self) private var settings
    @Environment(\.theme) private var theme
    let stacked: Bool
    @State private var topID: Int?
    @State private var tracking = false
    @FocusState private var focused: Bool

    /// Estilo «Principal + glosas»: el intercalado, y el apilado de Columnas en ventana estrecha.
    private var glossStyle: Bool { state.glossMode || stacked }
    private var source: (rows: [ParallelRow], cols: [Translation]) {
        state.glossMode ? (state.glossRows, state.glossColumns) : (state.parallelRows, state.parallelColumns)
    }
    private func groups() -> [GlossGroup] {
        let src = source
        let blocks = ChapterBuilder.blocks(items: state.items, layout: state.layout, mode: .book, showHeadings: settings.showHeadings)
        return GlossBuilder.groups(rows: src.rows, blocks: blocks, columns: src.cols.map { ($0.id, $0.language) },
                                   showGlosses: state.showGlosses)
    }
    private func numbers(_ g: [GlossGroup]) -> [Int] { glossStyle ? g.map(\.number) : state.parallelRows.map(\.number) }

    var body: some View {
        let gs = glossStyle ? groups() : []
        let nums = numbers(gs)
        let flat = gs.flatMap(\.blocks)
        VStack(spacing: 0) {
            if !glossStyle { ColumnHeaders() }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ChapterHeaderView(bookName: state.bookName(state.book), chapter: state.chapter,
                                          versionName: glossStyle
                                              ? (state.currentTranslation?.name ?? state.translationId) : nil,
                                          verseCount: glossStyle
                                              ? ChapterHeaderView.verseCount(state.items) : state.parallelRows.count)
                            .padding(.bottom, theme.pt * (glossStyle ? 0.8 : 0.6))
                            .id(-1)
                        if state.glossMode && state.glossSet.effective(primary: state.translationId).isEmpty {
                            GlossPrompt()
                        }
                        if glossStyle {
                            ForEach(gs) { g in
                                GlossGroupView(group: g, allBlocks: flat)
                                    .id(g.number)
                            }
                        } else {
                            ForEach(state.parallelRows) { row in
                                ParallelRowView(row: row).id(row.number)
                            }
                        }
                    }
                    .scrollTargetLayout()
                    .frame(maxWidth: glossStyle ? 760 : .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, glossStyle ? 28 : 20)
                    .frame(maxWidth: .infinity)
                }
                .scrollPosition(id: $topID, anchor: .top)
                .focusable()
                .focused($focused)
                .focusEffectDisabled()
                .onKeyPress(.leftArrow) { state.goPrev(); return .handled }
                .onKeyPress(.rightArrow) { state.goNext(); return .handled }
                .onKeyPress(.escape) { state.clearSelection(); state.clearFlash(); return .handled }
                .onAppear { focused = true; scroll(proxy, to: state.scrollRequest.verse) }
                .onChange(of: state.scrollRequest) { _, r in scroll(proxy, to: r.verse) }
                .onChange(of: settings.fontScale) { _, _ in scroll(proxy, to: state.anchorVerse) }
                .onChange(of: stacked) { _, _ in scroll(proxy, to: state.anchorVerse) }
                .onChange(of: state.actionBarVisible) { _, on in if on { reveal(proxy) } }
                .onChange(of: state.actionBarVerse) { _, _ in if state.actionBarVisible { reveal(proxy) } }
                .onChange(of: topID) { _, new in
                    guard tracking, let new else { return }
                    state.scrolled(toVerse: new < 0 ? (nums.first ?? 1) : new)
                }
            }
        }
    }

    /// La barra inferior reduce el área visible: desplaza lo mínimo para que la fila siga a la vista.
    private func reveal(_ proxy: ScrollViewProxy) {
        let verse = state.actionBarVerse
        tracking = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            if numbers(glossStyle ? groups() : []).contains(verse) { proxy.scrollTo(verse) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { tracking = true }
        }
    }

    private func scroll(_ proxy: ScrollViewProxy, to verse: Int) {
        tracking = false
        DispatchQueue.main.async {
            let rows = numbers(glossStyle ? groups() : [])
            let target = rows.first { $0 >= verse }
            let id = (target == nil || target == rows.first) ? -1 : target!
            proxy.scrollTo(id, anchor: .top)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { proxy.scrollTo(id, anchor: .top) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { tracking = true }
        }
    }
}

func languageName(_ code: String) -> String {
    switch code { case "zh": "中文"; case "es": "Español"; case "en": "English"; default: code.uppercased() }
}

/// Cabeceras de columna fijas (fuera del ScrollView): la identidad de la versión vive solo aquí.
private struct ColumnHeaders: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Color.clear.frame(width: ParallelMetrics.gutter, height: 1)
            HStack(alignment: .firstTextBaseline, spacing: ParallelMetrics.columnGap) {
                ForEach(state.parallelColumns) { t in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(t.id).font(theme.uiFont(size: 13, weight: .semibold))
                            .foregroundStyle(theme.palette.textPrimary)
                            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        Text(t.name).font(theme.uiFont(size: 12))
                            .lineLimit(1).truncationMode(.tail)
                            .foregroundStyle(theme.palette.textMuted)
                        Spacer(minLength: 0)
                        if ParallelColumnRules.canRemove(t.id, primary: state.translationId) {
                            Button { state.setVersionEnabled(t.id, false) } label: {
                                Image(systemName: "xmark").font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(theme.palette.textMuted)
                                    .frame(width: 20, height: 20).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Quitar \(t.id) de la vista paralela")
                            .accessibilityLabel("Quitar la columna \(t.name)")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Columna \(t.name), \(languageName(t.language))")
                    .accessibilityAddTraits(.isHeader)
                }
            }
        }
        .padding(.vertical, 8)
        .overlay { ColumnRules(count: state.parallelColumns.count) }
        .padding(.horizontal, 24)
        .background(theme.palette.background)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.palette.border).frame(height: 1) }
    }
}

/// Líneas verticales entre columnas, en mitad de cada hueco; repite la geometría de filas y cabeceras.
private struct ColumnRules: View {
    @Environment(\.theme) private var theme
    let count: Int

    var body: some View {
        HStack(spacing: ParallelMetrics.columnGap) {
            ForEach(0..<max(0, count), id: \.self) { i in
                Color.clear.frame(maxWidth: .infinity)
                    .overlay(alignment: .leading) {
                        if i > 0 {
                            Rectangle().fill(theme.palette.border).frame(width: 1)
                                .offset(x: -ParallelMetrics.columnGap / 2)
                        }
                    }
            }
        }
        .padding(.leading, ParallelMetrics.gutter)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct ParallelRowView: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    let row: ParallelRow

    var body: some View {
        let selected = state.selectedVerses.contains(row.number)
        let cols = state.parallelColumns
        let ann = state.chapterAnnotations.forDisplayVerse(number: row.number)
        let hl = state.chapterAnnotations.highlights[row.number]
        let flashed = !selected && state.flashAlpha > 0 && state.flashVerses.contains(row.number)
        let band = ParallelBand.fill(selected: selected, highlight: hl, flashAlpha: flashed ? state.flashAlpha : 0,
                                     palette: theme.palette)
        HStack(alignment: .verseBase, spacing: 0) {
            HStack(spacing: 3) {
                if ann.isBookmarked { Text("\u{2691}").font(.system(size: theme.pt * 0.6, weight: .bold)).foregroundStyle(theme.palette.bookmarkMarker) }
                Text("\(row.number)")
                    .font(.system(size: theme.pt * 0.68, weight: .semibold).monospacedDigit())
                    .foregroundStyle(theme.palette.verseNumber)
            }
            .frame(width: ParallelMetrics.gutter, alignment: .leading)
            .alignmentGuide(.verseBase) { $0[.firstTextBaseline] }
            .accessibilityHidden(true)
            HStack(alignment: .verseBase, spacing: ParallelMetrics.columnGap) {
                ForEach(Array(row.cells.enumerated()), id: \.offset) { i, cell in
                    ParallelCellView(cell: cell, column: cols[safe: i], row: row.number, selected: selected)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, theme.verseGap + theme.pt * 0.25)
        .background {
            if let band {
                RoundedRectangle(cornerRadius: 4, style: .continuous).fill(band)
                    .padding(.horizontal, -8).padding(.vertical, 2)
            }
        }
        .overlay { ColumnRules(count: cols.count) }
        .contentShape(Rectangle())
        .onTapGesture {
            let m = NSEvent.modifierFlags
            state.clickVerse(row.number, shift: m.contains(.shift), command: m.contains(.command))
        }
        .contextMenu { VerseMenuItems(scope: state.scope(forContextVerse: row.number)) }
    }
}

/// Celda de columna: solo texto (sin número ni fondo propio; la banda de la fila va detrás de todas las columnas).
private struct ParallelCellView: View {
    @Environment(\.theme) private var theme
    @Environment(AppSettings.self) private var settings
    @Environment(AppState.self) private var state
    let cell: ParallelCell
    let column: Translation?
    let row: Int
    let selected: Bool

    private var latin: Bool { (column?.language ?? "es") != "zh" }
    private var name: String { column?.name ?? column?.id ?? "" }
    /// Búsqueda y Strong sí; resaltado/selección/destello los pinta la banda de la fila.
    private var highlight: TextHighlight {
        var h = column.map { state.highlight(for: $0.id) } ?? TextHighlight(terms: state.searchTerms)
        h.flash = []; h.flashAlpha = 0
        h.ann.highlights = [:]
        h.selectedBehind = selected
        return h
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch cell {
            case .verse(let v):
                if settings.showHeadings {
                    ForEach(Array(v.headings.enumerated()), id: \.offset) { i, h in
                        Text(h).font(theme.headingFont).foregroundStyle(theme.palette.heading)
                            .padding(.top, i == 0 ? theme.pt * 0.2 : theme.pt * 0.1)
                            .padding(.bottom, theme.pt * 0.3)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                verseText(v)
                    .alignmentGuide(.verseBase) { $0[.firstTextBaseline] }
            case .covered(let v):
                Text("\u{2191} (\(v.label))")
                    .font(.system(size: theme.pt * 0.85)).foregroundStyle(theme.palette.textMuted)
                    .alignmentGuide(.verseBase) { $0[.firstTextBaseline] }
                    .accessibilityLabel("\(name). Versículo \(row) incluido en el versículo \(v.label)")
            case .missing:
                Text("\u{2014}")
                    .font(.system(size: theme.pt)).foregroundStyle(theme.palette.textMuted)
                    .alignmentGuide(.verseBase) { $0[.firstTextBaseline] }
                    .accessibilityLabel("Versículo \(row) no existe en \(name)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func verseText(_ v: DisplayVerse) -> some View {
        let piece = Piece(verse: v.number, end: v.endNumber, label: nil, text: v.text)
        let attr = VerseText.attributed(pieces: [piece], theme: theme, latin: latin, selected: [], links: false, hl: highlight)
        let spacing = theme.lineSpacing(latin: latin), tracking = latin ? 0 : theme.pt * 0.02
        let rounded = attr.hasRoundedBackgrounds
        return Text(rounded ? attr.strippingRoundedBackgrounds() : attr)
            .lineSpacing(spacing)
            .tracking(tracking)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if rounded {
                    RoundedBackdrop(attr: attr, bodyFont: theme.readingNSFont(latin: latin), lineSpacing: spacing, tracking: tracking)
                }
            }
            .environment(\.openURL, OpenURLAction { url in
                if let id = NoteLink.parse(url) { state.openNoteIcon(id: id); return .handled }
                guard url.scheme == StrongLink.scheme else { return .systemAction }
                state.openStrong(link: url); return .handled
            })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name). Versículo \(v.label). \(v.text)")
    }
}
