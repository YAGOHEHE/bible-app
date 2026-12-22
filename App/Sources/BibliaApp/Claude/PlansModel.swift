import Foundation
import Observation
import BibliaCore

@Observable
@MainActor
final class PlansModel {
    var plans: [ReadingPlan] = []
    var selectedPlanId: Int64?
    var days: [ReadingPlanDay] = []

    var createRequest: String = ""
    var generating: Bool = false
    var error: String?

    private let settings: ClaudeSettings
    private weak var state: AppState?

    init(settings: ClaudeSettings, state: AppState?) {
        self.settings = settings
        self.state = state
        reload()
    }

    var claudeReady: Bool { settings.isReady }
    var selectedPlan: ReadingPlan? { plans.first { $0.id == selectedPlanId } }

    func reload() {
        plans = (try? state?.user?.allPlans()) ?? []
        if selectedPlanId == nil || !plans.contains(where: { $0.id == selectedPlanId }) {
            selectedPlanId = plans.first?.id
        }
        loadDays()
    }

    func select(_ id: Int64) { selectedPlanId = id; loadDays() }

    private func loadDays() {
        guard let id = selectedPlanId else { days = []; return }
        days = (try? state?.user?.planDays(id)) ?? []
    }

    var completedCount: Int { days.filter(\.isDone).count }
    var currentDay: Int { days.first(where: { !$0.isDone })?.day ?? days.count }

    func toggle(day: ReadingPlanDay) {
        guard let id = selectedPlanId else { return }
        try? state?.user?.setPlanDay(id, day: day.day, done: !day.isDone)
        loadDays()
        state?.refreshWidgets()
    }

    func openReading(_ reference: String) {
        guard let s = state else { return }
        s.goTo(Self.firstReference(reference))
    }

    func archiveSelected() {
        guard let id = selectedPlanId else { return }
        try? state?.user?.archivePlan(id)
        reload(); state?.refreshWidgets()
    }

    func deleteSelected() {
        guard let id = selectedPlanId else { return }
        try? state?.user?.deletePlan(id)
        selectedPlanId = nil
        reload(); state?.refreshWidgets()
    }

    func generate() async {
        let req = createRequest.trimmingCharacters(in: .whitespacesAndNewlines)
        guard settings.isReady, !req.isEmpty, !generating else { return }
        guard let client = settings.makeClient() else { error = ClaudeError.noAPIKey.errorDescription; return }
        generating = true; error = nil
        do {
            let plan = try await PlanGenerator.generate(request: req, client: client)
            let days = plan.days.map { NewPlanDay(reference: $0.reference, note: $0.note ?? "") }
            let id = try state?.user?.createPlan(title: plan.title,
                                                 subtitle: plan.subtitle ?? "",
                                                 source: "claude", days: days)
            createRequest = ""
            reload()
            if let id { selectedPlanId = id; loadDays() }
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
