import SwiftUI
import WidgetKit

struct ReadingEntry: TimelineEntry {
    let date: Date
    let state: WidgetSharedState
}

/// Proveedor común para los widgets que leen el estado compartido.
struct SharedStateProvider: TimelineProvider {
    /// Sin fichero todavía (app recién instalada): Juan 3, sin racha y en el mes actual. El plan de ejemplo solo
    /// aparece en la galería de widgets; en el escritorio parecería un plan real.
    private func load(_ now: Date, preview: Bool = false) -> WidgetSharedState {
        if let state = WidgetSharedStore.load() { return state }
        var s = WidgetSharedState.placeholder
        if !preview { s.plan = nil }
        let c = Calendar.current.dateComponents([.year, .month], from: now)
        s.calYear = c.year ?? s.calYear
        s.calMonth = c.month ?? s.calMonth
        s.updatedAt = now
        return s
    }

    private func entry(_ state: WidgetSharedState, at date: Date) -> ReadingEntry {
        ReadingEntry(date: date, state: state.asOf(date))
    }

    func placeholder(in context: Context) -> ReadingEntry {
        ReadingEntry(date: Date(), state: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadingEntry) -> Void) {
        let now = Date()
        completion(entry(load(now, preview: context.isPreview), at: now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingEntry>) -> Void) {
        let now = Date(), cal = Calendar.current
        let state = load(now)
        // Ahora y las próximas 3 medianoches: «Lee hoy para seguir» aparece al cambiar el día aunque no se abra la app.
        let today = cal.startOfDay(for: now)
        let midnights = (1...3).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
        let entries = ([now] + midnights).map { entry(state, at: $0) }
        // La app recarga al cambiar la lectura; releer el fichero cada hora cubre una recarga perdida.
        // Si el sistema la retrasa, las entradas de medianoche siguen valiendo.
        let next = cal.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

func gotoURL(_ ref: String) -> URL {
    var c = URLComponents(); c.scheme = "biblia"; c.host = "goto"
    c.queryItems = [URLQueryItem(name: "ref", value: ref)]
    return c.url ?? URL(string: "biblia://goto")!
}

/// Libro de una referencia («1 Corintios 13» → «1 Corintios»): quita solo el capítulo (y versículo) del final.
func bookName(_ reference: String) -> String {
    let book = reference.replacingOccurrences(of: #"\s*\d+([:.]\d+([-–]\d+)?)?\s*$"#, with: "", options: .regularExpression)
    return book.isEmpty ? reference : book
}

struct ContinueReadingView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme, mode) }
    private var s: WidgetSharedState { entry.state }

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(gotoURL(s.lastReference))
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemMedium: medium
        default: small
        }
    }

    private func chapter(_ size: CGFloat, bookLines: Int = 1) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            BigNumber(palette: p, text: "\(s.lastChapter)", size: size)
            Text(bookName(s.lastReference))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(p.ink)
                .lineLimit(bookLines).minimumScaleFactor(0.6)
        }
    }

    /// Columna del ancho de su contenido; los nombres largos («Cantar de los Cantares») van en dos líneas.
    @ViewBuilder private var leftColumn: some View {
        if bookName(s.lastReference).count > 14 {
            chapter(66, bookLines: 2).frame(width: 112, alignment: .leading)
        } else {
            chapter(66).fixedSize(horizontal: true, vertical: false)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(palette: p, symbol: "book", title: "Continuar")
            Spacer(minLength: 4)
            chapter(52)
            Spacer(minLength: 4)
            GoLabel(palette: p, title: "Reanudar")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 15)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(palette: p, symbol: "book", title: "Continuar leyendo", trailing: s.lastTranslation)
            HStack(spacing: 18) {
                leftColumn
                VStack(alignment: .leading, spacing: 8) {
                    if !s.lastSnippet.isEmpty {
                        Text(s.lastSnippet)
                            .font(.codiceSerif(14))
                            .codiceLineHeight(1.45, size: 14)
                            .foregroundStyle(p.ink2)
                            .lineLimit(3)
                    }
                    GoLabel(palette: p, title: "Reanudar")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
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
        .contentMarginsDisabled()
    }
}
