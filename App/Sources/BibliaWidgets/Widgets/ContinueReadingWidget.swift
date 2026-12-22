import SwiftUI
import WidgetKit

struct ReadingEntry: TimelineEntry {
    let date: Date
    let state: WidgetSharedState
}

/// Proveedor común para los widgets que leen el estado compartido (continuar leyendo, racha, acciones).
struct SharedStateProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReadingEntry {
        ReadingEntry(date: Date(), state: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadingEntry) -> Void) {
        completion(ReadingEntry(date: Date(), state: WidgetSharedStore.load() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingEntry>) -> Void) {
        let state = WidgetSharedStore.load() ?? .placeholder
        // La app recarga las timelines cuando cambia la lectura; aun así refrescamos cada hora por si acaso.
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [ReadingEntry(date: Date(), state: state)], policy: .after(next)))
    }
}

func gotoURL(_ ref: String) -> URL {
    var c = URLComponents(); c.scheme = "biblia"; c.host = "goto"
    c.queryItems = [URLQueryItem(name: "ref", value: ref)]
    return c.url ?? URL(string: "biblia://goto")!
}

struct ContinueReadingView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme) }
    private var s: WidgetSharedState { entry.state }

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(gotoURL(s.lastReference))
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image(systemName: "book.closed.fill").font(.system(size: 10)).foregroundStyle(p.accent)
            Text("CONTINUAR LEYENDO")
                .font(.system(size: 9, weight: .semibold)).tracking(1.0)
                .foregroundStyle(p.inkMuted)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemMedium: medium
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            Spacer(minLength: 0)
            Text(s.lastReference)
                .font(.codiceSerif(26, weight: .semibold))
                .foregroundStyle(p.ink)
                .minimumScaleFactor(0.6).lineLimit(2)
            if !s.lastSnippet.isEmpty {
                Text(s.lastSnippet)
                    .font(.codiceSerif(11))
                    .foregroundStyle(p.inkSecondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Text("Reanudar  ›").font(.system(size: 11, weight: .medium)).foregroundStyle(p.accent)
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                header
                Spacer(minLength: 0)
                Text(s.lastReference)
                    .font(.codiceSerif(28, weight: .semibold))
                    .foregroundStyle(p.ink)
                    .minimumScaleFactor(0.6).lineLimit(1)
                if !s.lastSnippet.isEmpty {
                    Text(s.lastSnippet)
                        .font(.codiceSerif(13))
                        .foregroundStyle(p.inkSecondary)
                        .lineLimit(3)
                }
                Spacer(minLength: 0)
                Text("Reanudar la lectura  ›")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(p.accent)
            }
            Spacer(minLength: 0)
        }
    }
}

struct ContinueReadingWidget: Widget {
    let kind = "BibliaContinueReading"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedStateProvider()) { entry in
            ContinueReadingView(entry: entry)
        }
        .configurationDisplayName("Continuar leyendo")
        .description("Retoma la lectura donde la dejaste.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
