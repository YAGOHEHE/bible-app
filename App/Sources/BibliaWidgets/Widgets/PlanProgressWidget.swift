import SwiftUI
import WidgetKit

struct PlanProgressView: View {
    @Environment(\.widgetFamily) private var envFamily
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    let entry: ReadingEntry
    var forcedFamily: WidgetFamily? = nil
    private var family: WidgetFamily { forcedFamily ?? envFamily }
    private var p: Codice { Codice.current(scheme, mode) }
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

    /// Anillo con un segmento por día; en el centro, el día en curso.
    private func ring(_ plan: WidgetSharedState.PlanProgress, size: CGFloat, number: CGFloat, total: CGFloat) -> some View {
        ZStack {
            SegmentedRing(total: plan.dayTotal, done: plan.completed, fill: p.progress, track: p.track)
                .widgetAccentable()
            VStack(spacing: -2) {
                Text("\(plan.dayCurrent)")
                    .font(.codiceSerif(number, weight: .medium))
                    .foregroundStyle(p.ink)
                Text("de \(plan.dayTotal)")
                    .font(.system(size: total))
                    .foregroundStyle(p.mute)
            }
            .monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.horizontal, size * 0.14)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Día \(plan.dayCurrent) de \(plan.dayTotal), \(dias(plan.completed)) completados")
    }

    private func reference(_ plan: WidgetSharedState.PlanProgress, size: CGFloat) -> some View {
        Text(plan.todayReference)
            .font(.codiceSerif(size, weight: .medium))
            .foregroundStyle(p.ink)
            .lineLimit(1).minimumScaleFactor(0.6)
    }

    private func small(_ plan: WidgetSharedState.PlanProgress) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                ring(plan, size: 78, number: 20, total: 9.5)
                Spacer(minLength: 0)
                Image(systemName: "checklist")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(p.brass)
                    .padding(.top, 1)
                    .widgetAccentable()
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 4)
            reference(plan, size: 17)
            Text(plan.todayDone ? "Hoy, completada ✓" : "Lectura de hoy")
                .font(.system(size: 11.5)).foregroundStyle(p.mute)
                .lineLimit(1).padding(.top, 1)
        }
        .padding(.horizontal, 16).padding(.vertical, 15)
    }

    private func medium(_ plan: WidgetSharedState.PlanProgress) -> some View {
        HStack(spacing: 20) {
            ring(plan, size: 124, number: 31, total: 13.5)
            VStack(alignment: .leading, spacing: 0) {
                Text(plan.title)
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(p.mute)
                    .lineLimit(2)
                Spacer(minLength: 2)
                Text(plan.todayDone ? "Hoy, completada ✓" : "Hoy")
                    .font(.system(size: 12)).foregroundStyle(p.mute)
                reference(plan, size: 24)
                Spacer(minLength: 2)
                HStack {
                    GoLabel(palette: p, title: "Leer")
                    Spacer(minLength: 4)
                    Text("\(Int(plan.fraction * 100)) %")
                        .font(.system(size: 12)).monospacedDigit().foregroundStyle(p.mute)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(palette: p, symbol: "checklist", title: "Plan de lectura")
            Spacer(minLength: 4)
            Text("Sin plan activo").font(.system(size: 15, weight: .semibold)).foregroundStyle(p.ink)
            Text("Créalo en la app con Claude.")
                .font(.system(size: 12)).lineSpacing(2).foregroundStyle(p.ink2)
                .padding(.top, 3)
            Spacer(minLength: 4)
            GoLabel(palette: p, title: "Crear plan")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, family == .systemMedium ? 18 : 16)
        .padding(.vertical, family == .systemMedium ? 16 : 15)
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
        .contentMarginsDisabled()
    }
}
