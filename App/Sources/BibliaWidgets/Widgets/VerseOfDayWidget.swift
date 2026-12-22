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
    @Environment(\.colorScheme) private var scheme
    let entry: VerseEntry
    var forcedFamily: WidgetFamily? = nil                 // solo para previsualización; nil en el widget real
    private var family: WidgetFamily { forcedFamily ?? envFamily }

    private var p: Codice { Codice.current(scheme) }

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

    private var header: some View {
        HStack(spacing: 5) {
            CodiceCross(color: p.accent).frame(width: 9, height: 12)
            Text("VERSÍCULO DEL DÍA")
                .font(.system(size: 9, weight: .semibold)).tracking(1.1)
                .foregroundStyle(p.inkMuted)
            Spacer(minLength: 0)
        }
    }

    private var reference: some View {
        Text(entry.verse.ref)
            .font(.codiceSerif(13, weight: .semibold))
            .foregroundStyle(p.accent)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            Text(entry.verse.text)
                .font(.codiceSerif(13))
                .foregroundStyle(p.ink)
                .lineSpacing(1.5)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            reference
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 7) {
            header
            Text(entry.verse.text)
                .font(.codiceSerif(16))
                .foregroundStyle(p.ink)
                .lineSpacing(2.5)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 2)
            reference
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Spacer(minLength: 0)
            Text("“")
                .font(.codiceSerif(44, weight: .bold))
                .foregroundStyle(p.accent.opacity(0.35))
                .frame(height: 20, alignment: .top)
            Text(entry.verse.text)
                .font(.codiceSerif(21))
                .foregroundStyle(p.ink)
                .lineSpacing(5)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            HStack {
                Rectangle().fill(p.accent).frame(width: 22, height: 2)
                reference.font(.codiceSerif(15, weight: .semibold))
                Spacer()
            }
        }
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
    }
}
