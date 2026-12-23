import SwiftUI
import WidgetKit

struct StreakView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme, mode) }
    private var s: WidgetSharedState { entry.state }

    private let dayLetters = ["L", "M", "X", "J", "V", "S", "D"]

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(URL(string: "biblia://history")!)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemMedium: medium
        default: small
        }
    }

    private func read(_ i: Int) -> Bool { s.last7.indices.contains(i) && s.last7[i] }

    /// Letra del día en la posición `i` de la fila (6 = hoy).
    private func letter(_ i: Int) -> String {
        let weekday = Calendar.current.component(.weekday, from: entry.date)   // 1 = domingo … 7 = sábado
        return dayLetters[((weekday + 5) % 7 + 1 + i) % 7]
    }

    /// Relleno = leído; contorno = no leído (se entiende sin color).
    @ViewBuilder private func dot(_ i: Int, size: CGFloat, check: Bool) -> some View {
        if read(i) {
            ZStack {
                Circle().fill(check ? p.brassFill : p.progress).widgetAccentable()
                if check {
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                        .foregroundStyle(p.onBrassFill)
                }
            }
            .frame(width: size, height: size)
        } else {
            Circle().strokeBorder(p.ctl, lineWidth: 1.6).frame(width: size, height: size)
        }
    }

    private var message: (text: String, isCall: Bool) {
        if s.readToday { return ("Hoy ya has leído", false) }
        return (s.streakDays > 0 ? "Lee hoy para seguir" : "Lee hoy para empezar", true)
    }

    private func messageText(_ size: CGFloat) -> some View {
        Text(message.text)
            .font(.system(size: size, weight: message.isCall ? .semibold : .regular))
            .foregroundStyle(message.isCall ? p.accent : p.ink2)
            .lineLimit(1).minimumScaleFactor(0.8)
            .widgetAccentable(message.isCall)
    }

    private var caption: String { s.streakDays == 1 ? "día seguido" : "días seguidos" }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(palette: p, symbol: "flame.fill", title: "Racha")
            Spacer(minLength: 4)
            HStack(alignment: .bottom, spacing: 8) {
                BigNumber(palette: p, text: "\(s.streakDays)", size: s.streakDays < 100 ? 52 : 44)
                Text(caption.replacingOccurrences(of: " ", with: "\n"))
                    .font(.system(size: 13))
                    .foregroundStyle(p.ink2)
                    .fixedSize()                          // el rótulo nunca se corta: encoge el número
                    .padding(.bottom, 4)
            }
            Spacer(minLength: 4)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    if i > 0 { Spacer(minLength: 2) }
                    dot(i, size: 14, check: false)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\((0..<7).filter(read).count) de los últimos 7 días con lectura")
            messageText(11.5).padding(.top, 9)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 15)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(palette: p, symbol: "flame.fill", title: "Racha de lectura",
                         trailing: "\(dias(s.totalDays)) en total")
            Spacer(minLength: 4)
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 3) {
                    BigNumber(palette: p, text: "\(s.streakDays)", size: s.streakDays < 100 ? 62 : 44)
                    Text(caption).font(.system(size: 12)).foregroundStyle(p.ink2).lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { i in
                        if i > 0 { Spacer(minLength: 2) }
                        VStack(spacing: 5) {
                            dot(i, size: 26, check: true)
                            Text(letter(i))
                                .font(.system(size: 10.5, weight: i == 6 ? .bold : .regular))
                                .foregroundStyle(i == 6 ? p.ink : p.mute)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(letter(i)): \(read(i) ? "leído" : "sin leer")")
                    }
                }
            }
            Spacer(minLength: 4)
            messageText(12)
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
    }
}

struct StreakWidget: Widget {
    let kind = "BibliaStreak"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedStateProvider()) { entry in
            StreakView(entry: entry)
        }
        .configurationDisplayName("Racha de lectura")
        .description("Días seguidos leyendo y tu actividad de la semana.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
