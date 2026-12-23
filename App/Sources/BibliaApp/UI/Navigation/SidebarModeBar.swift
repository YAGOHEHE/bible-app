import SwiftUI

/// Apartados de la barra lateral.
enum SidebarMode: String, CaseIterable, Identifiable {
    case books, search, notes, assistant, plans
    var id: String { rawValue }

    var label: String {
        switch self {
        case .books: "Libros"
        case .search: "Buscar"
        case .notes: "Notas"
        case .assistant: "Asistente"
        case .plans: "Planes"
        }
    }
    var symbol: String {
        switch self {
        case .books: "books.vertical"
        case .search: "magnifyingglass"
        case .notes: "square.and.pencil"
        case .assistant: "text.bubble"
        case .plans: "checklist"
        }
    }
    var help: String {
        switch self {
        case .books: "Libros y capítulos"
        case .search: "Buscar (⌘F)"
        case .notes: "Notas, resaltados y marcadores"
        case .assistant: "Asistente de estudio (⌘J)"
        case .plans: "Planes de lectura (⇧⌘P)"
        }
    }
}

/// Selector de la barra lateral: cinco apartados; solo el activo muestra su nombre, así caben en 220 pt.
struct SidebarModeBar: View {
    @Environment(AppState.self) private var state
    @Environment(SearchModel.self) private var search
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 1) {
            ForEach(SidebarMode.allCases) { m in
                let on = m == state.sidebarMode
                Button { select(m) } label: {
                    HStack(spacing: 6) {
                        Image(systemName: m.symbol).font(.system(size: 13, weight: .medium))
                        if on { Text(m.label).font(theme.uiFont(size: 12.5, weight: .semibold)).fixedSize() }
                    }
                    .foregroundStyle(on ? theme.palette.accent : theme.palette.textSecondary)
                    .padding(.horizontal, on ? 10 : 0)
                    .frame(maxWidth: on ? nil : .infinity, minHeight: 26)
                    .background(RoundedRectangle(cornerRadius: Radius.control).fill(on ? theme.palette.card : Color.clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(m.help)
                .accessibilityLabel(m.label)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 9).fill(theme.palette.track))
        .padding(.horizontal, 10).padding(.top, 8)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Apartados de la barra lateral")
    }

    private func select(_ m: SidebarMode) {
        if m == .search { search.activate() } else { state.showSidebar(m) }
    }
}
