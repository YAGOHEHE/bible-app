import BibliaCore
import SwiftUI

/// Pestaña «Referencias» del inspector: referencias cruzadas del rango, de más a menos votadas.
struct RefsTab: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    @State private var all: [CrossRef] = []
    @State private var shown = CrossRefList.pageSize
    @State private var loaded = false

    private struct Key: Equatable { var r: ClosedRange<Int>?; var b: Int; var c: Int; var t: String }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let r = state.refsTarget, state.refsBook > 0 {
                header(r)
                if !loaded {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if all.isEmpty {
                    placeholder("Sin referencias cruzadas", "Este pasaje no tiene referencias en el conjunto de datos.")
                } else {
                    list
                }
            } else {
                placeholder("Referencias", "Selecciona un versículo y elige Referencias en la barra de acciones.")
            }
        }
        .task(id: Key(r: state.refsTarget, b: state.refsBook, c: state.refsChapter, t: state.translationId)) {
            loaded = false
            all = state.crossRefs()
            shown = CrossRefList.pageSize
            loaded = true
        }
    }

    private func placeholder(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "arrow.triangle.branch").font(.system(size: 28)).foregroundStyle(theme.palette.textMuted)
            Text(title).font(theme.uiFont(size: 15, weight: .semibold)).multilineTextAlignment(.center)
                .foregroundStyle(theme.palette.textPrimary)
            Text(detail).font(theme.uiFont(size: 13))
                .foregroundStyle(theme.palette.textSecondary).multilineTextAlignment(.center)
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func header(_ r: ClosedRange<Int>) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(RefLabel.text(bookName: state.bookName(state.refsBook), chapter: state.refsChapter,
                               from: r.lowerBound, to: r.upperBound))
                .font(theme.uiFont(size: 15, weight: .semibold)).foregroundStyle(theme.palette.heading)
            Text(loaded ? (all.count == 1 ? "1 referencia" : "\(all.count) referencias") + ", de más a menos votadas" : "Cargando…")
                .font(theme.uiFont(size: 12)).monospacedDigit().foregroundStyle(theme.palette.textMuted)
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 6)
        .accessibilityElement(children: .combine)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(all.prefix(shown), id: \.self) { r in
                    let row = state.crossRefRow(r)
                    Button { state.navigate(to: row.target) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(row.label).font(theme.uiFont(size: 13, weight: .semibold))
                                    .foregroundStyle(theme.palette.accent)
                                Spacer(minLength: 4)
                                Text("\(row.votes)").font(theme.uiFont(size: 11.5)).monospacedDigit()
                                    .foregroundStyle(theme.palette.textMuted)
                                    .help("Votos")
                            }
                            Text(row.snippet ?? "—")
                                .font(theme.readingFont(latin: state.isLatin, size: 13)).lineLimit(3)
                                .foregroundStyle(row.snippet == nil ? theme.palette.textMuted : theme.palette.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 9)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(row.label). \(row.snippet ?? "Este versículo no existe en esta versión.")")
                    .accessibilityHint("Ir al pasaje")
                    Rectangle().fill(theme.palette.border).frame(height: 1)
                }
                if all.count > shown {
                    Button("Mostrar más (\(all.count - shown) restantes)") { shown += CrossRefList.pageSize }
                        .buttonStyle(.plain)
                        .font(theme.uiFont(size: 13, weight: .semibold))
                        .foregroundStyle(theme.palette.accent)
                        .padding(.vertical, 9)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
    }
}
