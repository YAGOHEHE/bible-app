import Testing
import Foundation
@testable import BibliaCore

// Calendario UTC fijo para que los tests no dependan de la zona horaria del runner.
private var utc: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}

private func day(_ y: Int, _ m: Int, _ d: Int, cal: Calendar = utc) -> Date {
    cal.date(from: DateComponents(timeZone: cal.timeZone, year: y, month: m, day: d, hour: 12))!
}

private func hist(_ dates: [Date], translation: String = "RV1909") -> [HistoryEntry] {
    dates.enumerated().map { i, d in
        HistoryEntry(id: Int64(i + 1), translationId: translation, book: 43, chapter: 3, verse: 16,
                     kind: "page", at: d.timeIntervalSince1970)
    }
}

private func newUser() throws -> UserStore {
    try UserStore(path: NSTemporaryDirectory() + "wp-\(UUID().uuidString).sqlite")
}

// MARK: - Racha / calendario (WidgetSync.streakInfo)

@Suite struct WidgetStreakTests {

    @Test func rachaConsecutivaHastaHoy() {
        let now = day(2026, 12, 23)
        let h = hist([day(2026, 12, 23), day(2026, 12, 22), day(2026, 12, 21),
                      day(2026, 12, 18)])   // hueco el 19 y 20 → corta la racha
        let r = WidgetSync.streakInfo(history: h, now: now, calendar: utc)
        #expect(r.streak == 3)
        #expect(r.readToday == true)
        #expect(r.total == 4)
    }

    @Test func rachaPermiteEmpezarAyerSiHoyNoSeLeyo() {
        let now = day(2026, 12, 23)
        let h = hist([day(2026, 12, 22), day(2026, 12, 21)])
        let r = WidgetSync.streakInfo(history: h, now: now, calendar: utc)
        #expect(r.readToday == false)
        #expect(r.streak == 2)   // hoy sin leer, pero ayer y anteayer sí
    }

    @Test func sinLecturaRecienteRachaCero() {
        let now = day(2026, 12, 23)
        let h = hist([day(2026, 12, 20)])   // hace 3 días → ni hoy ni ayer
        let r = WidgetSync.streakInfo(history: h, now: now, calendar: utc)
        #expect(r.streak == 0)
        #expect(r.readToday == false)
    }

    @Test func variasLecturasElMismoDiaCuentanComoUno() {
        let now = day(2026, 12, 23)
        let h = hist([day(2026, 12, 23), day(2026, 12, 23, cal: utc).addingTimeInterval(3600), day(2026, 12, 22)])
        let r = WidgetSync.streakInfo(history: h, now: now, calendar: utc)
        #expect(r.streak == 2)
        #expect(r.total == 2)   // dos lecturas el 23 = un día
    }

    @Test func last7AlineadoHoyAlFinal() {
        let now = day(2026, 12, 23)
        // Leído hoy (23) y hace 6 días (17); nada en medio.
        let h = hist([day(2026, 12, 23), day(2026, 12, 17)])
        let r = WidgetSync.streakInfo(history: h, now: now, calendar: utc)
        #expect(r.last7.count == 7)
        #expect(r.last7[6] == true)    // hoy
        #expect(r.last7[0] == true)    // hace 6 días
        #expect(r.last7[1] == false)   // hace 5 días
        #expect(r.last7[5] == false)   // ayer
    }
}

// MARK: - Almacén de planes (PlanStore)

@Suite struct PlanStoreTests {

    @Test func crearYLeerPlanConDias() throws {
        let u = try newUser()
        let id = try u.createPlan(title: "Los Evangelios en 3 días", subtitle: "Prueba",
                                  days: [NewPlanDay(reference: "Mateo 1–2"),
                                         NewPlanDay(reference: "Marcos 1"),
                                         NewPlanDay(reference: "Lucas 1")])
        let days = try u.planDays(id)
        #expect(days.count == 3)
        #expect(days[0].day == 1)
        #expect(days[0].reference == "Mateo 1–2")
        #expect(days.allSatisfy { !$0.isDone })

        let prog = try u.planProgress(id)
        #expect(prog == (done: 0, total: 3))
    }

    @Test func marcarDiaActualizaProgreso() throws {
        let u = try newUser()
        let id = try u.createPlan(title: "P", subtitle: "",
                                  days: [NewPlanDay(reference: "A"), NewPlanDay(reference: "B")])
        try u.setPlanDay(id, day: 1, done: true)
        var prog = try u.planProgress(id)
        #expect(prog == (done: 1, total: 2))

        try u.setPlanDay(id, day: 1, done: false)
        prog = try u.planProgress(id)
        #expect(prog.done == 0)
    }

    @Test func planActivoEsElMasRecienteNoArchivado() throws {
        let u = try newUser()
        let a = try u.createPlan(title: "Viejo", subtitle: "", days: [NewPlanDay(reference: "X")],
                                 at: Date(timeIntervalSince1970: 1000))
        let b = try u.createPlan(title: "Nuevo", subtitle: "", days: [NewPlanDay(reference: "Y")],
                                 at: Date(timeIntervalSince1970: 2000))
        #expect(try u.activePlan()?.id == b)

        try u.archivePlan(b)
        #expect(try u.activePlan()?.id == a)
        #expect(try u.allPlans().count == 1)
        #expect(try u.allPlans(includeArchived: true).count == 2)
    }

    @Test func borrarPlanEliminaSusDias() throws {
        let u = try newUser()
        let id = try u.createPlan(title: "P", subtitle: "", days: [NewPlanDay(reference: "A")])
        try u.deletePlan(id)
        #expect(try u.allPlans(includeArchived: true).isEmpty)
        #expect(try u.planDays(id).isEmpty)
    }

    @Test func progresoWidgetApuntaAlPrimerDiaNoCompletado() throws {
        let u = try newUser()
        let id = try u.createPlan(title: "Evangelios", subtitle: "",
                                  days: [NewPlanDay(reference: "Mateo 1"),
                                         NewPlanDay(reference: "Mateo 2"),
                                         NewPlanDay(reference: "Mateo 3")])
        try u.setPlanDay(id, day: 1, done: true)
        let p = try #require(try u.activePlanWidgetProgress())
        #expect(p.title == "Evangelios")
        #expect(p.completed == 1)
        #expect(p.dayCurrent == 2)              // primer día no hecho
        #expect(p.dayTotal == 3)
        #expect(p.todayReference == "Mateo 2")
        #expect(p.todayDone == false)
    }

    @Test func progresoWidgetNilSinPlan() throws {
        let u = try newUser()
        #expect(try u.activePlanWidgetProgress() == nil)
    }
}

// MARK: - Estado compartido con los widgets

@Suite struct WidgetStateTests {
    @Test func makeStateSummarisesTheHistory() throws {
        let user = try UserStore(path: NSTemporaryDirectory() + "ws-\(UUID().uuidString).sqlite")
        let now = Date()
        try user.addHistory(translationId: "RV1909", ref: BibleRef(book: 43, chapter: 3, verseFrom: nil, verseTo: nil), kind: "jump")
        let s = WidgetSync.makeState(user: user, translationId: "RV1909", book: 43, chapter: 3,
                                     referenceLabel: "Juan 3", snippet: String(repeating: "a", count: 500), now: now)
        #expect(s.lastReference == "Juan 3" && s.lastTranslation == "RV1909")
        #expect(s.readToday && s.streakDays == 1 && s.totalDays == 1)
        #expect(s.monthDays == [Calendar.current.component(.day, from: now)])
        #expect(s.lastSnippet.count == 160 && s.plan == nil)
    }

    /// Fuera de la app empaquetada no hay App Group: los tests nunca tocan los datos de los widgets instalados.
    @Test func nothingIsSharedOutsideThePackagedApp() {
        #expect(WidgetSharedState.appGroupID == nil)
        #expect(WidgetSharedStore.fileURL() == nil)
    }
}
