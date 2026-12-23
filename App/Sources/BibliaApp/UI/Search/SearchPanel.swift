import BibliaCore
import SwiftUI

/// S05: campo de búsqueda, opciones, historial y resultados agrupados por libro.
struct SearchPanel: View {
    @Environment(AppState.self) private var state
    @Environment(SearchModel.self) private var search
    @Environment(\.theme) private var theme
    @FocusState private var fieldFocused: Bool

    var body: some View {
        @Bindable var m = search
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass").foregroundStyle(theme.palette.textMuted)
                TextField("Buscar", text: $m.query, prompt: Text(""))
                    .textFieldStyle(.plain)
                    .fieldHint("Buscar · amor/gracia = o", visible: search.query.isEmpty)
                    .foregroundStyle(theme.palette.textPrimary)
                    .focused($fieldFocused)
                    .onSubmit { search.runNow() }
                    .onKeyPress(.escape) {
                        if search.query.isEmpty { search.deactivate() } else { search.query = "" }
                        return .handled
                    }
                    .help("Escribe una palabra o frase. Usa «/» para buscar alternativas: amor/gracia. Distingue acentos.")
                    .accessibilityLabel("Buscar en la Biblia")
                if !search.query.isEmpty {
                    Button { search.query = ""; fieldFocused = true } label: { Image(systemName: "xmark") }
                        .buttonStyle(.plain).foregroundStyle(theme.palette.textMuted).accessibilityLabel("Borrar búsqueda")
                }
            }
            .font(theme.uiFont(size: 13))
            .padding(.horizontal, 9).padding(.vertical, 4).frame(minHeight: 30)
            .fieldChrome(focused: fieldFocused)
            .padding(.horizontal, 10).padding(.top, 8).padding(.bottom, 8)

            options
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { fieldFocused = true; search.loadHistory() }
        .onChange(of: search.focusToken) { _, _ in fieldFocused = true }
        .onChange(of: search.query) { _, _ in search.scheduleSearch() }
        .onChange(of: search.scope) { _, _ in search.scheduleSearch() }
        .onChange(of: search.translationOverride) { _, _ in search.scheduleSearch() }
        .onChange(of: state.translationId) { _, _ in search.scheduleSearch() }
        .onChange(of: state.book) { _, _ in if search.scope == .book { search.scheduleSearch() } }
    }

    /// Cápsulas-menú de versión y alcance. Si no caben en una línea, el alcance baja (y se recorta si hace falta).
    private var options: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { versionMenu.fixedSize(); scopeMenu.fixedSize() }
            VStack(alignment: .leading, spacing: 6) { versionMenu; scopeMenu }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.bottom, 4)
    }

    private var versionMenu: some View {
        Menu {
            Picker("Versión", selection: Binding(get: { search.translationId }, set: { search.translationOverride = $0 })) {
                ForEach(state.translations) { Text($0.id).tag($0.id) }
            }
            .pickerStyle(.inline).labelsHidden()
        } label: {
            ChipLabel(text: search.translationId, trailingSymbol: "chevron.down")
        }
        .chipMenu()
        .help("Versión en la que buscar")
        .accessibilityLabel("Versión")
        .accessibilityValue(search.translationId)
    }

    private var scopeMenu: some View {
        @Bindable var m = search
        return Menu {
            Picker("Alcance", selection: $m.scope) {
                ForEach(SearchScopeChoice.allCases) { Text(scopeLabel($0)).tag($0) }
            }
            .pickerStyle(.inline).labelsHidden()
        } label: {
            ChipLabel(text: scopeLabel(search.scope), trailingSymbol: "chevron.down")
        }
        .chipMenu()
        .help("Dónde buscar")
        .accessibilityLabel("Alcance")
        .accessibilityValue(scopeLabel(search.scope))
    }

    private func scopeLabel(_ s: SearchScopeChoice) -> String {
        s == .book ? "Libro actual: \(state.bookName(state.book))" : s.label
    }

    @ViewBuilder private var content: some View {
        switch search.phase {
        case .idle:
            SearchIdleView()
        case .loading:
            VStack { Spacer(); ProgressView("Buscando…").foregroundStyle(theme.palette.textMuted); Spacer() }.frame(maxWidth: .infinity)
        case .empty:
            VStack(spacing: 0) {
            EmptyState(title: "Sin resultados para «\(search.trimmedQuery)»", symbol: "magnifyingglass",
                       detail: "No hay coincidencias en \(search.translationId). Prueba otra palabra, otra versión o amplía el alcance.")
            if let sg = search.suggestion {
                VStack(spacing: 6) {
                    Text(sg.message(query: search.trimmedQuery, current: search.translationId))
                        .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary)
                        .multilineTextAlignment(.center)
                    Button("Buscar en \(sg.translationId)") { search.applySuggestion() }
                        .buttonStyle(.biblia(.primary))
                }
                .padding(12)
                .accessibilityElement(children: .contain)
            }
            }
        case .failed(let msg):
            EmptyState(title: "La búsqueda ha fallado", symbol: "exclamationmark.triangle", detail: msg)
        case .results:
            SearchResultsList()
        }
    }
}

private struct SearchIdleView: View {
    @Environment(SearchModel.self) private var search
    @Environment(\.theme) private var theme

    var body: some View {
        List {
            if search.history.isEmpty {
                Section {
                    Text("Escribe al menos un carácter. Con «/» buscas alternativas (amor/gracia). La búsqueda distingue acentos pero no mayúsculas.")
                        .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textMuted)
                        .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                        .listRowSeparator(.hidden)
                }
            } else {
                Section {
                    ForEach(search.history, id: \.self) { q in
                        Button { search.start(q) } label: {
                            Label {
                                Text(q).foregroundStyle(theme.palette.textPrimary)
                            } icon: {
                                Image(systemName: "clock.arrow.circlepath").foregroundStyle(theme.palette.textMuted)
                            }
                            .font(theme.uiFont(size: 13)).lineLimit(1)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Buscar de nuevo \(q)")
                        .listRowSeparator(.hidden)
                    }
                } header: {
                    HStack {
                        SectionLabel("Búsquedas recientes").lineLimit(1)
                        Spacer(minLength: 4)
                        Button("Borrar historial") { search.clearHistory() }
                            .buttonStyle(.plain)
                            .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.accent)
                            .lineLimit(1)
                    }
                    .padding(.trailing, 8)      // la lista deja la cabecera a ras del borde; alinea con el campo de búsqueda
                    .textCase(nil)
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
    }
}

private struct SearchResultsList: View {
    @Environment(AppState.self) private var state
    @Environment(SearchModel.self) private var search
    @Environment(\.theme) private var theme

    var body: some View {
        let groups = search.groups
        VStack(spacing: 0) {
            HStack {
                Text(summary).font(theme.uiFont(size: 12)).monospacedDigit()
                    .foregroundStyle(theme.palette.textMuted)
                    .accessibilityLabel(summary)
                Spacer()
            }
            .padding(.horizontal, 12).padding(.vertical, 5)
            ScrollViewReader { proxy in
                List {
                    ForEach(groups) { g in
                        Section {
                            ForEach(g.hits) { h in
                                ResultRow(hit: h, terms: search.terms, selected: isSelected(h))
                                    .id(h.id)
                                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                                    .listRowSeparator(.hidden)
                            }
                        } header: {
                            HStack {
                                SectionLabel(state.bookName(g.book)).lineLimit(1)
                                Spacer(minLength: 4)
                                Text("\(g.count)").monospacedDigit()
                                    .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textMuted)
                            }
                            .textCase(nil)
                            .padding(.horizontal, 6)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    if search.hasMore {
                        Button("Mostrar más (\(search.hits.count) de \(search.total))") { search.showMore() }
                            .buttonStyle(.biblia(.secondary))
                            .frame(maxWidth: .infinity)
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
                .onChange(of: search.selected) { _, i in
                    if let i, let h = search.hits[safe: i] { withAnimation { proxy.scrollTo(h.id) } }
                }
            }
        }
    }

    private var summary: String {
        let n = search.total
        let noun = n == 1 ? "resultado" : "resultados"
        let shown = search.hasMore ? " · mostrando \(search.hits.count)" : ""
        return "\(n) \(noun) en \(search.translationId)\(shown)"
    }

    private func isSelected(_ h: SearchHit) -> Bool {
        guard let i = search.selected, let s = search.hits[safe: i] else { return false }
        return s.id == h.id
    }
}

private struct ResultRow: View {
    @Environment(AppState.self) private var state
    @Environment(SearchModel.self) private var search
    @Environment(\.theme) private var theme
    let hit: SearchHit
    let terms: [String]
    let selected: Bool

    var body: some View {
        let ref = "\(state.bookName(hit.book)) \(hit.chapter):\(hit.verse)"
        Button {
            if let i = search.hits.firstIndex(where: { $0.id == hit.id }) { search.open(index: i) }
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(ref).font(theme.uiFont(size: 13, weight: .semibold)).foregroundStyle(theme.palette.textPrimary)
                Text(Self.attributed(hit.text, terms: terms, theme: theme))
                    .font(theme.uiFont(size: 13)).lineLimit(3)
                    .foregroundStyle(theme.palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 9).padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Radius.field).fill(selected ? theme.palette.selection : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(ref). \(hit.text)")
        .accessibilityHint("Abre el versículo en el lector")
    }

    static func attributed(_ text: String, terms: [String], theme: Theme) -> AttributedString {
        let shown = SearchHighlighter.window(text, terms: terms)
        var a = AttributedString(shown)
        for r in SearchHighlighter.ranges(in: shown, terms: terms) {
            if let lo = AttributedString.Index(r.lowerBound, within: a), let hi = AttributedString.Index(r.upperBound, within: a) {
                a[lo..<hi].backgroundColor = theme.palette.searchHighlight
                a[lo..<hi].foregroundColor = theme.palette.textPrimary
            }
        }
        return a
    }
}

private extension View {
    /// Un `Menu` que se ve como su etiqueta (la cápsula), sin el borde ni el indicador del sistema.
    func chipMenu() -> some View {
        menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
    }
}

/// Aviso en el lector: las coincidencias de la búsqueda están resaltadas; ✕ las quita.
struct SearchTermsChip: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some View {
        if !state.searchTerms.isEmpty {
            HStack(spacing: 6) {
                Text("Coincidencias: \(state.searchTerms.map { "«\($0)»" }.joined(separator: " "))")
                    .font(.caption).lineLimit(1)
                Button { state.clearSearchHighlight() } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain).accessibilityLabel("Quitar resaltado de la búsqueda")
            }
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(theme.palette.surface, in: Capsule())
            .overlay(Capsule().stroke(theme.palette.border))
            .foregroundStyle(theme.palette.textSecondary)
            .padding(10)
        }
    }
}
