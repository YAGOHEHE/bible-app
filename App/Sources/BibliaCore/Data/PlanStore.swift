import Foundation
import GRDB

public struct ReadingPlan: Codable, FetchableRecord, Identifiable, Hashable {
    public var id: Int64
    public var title: String
    public var subtitle: String
    public var source: String
    public var createdAt: Double
    public var startedAt: Double?
    public var archived: Bool

    public enum CodingKeys: String, CodingKey {
        case id, title, subtitle, source, archived
        case createdAt = "created_at"
        case startedAt = "started_at"
    }
}

public struct ReadingPlanDay: Codable, FetchableRecord, Hashable {
    public var planId: Int64
    public var day: Int
    public var reference: String
    public var note: String
    public var doneAt: Double?

    public var isDone: Bool { doneAt != nil }

    public enum CodingKeys: String, CodingKey {
        case day, reference, note
        case planId = "plan_id"
        case doneAt = "done_at"
    }
}

/// Un día recién creado de un plan (sin aún estar en la BD).
public struct NewPlanDay {
    public var reference: String
    public var note: String
    public init(reference: String, note: String = "") { self.reference = reference; self.note = note }
}

extension UserStore {
    /// Crea un plan con sus días y lo marca como empezado hoy. Devuelve el id.
    @discardableResult
    public func createPlan(title: String, subtitle: String, source: String = "claude",
                           days: [NewPlanDay], at: Date = Date()) throws -> Int64 {
        try queue.write { db in
            try db.execute(sql: """
                INSERT INTO reading_plans(title, subtitle, source, created_at, started_at, archived)
                VALUES (?,?,?,?,?,0)
                """, arguments: [title, subtitle, source, at.timeIntervalSince1970, at.timeIntervalSince1970])
            let planId = db.lastInsertedRowID
            for (i, d) in days.enumerated() {
                try db.execute(sql: """
                    INSERT INTO reading_plan_days(plan_id, day, reference, note, done_at)
                    VALUES (?,?,?,?,NULL)
                    """, arguments: [planId, i + 1, d.reference, d.note])
            }
            return planId
        }
    }

    /// Plan activo: el más reciente no archivado.
    public func activePlan() throws -> ReadingPlan? {
        try queue.read { db in
            try ReadingPlan.fetchOne(db, sql:
                "SELECT * FROM reading_plans WHERE archived = 0 ORDER BY started_at DESC, id DESC LIMIT 1")
        }
    }

    public func allPlans(includeArchived: Bool = false) throws -> [ReadingPlan] {
        try queue.read { db in
            let sql = includeArchived
                ? "SELECT * FROM reading_plans ORDER BY archived ASC, started_at DESC, id DESC"
                : "SELECT * FROM reading_plans WHERE archived = 0 ORDER BY started_at DESC, id DESC"
            return try ReadingPlan.fetchAll(db, sql: sql)
        }
    }

    public func planDays(_ planId: Int64) throws -> [ReadingPlanDay] {
        try queue.read { db in
            try ReadingPlanDay.fetchAll(db, sql:
                "SELECT * FROM reading_plan_days WHERE plan_id = ? ORDER BY day", arguments: [planId])
        }
    }

    public func setPlanDay(_ planId: Int64, day: Int, done: Bool, at: Date = Date()) throws {
        try queue.write { db in
            try db.execute(sql: "UPDATE reading_plan_days SET done_at = ? WHERE plan_id = ? AND day = ?",
                           arguments: [done ? at.timeIntervalSince1970 : nil, planId, day])
        }
    }

    public func archivePlan(_ planId: Int64, archived: Bool = true) throws {
        try queue.write { db in
            try db.execute(sql: "UPDATE reading_plans SET archived = ? WHERE id = ?",
                           arguments: [archived ? 1 : 0, planId])
        }
    }

    public func deletePlan(_ planId: Int64) throws {
        try queue.write { db in
            try db.execute(sql: "DELETE FROM reading_plan_days WHERE plan_id = ?", arguments: [planId])
            try db.execute(sql: "DELETE FROM reading_plans WHERE id = ?", arguments: [planId])
        }
    }

    /// (completados, total) de un plan.
    public func planProgress(_ planId: Int64) throws -> (done: Int, total: Int) {
        try queue.read { db in
            let total = try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM reading_plan_days WHERE plan_id = ?",
                                         arguments: [planId]) ?? 0
            let done = try Int.fetchOne(db, sql:
                "SELECT COUNT(*) FROM reading_plan_days WHERE plan_id = ? AND done_at IS NOT NULL",
                arguments: [planId]) ?? 0
            return (done, total)
        }
    }

    /// Progreso del plan activo en el formato que consume el widget (o nil si no hay plan).
    public func activePlanWidgetProgress() throws -> WidgetSharedState.PlanProgress? {
        guard let plan = try activePlan() else { return nil }
        let days = try planDays(plan.id)
        guard !days.isEmpty else { return nil }
        let completed = days.filter { $0.isDone }.count
        // «Día en curso» = primer día no completado (o el último si todos hechos).
        let current = days.first(where: { !$0.isDone })?.day ?? days.count
        let today = days.first(where: { $0.day == current }) ?? days[0]
        return WidgetSharedState.PlanProgress(
            title: plan.title,
            dayCurrent: current,
            dayTotal: days.count,
            completed: completed,
            todayReference: today.reference,
            todayDone: today.isDone)
    }
}
