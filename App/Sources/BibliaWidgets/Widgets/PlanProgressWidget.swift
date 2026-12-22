import SwiftUI
import WidgetKit

struct PlanProgressView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme) }
    private var plan: WidgetSharedState.PlanProgress? { entry.state.plan }

    var body: some View {
        content
            .containerBackground(for: .widget) { CodiceBackground(palette: p) }
            .widgetURL(URL(string: "biblia://plans")!)
    }

    @ViewBuilder private var content: some View {
        if let plan {
            switch family {
            case .systemMedium: medium(plan)
            default: small(plan)
            }
        } else {
            empty
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image(systemName: "book.pages.fill").font(.system(size: 10)).foregroundStyle(p.accent)
            Text("PLAN DE LECTURA").font(.system(size: 9, weight: .semibold)).tracking(0.9)
                .foregroundStyle(p.inkMuted)
            Spacer(minLength: 0)
        }
    }

    private func ring(_ plan: WidgetSharedState.PlanProgress, size: CGFloat) -> some View {
        ZStack {
            Circle().stroke(p.surface, lineWidth: size * 0.12)
            Circle().trim(from: 0, to: max(0.001, plan.fraction))
                .stroke(p.accent, style: StrokeStyle(lineWidth: size * 0.12, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: -1) {
                Text("\(Int(plan.fraction * 100))%").font(.codiceSerif(size * 0.26, weight: .bold))
                    .foregroundStyle(p.ink)
            }
        }
        .frame(width: size, height: size)
    }

    private func small(_ plan: WidgetSharedState.PlanProgress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            Spacer(minLength: 0)
            HStack {
                ring(plan, size: 58)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            Text(plan.title).font(.codiceSerif(12, weight: .semibold)).foregroundStyle(p.ink).lineLimit(1)
            Text("Día \(plan.dayCurrent) de \(plan.dayTotal)")
                .font(.system(size: 10)).foregroundStyle(p.inkMuted)
        }
    }

    private func medium(_ plan: WidgetSharedState.PlanProgress) -> some View {
        HStack(spacing: 14) {
            ring(plan, size: 74)
            VStack(alignment: .leading, spacing: 5) {
                header
                Text(plan.title).font(.codiceSerif(16, weight: .semibold)).foregroundStyle(p.ink).lineLimit(2)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    Image(systemName: plan.todayDone ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(plan.todayDone ? p.accent : p.inkMuted).font(.system(size: 12))
                    Text("Día \(plan.dayCurrent): \(plan.todayReference)")
                        .font(.codiceSerif(13)).foregroundStyle(p.inkSecondary).lineLimit(1)
                }
                Text("\(plan.completed) de \(plan.dayTotal) días completados")
                    .font(.system(size: 10)).foregroundStyle(p.inkMuted)
            }
            Spacer(minLength: 0)
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            Spacer(minLength: 0)
            Text("Sin plan activo").font(.codiceSerif(15, weight: .semibold)).foregroundStyle(p.ink)
            Text("Crea un plan de lectura con Claude en la app.")
                .font(.system(size: 11)).foregroundStyle(p.inkSecondary)
            Spacer(minLength: 0)
            Text("Crear plan  ›").font(.system(size: 11, weight: .medium)).foregroundStyle(p.accent)
        }
    }
}

struct PlanProgressWidget: Widget {
    let kind = "BibliaPlanProgress"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SharedStateProvider()) { entry in
            PlanProgressView(entry: entry)
        }
        .configurationDisplayName("Progreso del plan")
        .description("Tu avance en el plan de lectura activo.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
