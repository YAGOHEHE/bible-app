import SwiftUI
import WidgetKit

struct StreakView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme) }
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

    private var flame: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill")
                .font(.system(size: 22))
                .foregroundStyle(s.readToday ? p.accent : p.inkMuted)
            VStack(alignment: .leading, spacing: -2) {
                Text("\(s.streakDays)")
                    .font(.codiceSerif(30, weight: .bold))
                    .foregroundStyle(p.ink)
                Text(s.streakDays == 1 ? "día" : "días")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(p.inkMuted)
            }
        }
    }

    /// Fila de los últimos 7 días (índice 6 = hoy), con el día de la semana.
    private func weekRow(compact: Bool) -> some View {
        let today = Calendar.current.component(.weekday, from: entry.date) // 1=domingo…7=sábado
        return HStack(spacing: compact ? 6 : 9) {
            ForEach(0..<7, id: \.self) { i in
                // índice 0 = hace 6 días … 6 = hoy. Letra del día correspondiente.
                let weekdayNum = ((today - 1) - (6 - i) + 7 * 2) % 7   // 0=domingo
                let letterIdx = (weekdayNum + 6) % 7                   // mapear a L,M,X,J,V,S,D
                VStack(spacing: 4) {
                    Circle()
                        .fill(s.last7[i] ? p.accent : p.hairline)
                        .frame(width: compact ? 9 : 11, height: compact ? 9 : 11)
                    if !compact {
                        Text(dayLetters[letterIdx])
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(p.inkMuted)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            Text("RACHA DE LECTURA")
                .font(.system(size: 9, weight: .semibold)).tracking(1.0)
                .foregroundStyle(p.inkMuted)
            Spacer(minLength: 0)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            Spacer(minLength: 0)
            flame
            Spacer(minLength: 0)
            weekRow(compact: true)
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            Spacer(minLength: 0)
            HStack(alignment: .center) {
                flame
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(s.totalDays)")
                        .font(.codiceSerif(20, weight: .semibold)).foregroundStyle(p.ink)
                    Text("días en total").font(.system(size: 9)).foregroundStyle(p.inkMuted)
                }
            }
            Spacer(minLength: 0)
            weekRow(compact: false)
            Text(s.readToday ? "¡Hoy ya has leído!" : "Aún no has leído hoy")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(s.readToday ? p.accent : p.inkSecondary)
        }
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
    }
}
