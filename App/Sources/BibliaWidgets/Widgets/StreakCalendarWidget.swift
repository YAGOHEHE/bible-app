import SwiftUI
import WidgetKit

/// Rejilla del mes con la cinta de días seguidos. Las filas encogen si no caben (meses de 6 semanas).
private struct MonthGrid: View {
    struct Metrics {
        let cell: CGFloat, gap: CGFloat, font: CGFloat, headerFont: CGFloat, inset: CGFloat
        static let small = Metrics(cell: 15, gap: 3, font: 10, headerFont: 10, inset: 1.5)
        static let medium = Metrics(cell: 16, gap: 3, font: 10, headerFont: 10, inset: 2)
        static let large = Metrics(cell: 36, gap: 7, font: 14, headerFont: 12, inset: 4)
    }

    let palette: Codice
    let month: StreakBands.Month
    let metrics: Metrics

    private var rows: CGFloat { CGFloat(month.weeks + 1) }
    private var idealHeight: CGFloat { rows * metrics.cell + (rows - 1) * metrics.gap }

    var body: some View {
        GeometryReader { g in
            let k = min(1, g.size.height / idealHeight)
            let h = metrics.cell * k, gap = metrics.gap * k, w = g.size.width / 7
            VStack(spacing: gap) {
                HStack(spacing: 0) {
                    ForEach(["L", "M", "X", "J", "V", "S", "D"], id: \.self) { d in
                        Text(d).font(.system(size: metrics.headerFont, weight: .medium))
                            .foregroundStyle(palette.mute)
                            .frame(width: w, height: h)
                    }
                }
                ForEach(0..<month.weeks, id: \.self) { week in
                    row(week, width: w, height: h, scale: k)
                }
            }
        }
        .frame(maxHeight: idealHeight)
    }

    /// Tramos contiguos de días leídos del mismo tipo (racha en curso o anterior) dentro de una semana.
    private func segments(_ cells: [StreakBands.Cell]) -> [[StreakBands.Cell]] {
        var out: [[StreakBands.Cell]] = []
        for c in cells where c.read {
            if let last = out.last?.last, last.day == c.day - 1, last.current == c.current {
                out[out.count - 1].append(c)
            } else {
                out.append([c])
            }
        }
        return out
    }

    private func row(_ week: Int, width w: CGFloat, height h: CGFloat, scale k: CGFloat) -> some View {
        let cells = month.cells.filter { (month.leading + $0.day - 1) / 7 == week }
        return ZStack(alignment: .topLeading) {
            // Cada tramo es una sola forma: así la cinta no tiene costuras entre días contiguos.
            ForEach(segments(cells), id: \.first!.day) { seg in
                let a = seg.first!, z = seg.last!
                let left = CGFloat(a.column) * w + (a.startsBand ? metrics.inset : 0)
                let right = CGFloat(z.column + 1) * w - (z.endsBand ? metrics.inset : 0)
                UnevenRoundedRectangle(topLeadingRadius: a.startsBand ? h / 2 : 0,
                                       bottomLeadingRadius: a.startsBand ? h / 2 : 0,
                                       bottomTrailingRadius: z.endsBand ? h / 2 : 0,
                                       topTrailingRadius: z.endsBand ? h / 2 : 0)
                    .fill(a.current ? palette.brassFill : palette.brassSoft)
                    .frame(width: right - left, height: h)
                    .offset(x: left)
                    .widgetAccentable()
            }
            ForEach(cells, id: \.day) { c in
                Text("\(c.day)")
                    .font(.system(size: metrics.font * max(k, 0.85),
                                  weight: c.current ? .bold : (c.read ? .semibold : .regular)))
                    .monospacedDigit()
                    .foregroundStyle(color(c))
                    .opacity(c.future && !c.read ? 0.8 : 1)
                    .frame(width: w, height: h)
                    .offset(x: CGFloat(c.column) * w)
                    .accessibilityLabel("\(c.day): \(c.read ? "leído" : "sin leer")")
            }
        }
        .frame(maxWidth: .infinity, minHeight: h, maxHeight: h, alignment: .topLeading)
    }

    private func color(_ c: StreakBands.Cell) -> Color {
        if c.current { return palette.onBrassFill }
        if c.read { return palette.ink }
        return c.future ? palette.mute : palette.ink2
    }
}

struct StreakCalendarView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme, mode) }
    private var s: WidgetSharedState { entry.state }

    private let monthNames = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto",
                              "Septiembre", "Octubre", "Noviembre", "Diciembre"]

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(URL(string: "biblia://history")!)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemSmall: small
        case .systemLarge: large
        default: medium
        }
    }

    private var title: String { monthNames[min(max(s.calMonth - 1, 0), 11)] }

    private var month: StreakBands.Month {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: entry.date)
        let isCurrent = c.year == s.calYear && c.month == s.calMonth
        return StreakBands.month(year: s.calYear, month: s.calMonth, readDays: s.monthDays,
                                 streakDays: s.streakDays, readToday: s.readToday,
                                 today: isCurrent ? c.day : nil)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(palette: p, symbol: "calendar", title: title, trailing: dias(s.monthDays.count))
            Spacer(minLength: 3)
            MonthGrid(palette: p, month: month, metrics: .small)
        }
        .padding(.horizontal, 16).padding(.vertical, 15)
    }

    private var medium: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 0) {
                MonthGrid(palette: p, month: month, metrics: .medium)
                Spacer(minLength: 0)
            }
            .frame(width: 178)
            VStack(alignment: .leading, spacing: 0) {
                WidgetHeader(palette: p, symbol: "calendar", title: title)
                Spacer(minLength: 2)
                BigNumber(palette: p, text: "\(s.streakDays)", size: 46)
                Text(s.streakDays == 1 ? "día seguido" : "días seguidos")
                    .font(.system(size: 12)).foregroundStyle(p.ink2)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.top, 2)
                Spacer(minLength: 2)
                Text("\(s.monthDays.count) este mes")
                    .font(.system(size: 12)).monospacedDigit().foregroundStyle(p.mute)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 17, weight: .bold)).tracking(-0.2).foregroundStyle(p.ink)
                Spacer(minLength: 8)
                Text(s.monthDays.count == 1 ? "1 día leído" : "\(s.monthDays.count) días leídos")
                    .font(.system(size: 12.5)).monospacedDigit().foregroundStyle(p.mute)
            }
            MonthGrid(palette: p, month: month, metrics: .large).padding(.top, 12)
            Spacer(minLength: 6)
            HStack(spacing: 7) {
                Image(systemName: "flame.fill").font(.system(size: 13)).foregroundStyle(p.brass)
                    .widgetAccentable()
                    .accessibilityHidden(true)
                Text("\(dias(s.streakDays)) de racha")
                    .font(.system(size: 12.5, weight: .semibold)).foregroundStyle(p.ink)
            }
        }
        .padding(.horizontal, 22).padding(.vertical, 20)
    }
}

struct StreakCalendarWidget: Widget {
    let kind = "BibliaStreakCalendar"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedStateProvider()) { entry in
            StreakCalendarView(entry: entry)
        }
        .configurationDisplayName("Calendario de rachas")
        .description("Un calendario del mes con los días que has leído.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
