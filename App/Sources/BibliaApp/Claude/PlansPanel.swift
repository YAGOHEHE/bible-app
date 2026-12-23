import SwiftUI
import BibliaCore

/// Planes en la barra lateral.
struct PlansPanel: View {
    @Environment(ClaudeSettings.self) private var claude

    var body: some View { PlansContent(claudeReady: claude.isReady, claudeEnabled: claude.enabled) }
}

/// Las tres vistas del apartado: plan activo, «Mis planes» y creación.
struct PlansContent: View {
    let claudeReady: Bool
    let claudeEnabled: Bool
    @Environment(PlansModel.self) private var model
    @Environment(AppState.self) private var state

    var body: some View {
        Group {
            if model.screen == .create {
                NewPlanView(claudeReady: claudeReady, claudeEnabled: claudeEnabled)
            } else if model.screen == .active, let plan = model.selectedPlan {
                ActivePlanView(plan: plan)
            } else {
                PlanListView(claudeReady: claudeReady, claudeEnabled: claudeEnabled)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        // La base se abre después de crear el modelo.
        .onAppear { model.reload() }
        .onChange(of: state.load) { model.reload() }
    }
}

// MARK: - plan activo

private struct ActivePlanView: View {
    let plan: ReadingPlan
    @Environment(PlansModel.self) private var model
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            header
            todayCard.padding(.horizontal, 12).padding(.top, 13)
            dayList.padding(.top, 6)
            Divider().overlay(theme.palette.border)
            footer
        }
    }

    private var done: Int { model.days.filter(\.isDone).count }
    private var today: ReadingPlanDay? {
        let current = PlanLogic.currentDay(model.days)
        return model.days.first { $0.day == current }
    }

    private var header: some View {
        HStack(spacing: 13) {
            PlanRing(total: model.days.count, done: done, current: today?.day ?? model.days.count)
            VStack(alignment: .leading, spacing: 3) {
                Text(plan.title).font(theme.uiFont(size: 14.5, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary)
                    .lineLimit(3).help(plan.subtitle.isEmpty ? plan.title : plan.subtitle)
                    .accessibilityAddTraits(.isHeader)
                Text(done == 1 ? "1 día completado" : "\(done) días completados")
                    .font(theme.uiFont(size: 12)).monospacedDigit()
                    .foregroundStyle(theme.palette.textMuted)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.top, 13)
    }

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let day = today {
                Text("Lectura de hoy").font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textMuted)
                Text(day.reference).font(theme.serifFont(size: 20, weight: .medium))
                    .foregroundStyle(theme.palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 1)
                if !day.note.isEmpty {
                    Text(day.note).font(theme.uiFont(size: 13)).lineSpacing(2)
                        .foregroundStyle(theme.palette.textSecondary)
                        .lineLimit(5).help(day.note)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                HStack(spacing: 8) {
                    Button("Leer") { model.openReading(day.reference) }.buttonStyle(.biblia(.primary))
                    Spacer(minLength: 0)
                    Button { model.toggle(day: day) } label: {
                        HStack(spacing: 7) {
                            DayTick(done: day.isDone)
                            Text("Leído").font(theme.uiFont(size: 13))
                                .foregroundStyle(theme.palette.textSecondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Marcar el día \(day.day) como leído")
                }
                .padding(.top, 11)
            } else if PlanLogic.isComplete(model.days) {
                Text("Plan completado").font(theme.serifFont(size: 20, weight: .medium))
                    .foregroundStyle(theme.palette.brass)
                Text("Has leído los \(model.days.count) días.")
                    .font(theme.uiFont(size: 13)).foregroundStyle(theme.palette.textSecondary)
                    .padding(.top, 4)
            } else {
                Text("Este plan no tiene días.")
                    .font(theme.uiFont(size: 13)).foregroundStyle(theme.palette.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12).padding(.vertical, 11)
        .cardChrome()
    }

    private var dayList: some View {
        let listed = PlanLogic.listedDays(model.days)
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {   // no perezosa: con filas de alturas distintas dejaba huecos al saltar al día
                    ForEach(listed, id: \.day) { day in
                        if day.day != listed.first?.day { Divider().overlay(theme.palette.border) }
                        row(day).id(day.day)
                    }
                }
                .padding(.horizontal, 14)
            }
            .task(id: "\(plan.id)-\(PlanLogic.currentDay(model.days) ?? 0)-\(model.days.count)") {
                if let anchor = PlanLogic.anchorDay(model.days) { proxy.scrollTo(anchor, anchor: .top) }
            }
        }
    }

    private func row(_ day: ReadingPlanDay) -> some View {
        HStack(spacing: 10) {
            Button { model.toggle(day: day) } label: { DayTick(done: day.isDone) }
                .buttonStyle(.plain)
                .accessibilityLabel("Día \(day.day) leído")
                .accessibilityValue(day.isDone ? "Sí" : "No")
                .accessibilityAddTraits(day.isDone ? .isSelected : [])
            Button { model.openReading(day.reference) } label: {
                HStack(spacing: 10) {
                    Text("\(day.day)").font(theme.uiFont(size: 12)).monospacedDigit()
                        .foregroundStyle(theme.palette.textMuted)
                        .frame(minWidth: 18, alignment: .leading)
                    Text(day.reference).font(theme.serifFont(size: 14))
                        .foregroundStyle(day.isDone ? theme.palette.textMuted : theme.palette.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(day.note.isEmpty ? "Leer \(day.reference)" : day.note)
            .accessibilityLabel("Leer día \(day.day): \(day.reference)")
        }
        .padding(.vertical, 8)
    }

    private var footer: some View {
        HStack {
            Button { model.screen = .list } label: {
                Label("Mis planes", systemImage: "checklist")
                    .foregroundStyle(theme.palette.textSecondary).contentShape(Rectangle())
            }
            Spacer(minLength: 8)
            Button { model.showCreator() } label: {
                Label("Nuevo", systemImage: "plus").fontWeight(.semibold)
                    .foregroundStyle(theme.palette.accent).contentShape(Rectangle())
            }
            .accessibilityLabel("Nuevo plan")
        }
        .buttonStyle(.plain)
        .font(theme.uiFont(size: 13))
        .lineLimit(1)
        .padding(.horizontal, 14).frame(height: 40)
    }
}

// MARK: - «Mis planes»

private struct PlanListView: View {
    let claudeReady: Bool
    let claudeEnabled: Bool
    @Environment(PlansModel.self) private var model
    @Environment(\.theme) private var theme
    @State private var deleting: ReadingPlan?

    var body: some View {
        VStack(spacing: 0) {
            if model.summaries.isEmpty {
                empty
            } else {
                list
            }
            Divider().overlay(theme.palette.border)
            VStack(alignment: .leading, spacing: 8) {
                Text("Crear un plan con Claude")
                    .font(theme.uiFont(size: 13, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                PlanCreator(claudeReady: claudeReady, claudeEnabled: claudeEnabled)
            }
            .padding(12)
        }
        .confirmationDialog("¿Eliminar «\(deleting?.title ?? "")»?",
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            presenting: deleting) { plan in
            Button("Eliminar", role: .destructive) { model.delete(plan.id) }
            Button("Cancelar", role: .cancel) {}
        } message: { _ in
            Text("Se borrarán sus días y su progreso. No se puede deshacer.")
        }
    }

    private var empty: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image(systemName: "checklist").font(.system(size: 28, weight: .light))
                    .foregroundStyle(theme.palette.brass).accessibilityHidden(true)
                Text("Aún no tienes planes").font(theme.uiFont(size: 15, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary)
                Text("Describe abajo lo que quieres leer y tendrás una lectura para cada día.")
                    .font(theme.uiFont(size: 13)).foregroundStyle(theme.palette.textSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(16)
        }
        .defaultScrollAnchor(.center)
        .frame(maxHeight: .infinity)
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                SectionLabel("Mis planes").padding(.horizontal, 10).padding(.bottom, 4)
                ForEach(model.summaries) { row($0) }
            }
            .padding(.horizontal, 8).padding(.top, 12).padding(.bottom, 8)
        }
        .frame(maxHeight: .infinity)
    }

    private func row(_ summary: PlanSummary) -> some View {
        let selected = summary.id == model.selectedPlanId
        return Button { model.select(summary.id) } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(summary.plan.title).font(theme.uiFont(size: 13, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary)
                    .multilineTextAlignment(.leading).lineLimit(2)
                Text(summary.progressText).font(theme.uiFont(size: 12)).monospacedDigit()
                    .foregroundStyle(theme.palette.textMuted)
                BrassBar(fraction: summary.fraction).padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10).padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 10).fill(selected ? theme.palette.selection : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .contextMenu {
            Button("Archivar") { model.archive(summary.id) }
            Button("Eliminar…", role: .destructive) { deleting = summary.plan }
        }
    }
}

// MARK: - creación

private struct NewPlanView: View {
    let claudeReady: Bool
    let claudeEnabled: Bool
    @Environment(PlansModel.self) private var model
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 6) {
                    Button { model.screen = model.plans.isEmpty ? .list : .active } label: {
                        Image(systemName: "chevron.left").foregroundStyle(theme.palette.textSecondary)
                            .frame(width: 20, height: 22).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Volver")
                    .accessibilityLabel("Volver")
                    Text("Nuevo plan").font(theme.uiFont(size: 14.5, weight: .semibold))
                        .foregroundStyle(theme.palette.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                PlanCreator(claudeReady: claudeReady, claudeEnabled: claudeEnabled)
                if model.generating { PlanSkeleton().padding(.top, 7) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.top, 12)
        }
    }
}

/// Campo, botón, progreso y error. Sin Claude, el aviso con acceso a Ajustes.
private struct PlanCreator: View {
    let claudeReady: Bool
    let claudeEnabled: Bool
    @Environment(PlansModel.self) private var model
    @Environment(\.theme) private var theme
    @FocusState private var focused: Bool

    private static let example = "«Los Evangelios en 30 días» o «un plan sobre la esperanza, 2 semanas»"

    var body: some View {
        if claudeReady {
            VStack(alignment: .leading, spacing: 9) {
                field
                if model.generating {
                    IndeterminateBar().padding(.top, 3)
                    Text("Claude está preparando tu plan…")
                        .font(theme.uiFont(size: 13)).foregroundStyle(theme.palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: 8) {
                        Text("Solo se envía lo que escribas aquí.")
                            .font(theme.uiFont(size: 11)).foregroundStyle(theme.palette.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button("Generar plan") { generate() }
                            .buttonStyle(.biblia(.primary))
                            .fixedSize()
                            .disabled(!model.canGenerate)
                    }
                }
                if let error = model.error {
                    Text(error).font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.danger)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text(claudeEnabled
                     ? "Falta tu clave API de Anthropic. Añádela en Ajustes → Claude para crear planes."
                     : "Claude está apagado. Actívalo en Ajustes para crear planes; los que ya tienes siguen funcionando.")
                    .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                SettingsLink { Text("Abrir Ajustes") }.buttonStyle(.biblia(.primary))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var field: some View {
        @Bindable var model = model
        return TextField("", text: $model.createRequest, axis: .vertical)
            .textFieldStyle(.plain)
            .font(theme.uiFont(size: 13))
            .foregroundStyle(theme.palette.textPrimary)
            .lineLimit(3...6)
            .focused($focused)
            .onSubmit { generate() }
            .disabled(model.generating)
            .opacity(model.generating ? 0.7 : 1)
            .accessibilityLabel("Describe el plan que quieres")
            .accessibilityHint(Self.example)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .topLeading)
            // Texto de ayuda propio: el del sistema no parte líneas en una barra estrecha.
            .overlay(alignment: .topLeading) {
                if model.createRequest.isEmpty {
                    Text(Self.example).font(theme.uiFont(size: 13))
                        .foregroundStyle(theme.palette.textMuted)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .fieldChrome(focused: focused)
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
    }

    private func generate() { Task { await model.generate() } }
}

/// Barra de latón en movimiento mientras Claude responde (quieta con «Reducir movimiento»).
private struct IndeterminateBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            GeometryReader { g in
                let width = g.size.width * 0.42
                let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.4) / 1.4
                ZStack(alignment: .leading) {
                    theme.palette.track
                    Capsule().fill(theme.palette.brassFill).frame(width: width)
                        .offset(x: reduceMotion ? g.size.width * 0.22 : phase * (g.size.width + width) - width)
                }
                .clipShape(Capsule())
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

/// Días por venir, en gris, mientras se genera.
private struct PlanSkeleton: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(Array([0.58, 0.46, 0.64, 0.50, 0.56].enumerated()), id: \.offset) { _, fraction in
                HStack(spacing: 10) {
                    DayTick(done: false).opacity(0.5)
                    GeometryReader { g in
                        Capsule().fill(theme.palette.track).frame(width: g.size.width * fraction)
                    }
                    .frame(height: 10)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
