import SwiftUI
import WidgetKit

struct QuickActionsView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    var renderLinks = true                               // false solo en la previsualización (ImageRenderer no dibuja Link)
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme, mode) }
    private var isSmall: Bool { family == .systemSmall }

    private struct Action {
        let title: String
        let systemImage: String
        let url: URL
    }

    private var actions: [Action] {
        [
            Action(title: "Reanudar", systemImage: "book", url: gotoURL(entry.state.lastReference)),
            Action(title: "Buscar", systemImage: "magnifyingglass", url: URL(string: "biblia://search")!),
            Action(title: "Ir a…", systemImage: "arrow.turn.down.right", url: URL(string: "biblia://goto")!),
            Action(title: "Versículo", systemImage: "quote.opening",
                   url: VerseOfDayStore.verse(for: entry.date).url),
        ]
    }

    var body: some View {
        VStack(spacing: 8) {
            ForEach([0, 2], id: \.self) { first in
                HStack(spacing: 8) {
                    cell(actions[first])
                    cell(actions[first + 1])
                }
            }
        }
        .padding(isSmall ? 11 : 13)
        .containerBackground(for: .widget) { CodiceBackground(palette: p) }
        // Si el sistema no admitiera `Link` en el pequeño, pulsar reanuda la lectura.
        .widgetURL(gotoURL(entry.state.lastReference))
    }

    private func icon(_ a: Action) -> some View {
        Image(systemName: a.systemImage)
            .font(.system(size: isSmall ? 15 : 16, weight: .medium))
            .foregroundStyle(p.accent)
            .frame(width: isSmall ? 18 : 19, height: 18)
            .widgetAccentable()
            .accessibilityHidden(true)
    }

    private func label(_ a: Action) -> some View {
        Text(a.title)
            .font(.system(size: isSmall ? 11.5 : 13.5, weight: .medium))
            .foregroundStyle(p.ink)
            .lineLimit(1).minimumScaleFactor(0.8)
    }

    @ViewBuilder private func cellBody(_ a: Action) -> some View {
        Group {
            if isSmall {
                VStack(alignment: .leading, spacing: 0) {
                    icon(a)
                    Spacer(minLength: 2)
                    label(a)
                }
                .padding(.horizontal, 8).padding(.vertical, 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                HStack(spacing: 10) {
                    icon(a)
                    label(a)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(p.tile))
        .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    @ViewBuilder private func cell(_ a: Action) -> some View {
        if renderLinks {
            Link(destination: a.url) { cellBody(a) }
        } else {
            cellBody(a)
        }
    }
}

struct QuickActionsWidget: Widget {
    let kind = "BibliaQuickActions"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedStateProvider()) { entry in
            QuickActionsView(entry: entry)
        }
        .configurationDisplayName("Accesos de Biblia")
        .description("Reanudar, buscar, ir a una referencia y versículo del día.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
