import SwiftUI
import WidgetKit

struct QuickActionsView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    var renderLinks = true                               // false solo en la previsualización (ImageRenderer no dibuja Link)
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme) }

    private struct Action: Identifiable {
        let id = UUID()
        let title: String
        let systemImage: String
        let url: URL
    }

    private var actions: [Action] {
        [
            Action(title: "Reanudar", systemImage: "book.fill", url: gotoURL(entry.state.lastReference)),
            Action(title: "Buscar", systemImage: "magnifyingglass", url: URL(string: "biblia://search")!),
            Action(title: "Ir a…", systemImage: "arrow.right.circle", url: URL(string: "biblia://goto")!),
            Action(title: "Versículo", systemImage: "quote.opening",
                   url: VerseOfDayStore.verse(for: entry.date).url),
        ]
    }

    var body: some View {
        content.containerBackground(for: .widget) { CodiceBackground(palette: p) }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemSmall: small
        default: medium
        }
    }

    private func cellBody(_ a: Action) -> some View {
        HStack(spacing: 8) {
            Image(systemName: a.systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(p.accent)
                .frame(width: 20)
            Text(a.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(p.ink)
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.surface))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.hairline, lineWidth: 1))
    }

    @ViewBuilder private func cell(_ a: Action) -> some View {
        if renderLinks {
            Link(destination: a.url) { cellBody(a) }
        } else {
            cellBody(a)
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            CodiceCross(color: p.accent).frame(width: 9, height: 12)
            Text("BIBLIA").font(.system(size: 9, weight: .semibold)).tracking(1.4).foregroundStyle(p.inkMuted)
            Spacer(minLength: 0)
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(actions) { cell($0) }
            }
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 7) {
            header
            VStack(spacing: 7) {
                ForEach(actions.prefix(3)) { cell($0) }
            }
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
    }
}
