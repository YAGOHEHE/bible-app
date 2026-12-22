import SwiftUI
import BibliaCore

struct PlansView: View {
    @Environment(ClaudeSettings.self) private var claude
    @Environment(AppState.self) private var state
    @State private var model: PlansModel?

    var body: some View {
        Group {
            if let model { content(model) }
            else { Color.clear.onAppear { model = PlansModel(settings: claude, state: state) } }
        }
        .frame(minWidth: 560, minHeight: 460)
    }

    @ViewBuilder private func content(_ model: PlansModel) -> some View {
        NavigationSplitView {
            sidebar(model)
                .navigationSplitViewColumnWidth(min: 190, ideal: 220)
        } detail: {
            detail(model)
        }
    }

    // MARK: sidebar — lista de planes + creador

    private func sidebar(_ model: PlansModel) -> some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: 0) {
            List(selection: Binding(get: { model.selectedPlanId }, set: { if let id = $0 { model.select(id) } })) {
                Section("Mis planes") {
                    if model.plans.isEmpty {
                        Text("Aún no tienes planes").foregroundStyle(.secondary).font(.callout)
                    }
                    ForEach(model.plans) { plan in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(plan.title).font(.body).lineLimit(1)
                            if !plan.subtitle.isEmpty {
                                Text(plan.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }.tag(plan.id)
                    }
                }
            }
            Divider()
            creator(model)
        }
    }

    private func creator(_ model: PlansModel) -> some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: 8) {
            Label("Crear un plan con Claude", systemImage: "sparkles").font(.headline)
            if !claude.isReady {
                Text(claude.hasKey ? "Activa Claude en Ajustes." : "Añade tu clave API en Ajustes → Claude.")
                    .font(.caption).foregroundStyle(.orange)
            }
            TextField("Describe el plan: «Los Evangelios en 30 días» o «un plan sobre la esperanza, 2 semanas»",
                      text: $model.createRequest, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
                .disabled(!claude.isReady || model.generating)
            HStack {
                Button {
                    Task { await model.generate() }
                } label: {
                    if model.generating { ProgressView().controlSize(.small) }
                    else { Text("Generar plan") }
                }
                .disabled(!claude.isReady || model.generating || model.createRequest.trimmingCharacters(in: .whitespaces).isEmpty)
                Spacer()
            }
            if let err = model.error {
                Text(err).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
    }

    // MARK: detail — días del plan seleccionado

    @ViewBuilder private func detail(_ model: PlansModel) -> some View {
        if let plan = model.selectedPlan {
            VStack(alignment: .leading, spacing: 0) {
                header(model, plan)
                Divider()
                List {
                    ForEach(model.days, id: \.day) { day in
                        dayRow(model, day)
                    }
                }
            }
        } else {
            ContentUnavailableView("Ningún plan seleccionado",
                                   systemImage: "book.pages",
                                   description: Text("Crea un plan con Claude o elige uno de la lista."))
        }
    }

    private func header(_ model: PlansModel, _ plan: ReadingPlan) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(plan.title).font(.title2).bold()
            if !plan.subtitle.isEmpty { Text(plan.subtitle).foregroundStyle(.secondary) }
            let total = model.days.count
            let done = model.completedCount
            ProgressView(value: Double(done), total: Double(max(total, 1))) {
                HStack {
                    Text("\(done) de \(total) días").font(.caption)
                    Spacer()
                    Text(total > 0 ? "\(Int(Double(done) / Double(total) * 100))%" : "")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            HStack {
                Button(role: .destructive) { model.deleteSelected() } label: { Label("Eliminar", systemImage: "trash") }
                    .buttonStyle(.borderless)
                Button { model.archiveSelected() } label: { Label("Archivar", systemImage: "archivebox") }
                    .buttonStyle(.borderless)
                Spacer()
            }
            .font(.callout)
        }
        .padding(16)
    }

    private func dayRow(_ model: PlansModel, _ day: ReadingPlanDay) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button { model.toggle(day: day) } label: {
                Image(systemName: day.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(day.isDone ? Color.accentColor : Color.secondary)
                    .font(.title3)
            }.buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Día \(day.day)").font(.caption).foregroundStyle(.secondary)
                    Text(day.reference).font(.body.weight(.medium))
                        .strikethrough(day.isDone, color: .secondary)
                }
                if !day.note.isEmpty {
                    Text(day.note).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Button("Leer") { model.openReading(day.reference) }
                .buttonStyle(.borderless).font(.callout)
        }
        .padding(.vertical, 4)
    }
}
