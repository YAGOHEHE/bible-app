import SwiftUI
import WidgetKit

struct StreakCalendarView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme) }
    private var s: WidgetSharedState { entry.state }

    private let monthNames = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto",
                              "septiembre","octubre","noviembre","diciembre"]
    private let weekHeaders = ["L","M","X","J","V","S","D"]

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(URL(string: "biblia://history")!)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemLarge: large
        default: medium
        }
    }

    private var title: String {
        let m = (s.calMonth - 1).clamped(to: 0...11)
        return "\(monthNames[m].capitalized) \(s.calYear)"
    }

    /// Celdas del mes: huecos iniciales (para alinear por día de semana, lunes primero) + días.
    private func monthGrid(cell: CGFloat, spacing: CGFloat) -> some View {
        let cal = Calendar.current
        var comps = DateComponents(); comps.year = s.calYear; comps.month = s.calMonth; comps.day = 1
        let first = cal.date(from: comps) ?? entry.date
        let weekdaySun = cal.component(.weekday, from: first)   // 1=domingo…7=sábado
        let leading = (weekdaySun + 5) % 7                      // huecos antes del día 1 (lunes primero)
        let daysInMonth = cal.range(of: .day, in: .month, for: first)?.count ?? 30
        let read = Set(s.monthDays)
        let cols = Array(repeating: GridItem(.fixed(cell), spacing: spacing), count: 7)

        return VStack(alignment: .leading, spacing: spacing) {
            LazyVGrid(columns: cols, spacing: spacing) {
                ForEach(weekHeaders, id: \.self) { h in
                    Text(h).font(.system(size: 8, weight: .semibold)).foregroundStyle(p.inkMuted)
                        .frame(width: cell, height: cell * 0.7)
                }
            }
            LazyVGrid(columns: cols, spacing: spacing) {
                ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(width: cell, height: cell) }
                ForEach(1...daysInMonth, id: \.self) { d in
                    ZStack {
                        Circle().fill(read.contains(d) ? p.accent : p.surface)
                        Text("\(d)")
                            .font(.system(size: cell * 0.42, weight: .medium))
                            .foregroundStyle(read.contains(d) ? p.onAccent : p.inkSecondary)
                    }
                    .frame(width: cell, height: cell)
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image(systemName: "calendar").font(.system(size: 10)).foregroundStyle(p.accent)
            Text(title.uppercased()).font(.system(size: 9, weight: .semibold)).tracking(0.8)
                .foregroundStyle(p.inkMuted)
            Spacer(minLength: 0)
            Text("\(s.monthDays.count) días").font(.system(size: 9)).foregroundStyle(p.inkMuted)
        }
    }

    private var medium: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                header
                monthGrid(cell: 16, spacing: 3)
            }
            Spacer(minLength: 0)
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            monthGrid(cell: 38, spacing: 7)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Circle().fill(p.accent).frame(width: 10, height: 10)
                Text("día con lectura").font(.system(size: 11)).foregroundStyle(p.inkSecondary)
                Spacer()
                Image(systemName: "flame.fill").foregroundStyle(p.accent).font(.system(size: 12))
                Text("\(s.streakDays) de racha").font(.system(size: 11, weight: .medium)).foregroundStyle(p.ink)
            }
        }
    }
}

private extension Comparable {
    func clamped(to r: ClosedRange<Self>) -> Self { min(max(self, r.lowerBound), r.upperBound) }
}

struct StreakCalendarWidget: Widget {
    let kind = "BibliaStreakCalendar"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedStateProvider()) { entry in
            StreakCalendarView(entry: entry)
        }
        .configurationDisplayName("Calendario de rachas")
        .description("Un calendario del mes con los días que has leído.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
