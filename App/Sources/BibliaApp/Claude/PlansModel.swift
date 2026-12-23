import Foundation
import Observation
import BibliaCore

/// Vista que muestra el apartado «Planes» (compartida por la barra lateral y la ventana).
enum PlansScreen: Equatable { case active, list, create }

/// Un plan con su progreso, para «Mis planes».
struct PlanSummary: Identifiable, Equatable {
    var plan: ReadingPlan
    var done: Int
    var total: Int
    /// Primer día pendiente; `nil` con el plan completo.
    var currentDay: Int?

    var id: Int64 { plan.id }
    var fraction: Double { total > 0 ? Double(done) / Double(total) : 0 }
    var progressText: String { currentDay.map { "Día \($0) de \(total)" } ?? "Completado" }
}

/// Lógica pura de los planes.
enum PlanLogic {
    /// Día en curso: el primero sin leer.
    static func currentDay(_ days: [ReadingPlanDay]) -> Int? { days.first { !$0.isDone }?.day }

    static func isComplete(_ days: [ReadingPlanDay]) -> Bool { !days.isEmpty && currentDay(days) == nil }

    /// Días de la lista bajo «Lectura de hoy»: todos menos el que ya está en la tarjeta.
    static func listedDays(_ days: [ReadingPlanDay]) -> [ReadingPlanDay] {
        let current = currentDay(days)
        return days.filter { $0.day != current }
    }

    /// Día que se deja arriba al abrir la lista: el anterior al que está en curso (o el último, si está completo).
    static func anchorDay(_ days: [ReadingPlanDay]) -> Int? {
        let listed = listedDays(days)
        guard let current = currentDay(days) else { return listed.last?.day }
        return (listed.last { $0.day < current } ?? listed.first)?.day
    }

    static func summaries(_ plans: [ReadingPlan], store: UserStore) -> [PlanSummary] {
        plans.map { plan in
            let progress = (try? store.planProgress(plan.id)) ?? (done: 0, total: 0)
            let days = (try? store.planDays(plan.id)) ?? []
            return PlanSummary(plan: plan, done: progress.done, total: progress.total, currentDay: currentDay(days))
        }
    }
}

@Observable
@MainActor
final class PlansModel {
    typealias Generator = (_ request: String) async throws -> GeneratedPlan

    var plans: [ReadingPlan] = []
    var summaries: [PlanSummary] = []
    var selectedPlanId: Int64?
    var days: [ReadingPlanDay] = []
    var screen: PlansScreen = .active

    var createRequest: String = ""
    private(set) var generating: Bool = false
    var error: String?

    private weak var state: AppState?
    private let isReady: () -> Bool
    private let makeGenerator: () -> Generator?

    convenience init(settings: ClaudeSettings, state: AppState?) {
        self.init(state: state, isReady: { settings.isReady }, makeGenerator: {
            settings.makeClient().map { client in
                { try await PlanGenerator.generate(request: $0, client: client) }
            }
        })
    }

    /// Inicializador con las dependencias sueltas: los tests lo usan sin red ni Llavero.
    init(state: AppState?, isReady: @escaping () -> Bool, makeGenerator: @escaping () -> Generator?) {
        self.state = state
        self.isReady = isReady
        self.makeGenerator = makeGenerator
        reload()
    }

    var selectedPlan: ReadingPlan? { plans.first { $0.id == selectedPlanId } }
    var canGenerate: Bool {
        isReady() && !generating && !createRequest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func reload() {
        let store = state?.user
        plans = (try? store?.allPlans()) ?? []
        summaries = store.map { PlanLogic.summaries(plans, store: $0) } ?? []
        if selectedPlanId == nil || !plans.contains(where: { $0.id == selectedPlanId }) {
            selectedPlanId = plans.first?.id
        }
        loadDays()
    }

    /// Abre un plan en la vista de plan activo.
    func select(_ id: Int64) { selectedPlanId = id; loadDays(); screen = .active }

    func showCreator() {
        if !generating { error = nil }
        screen = .create
    }

    private func loadDays() {
        guard let id = selectedPlanId else { days = []; return }
        days = (try? state?.user?.planDays(id)) ?? []
    }

    func toggle(day: ReadingPlanDay) {
        guard let id = selectedPlanId else { return }
        try? state?.user?.setPlanDay(id, day: day.day, done: !day.isDone)
        reload()
        state?.refreshWidgets()
    }

    func openReading(_ reference: String) {
        guard let s = state else { return }
        s.goTo(Self.firstReference(reference))
    }

    func archive(_ id: Int64) {
        try? state?.user?.archivePlan(id)
        reload(); state?.refreshWidgets()
    }

    func delete(_ id: Int64) {
        try? state?.user?.deletePlan(id)
        reload(); state?.refreshWidgets()
    }

    func generate() async {
        let req = createRequest.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isReady(), !req.isEmpty, !generating else { return }
        guard let generator = makeGenerator() else { error = ClaudeError.noAPIKey.errorDescription; return }
        guard let store = state?.user else { error = "No se pueden guardar planes ahora mismo."; return }
        generating = true; error = nil
        screen = .create
        do {
            let plan = try await generator(req)
            let days = plan.days.map { NewPlanDay(reference: $0.reference, note: $0.note ?? "") }
            let id = try store.createPlan(title: plan.title, subtitle: plan.subtitle ?? "",
                                          source: "claude", days: days)
            createRequest = ""
            selectedPlanId = id
            reload()
            if screen == .create { screen = .active }
            state?.refreshWidgets()
        } catch {
            self.error = (error as? ClaudeError)?.errorDescription ?? error.localizedDescription
        }
        generating = false
    }

    /// Primera referencia navegable de una etiqueta como «Salmos 1; Proverbios 1» o «Mateo 5–7».
    static func firstReference(_ label: String) -> String {
        let separators = CharacterSet(charactersIn: ";,–—-")
        let head = label.components(separatedBy: separators).first ?? label
        return head.trimmingCharacters(in: .whitespaces)
    }
}
