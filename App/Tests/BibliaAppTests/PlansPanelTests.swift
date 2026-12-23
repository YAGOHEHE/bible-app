import Testing
import Foundation
import BibliaCore
@testable import BibliaApp

private func newUser() throws -> UserStore {
    try UserStore(path: NSTemporaryDirectory() + "pp-\(UUID().uuidString).sqlite")
}

/// AppState sin arrancar (`load == .loading`, así no toca los widgets) con una base temporal.
@MainActor private func newState() throws -> AppState {
    let state = AppState(defaults: UserDefaults(suiteName: "pp-\(UUID().uuidString)")!)
    state.user = try newUser()
    return state
}

private func createPlan(_ user: UserStore, days: Int, title: String = "P") throws -> Int64 {
    try user.createPlan(title: title, subtitle: "",
                        days: (1...days).map { NewPlanDay(reference: "Juan \($0)") })
}

private struct Fallo: LocalizedError { var errorDescription: String? { "sin conexión" } }

/// Transporte falso: emite `deltas` y después termina, falla o se queda esperando.
private func fake(_ deltas: [String], failing: Bool = false, hanging: Bool = false) -> ChatModel.Transport {
    { _, _ in
        AsyncThrowingStream { c in
            deltas.forEach { c.yield($0) }
            if !hanging { c.finish(throwing: failing ? Fallo() : nil) }
        }
    }
}

@Suite struct PlanLogicTests {

    @Test func diaEnCursoEsElPrimeroSinLeer() throws {
        let u = try newUser()
        let id = try createPlan(u, days: 4)
        try u.setPlanDay(id, day: 1, done: true)
        try u.setPlanDay(id, day: 3, done: true)
        let days = try u.planDays(id)
        #expect(PlanLogic.currentDay(days) == 2)
        #expect(!PlanLogic.isComplete(days))
        #expect(PlanLogic.listedDays(days).map(\.day) == [1, 3, 4])
        #expect(PlanLogic.anchorDay(days) == 1)
    }

    @Test func sinNadaLeidoLaListaEmpiezaPorElDia2() throws {
        let u = try newUser()
        let days = try u.planDays(createPlan(u, days: 3))
        #expect(PlanLogic.listedDays(days).map(\.day) == [2, 3])
        #expect(PlanLogic.anchorDay(days) == 2)
    }

    @Test func planCompletoListaTodoYNoHayDiaEnCurso() throws {
        let u = try newUser()
        let id = try createPlan(u, days: 2)
        try u.setPlanDay(id, day: 1, done: true)
        try u.setPlanDay(id, day: 2, done: true)
        let days = try u.planDays(id)
        #expect(PlanLogic.currentDay(days) == nil)
        #expect(PlanLogic.isComplete(days))
        #expect(PlanLogic.listedDays(days).map(\.day) == [1, 2])
        #expect(PlanLogic.anchorDay(days) == 2)
        #expect(!PlanLogic.isComplete([]))
    }

    @Test func resumenSaleDeLaBase() throws {
        let u = try newUser()
        let id = try createPlan(u, days: 4)
        try u.setPlanDay(id, day: 1, done: true)
        var s = try #require(PlanLogic.summaries(u.allPlans(), store: u).first)
        #expect(s.done == 1 && s.total == 4)
        #expect(s.fraction == 0.25)
        #expect(s.progressText == "Día 2 de 4")
        for d in 2...4 { try u.setPlanDay(id, day: d, done: true) }
        s = try #require(PlanLogic.summaries(u.allPlans(), store: u).first)
        #expect(s.progressText == "Completado")
    }
}

@Suite @MainActor struct PlansModelTests {

    @Test func marcarArchivarYEliminar() throws {
        let state = try newState()
        let user = try #require(state.user)
        let a = try createPlan(user, days: 2, title: "A")
        let b = try createPlan(user, days: 2, title: "B")
        let model = PlansModel(state: state, isReady: { false }, makeGenerator: { nil })
        model.select(a)
        model.toggle(day: model.days[0])
        #expect(model.summaries.first { $0.id == a }?.done == 1)
        model.archive(a)
        #expect(model.plans.map(\.id) == [b])
        #expect(model.selectedPlanId == b)
        model.delete(b)
        #expect(model.plans.isEmpty)
        #expect(model.selectedPlanId == nil)
        #expect(model.days.isEmpty)
    }

    @Test func generarGuardaElPlanYLoAbre() async throws {
        let state = try newState()   // el modelo no retiene el estado: se conserva vivo aquí
        let model = PlansModel(state: state, isReady: { true }, makeGenerator: {
            { _ in GeneratedPlan(title: "Esperanza", subtitle: nil, days: [.init(reference: "Romanos 5", note: nil)]) }
        })
        model.createRequest = "esperanza"
        await model.generate()
        #expect(model.selectedPlan?.title == "Esperanza")
        #expect(model.screen == .active)
        #expect(model.createRequest.isEmpty)
        #expect(!model.generating)
    }

    @Test func errorAlGenerarConservaElTexto() async throws {
        let state = try newState()
        let model = PlansModel(state: state, isReady: { true }, makeGenerator: { { _ in throw Fallo() } })
        model.createRequest = "los Salmos"
        await model.generate()
        #expect(model.error == "sin conexión")
        #expect(model.createRequest == "los Salmos")
        #expect(model.screen == .create)
        #expect(!model.generating)
    }
}

@Suite struct InterpretationGuideTests {
    @Test func elPasajeAbiertoVaDetrasDelMetodo() {
        let method = InterpretationGuide.chat(openPassage: nil)
        #expect(method.contains("histórico-gramático-literal"))
        #expect(!method.contains("El lector tiene abierto"))
        #expect(InterpretationGuide.chat(openPassage: "Juan capítulo 3 (versión KJV)")
                == method + "\n\nEl lector tiene abierto ahora: Juan capítulo 3 (versión KJV).")
    }

    @Test func lasNotasDelPlanSiguenElMetodo() {
        #expect(PlanGenerator.system(bookNamesHint: "").contains(InterpretationGuide.planNote))
    }
}

@Suite struct ChatLogicTests {

    @Test func sugerenciasDelCapituloAbierto() {
        let s = ChatLogic.suggestions(book: "Juan", chapter: 3)
        #expect(s.count == 3)
        #expect(s[0] == "Resume Juan 3 en tres ideas")
        #expect(s.allSatisfy { $0.contains("Juan 3") })
    }

    @Test func titulosMarkdownSalenEnNegrita() {
        let a = ChatLogic.markdown("## El **nuevo** nacimiento\n\nTexto #1\n- punto")
        #expect(String(a.characters) == "El nuevo nacimiento\n\nTexto #1\n- punto")
        #expect(a.runs.first?.inlinePresentationIntent == .stronglyEmphasized)
    }

    @Test func markdownEnLineaConservaParrafos() {
        let a = ChatLogic.markdown("Uno **fuerte** y [enlace](https://example.org)\n\nDos")
        #expect(String(a.characters) == "Uno fuerte y enlace\n\nDos")
        #expect(a.runs.allSatisfy { $0.link == nil })
    }

    @Test func soloSeEnlazanLasCitas() {
        let counts = ReferenceParser.books.map { _ in 28 }
        let a = ChatLogic.markdown("Lee **Romanos 5:8**, 10 y [Juan 3:16](https://example.org)", chapterCounts: counts)
        let links = a.runs.compactMap { run in run.link.map { "\(String(a[run.range].characters)) \($0)" } }
        #expect(links == ["Romanos 5:8 passage://45/5/8/8", "10 passage://45/5/10/10", "Juan 3:16 passage://43/3/16/16"])
    }
}

@Suite @MainActor struct ChatModelTests {

    @Test func sinTransporteAvisaSinNombrarLaClave() {
        let m = ChatModel(state: nil, isReady: { true }, makeTransport: { nil })
        #expect(m.send("pregunta") == nil)
        #expect(m.error == "Claude no está configurado. Revisa Ajustes → Claude.")
    }

    private func model(_ next: @escaping () -> ChatModel.Transport) -> ChatModel {
        ChatModel(state: nil, isReady: { true }, makeTransport: { next() })
    }

    @Test func laPreguntaLlevaElMetodoDeInterpretacion() async {
        var system = ""
        let m = ChatModel(state: nil, isReady: { true }, makeTransport: { { system = $0; return fake(["ok"])($0, $1) } })
        await m.send("pregunta")?.value
        #expect(system == InterpretationGuide.chat(openPassage: nil))
    }

    @Test func reintentarNoDuplicaLaPregunta() async {
        var calls = 0
        let m = model { calls += 1; return calls == 1 ? fake(["a medias"], failing: true) : fake(["completa"]) }
        m.input = "¿Quién era Nicodemo?"
        await m.send()?.value
        #expect(m.error == "sin conexión")
        #expect(m.canRetry)
        await m.retry()?.value
        #expect(m.error == nil)
        #expect(m.turns.map(\.text) == ["¿Quién era Nicodemo?", "completa"])
    }

    @Test func pararConservaLoRecibidoSinError() async {
        let m = model { fake(["Hola ", "mundo"], hanging: true) }
        let task = m.send("pregunta")
        while m.turns.last?.text != "Hola mundo" { await Task.yield() }
        #expect(m.isSending)
        m.stop()
        await task?.value
        #expect(!m.isSending)
        #expect(m.error == nil)
        #expect(m.turns.last?.text == "Hola mundo")
        #expect(m.turns.last?.isStreaming == false)
    }

    @Test func pararAntesDeRecibirNoDejaRespuestaVacia() async {
        let m = model { fake([], hanging: true) }
        let task = m.send("pregunta")
        m.stop()
        await task?.value
        #expect(m.turns.map(\.text) == ["pregunta"])
        #expect(m.error == nil)
    }

    @Test func sugerenciaNoBorraLoEscritoYSoloHayUnEnvio() async {
        let m = model { fake(["ok"]) }
        m.input = "borrador"
        let task = m.send("sugerencia")
        #expect(m.send("otra") == nil)
        await task?.value
        #expect(m.input == "borrador")
        #expect(m.turns.count == 2)
    }
}
