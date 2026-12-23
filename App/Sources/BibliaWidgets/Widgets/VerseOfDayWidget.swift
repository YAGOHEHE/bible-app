import SwiftUI
import WidgetKit

struct VerseEntry: TimelineEntry {
    let date: Date
    let verse: DailyVerse
}

struct VerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> VerseEntry {
        VerseEntry(date: Date(), verse: VerseOfDayStore.verse(for: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        completion(VerseEntry(date: Date(), verse: VerseOfDayStore.verse(for: Date())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        // Una entrada por medianoche durante los próximos 5 días: el versículo rota a diario.
        var entries: [VerseEntry] = []
        for offset in 0..<5 {
            if let day = cal.date(byAdding: .day, value: offset, to: today) {
                entries.append(VerseEntry(date: day, verse: VerseOfDayStore.verse(for: day)))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct VerseOfDayView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    let entry: VerseEntry
    var forcedFamily: WidgetFamily? = nil                 // solo para previsualización; nil en el widget real
    private var family: WidgetFamily { forcedFamily ?? envFamily }

    private var p: Codice { Codice.current(scheme, mode) }

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(entry.verse.url)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemSmall: small
        case .systemLarge: large
        default: medium
        }
    }

    private func header(date: Bool = false) -> some View {
        WidgetHeader(palette: p, symbol: "quote.opening", title: "Versículo del día",
                     trailing: date ? shortDate : nil)
    }

    private var shortDate: String {
        let months = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
        let c = Calendar.current.dateComponents([.day, .month], from: entry.date)
        return "\(c.day ?? 1) \(months[((c.month ?? 1) - 1) % 12])"
    }

    private func verseText(_ size: CGFloat, lineHeight: CGFloat) -> some View {
        Text(entry.verse.text)
            .font(.codiceSerif(size))
            .foregroundStyle(p.ink)
            .codiceLineHeight(lineHeight, size: size)
            .minimumScaleFactor(0.5)                      // los versículos largos encogen antes de cortarse
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
    }

    private func reference(_ size: CGFloat) -> some View {
        Text(entry.verse.ref)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(p.brass)
            .lineLimit(1).minimumScaleFactor(0.7)
            .widgetAccentable()
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            header()
            verseText(15, lineHeight: 1.38).padding(.top, 9)
            Spacer(minLength: 6)
            reference(12.5)
        }
        .padding(.horizontal, 16).padding(.vertical, 15)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 0) {
            header()
            Spacer(minLength: 6)
            verseText(20, lineHeight: 1.36)
            Spacer(minLength: 6)
            reference(13)
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(date: true)
            Spacer(minLength: 10)
            verseText(33, lineHeight: 1.28).tracking(-0.4)
            Spacer(minLength: 10)
            HStack {
                reference(15)
                Spacer(minLength: 8)
                GoLabel(palette: p, title: "Abrir")
            }
        }
        .padding(.horizontal, 22).padding(.vertical, 20)
    }
}

struct VerseOfDayWidget: Widget {
    let kind = "BibliaVerseOfDay"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VerseProvider()) { entry in
            VerseOfDayView(entry: entry)
        }
        .configurationDisplayName("Versículo del día")
        .description("Un versículo que cambia cada día. Pulsa para abrirlo en Biblia.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()                         // los márgenes del diseño los pone cada vista
    }
}
