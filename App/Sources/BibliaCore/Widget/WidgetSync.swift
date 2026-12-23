import Foundation

/// Calcula el `WidgetSharedState` a partir del historial de lectura y la posición actual, y lo guarda en el
/// contenedor del App Group. Foundation puro: NO importa WidgetKit (BibliaCore se despliega en 10.13, donde
/// WidgetKit no existe). La app moderna recarga las *timelines* por su cuenta tras llamar aquí.
public enum WidgetSync {

    /// Cola en serie para el fichero compartido: abrirlo puede quedarse esperando a macOS y no debe frenar la app.
    private static let queue = DispatchQueue(label: "org.biblia.lector.widget-sync", qos: .utility)

    /// Guarda el estado en segundo plano y llama a `onChange` (fuera del hilo principal) solo si cambió algo más que la hora.
    public static func publish(_ state: WidgetSharedState, onChange: @escaping @Sendable () -> Void) {
        queue.async {
            if let prev = WidgetSharedStore.load(), prev.equalsIgnoringTimestamp(state) { return }
            if WidgetSharedStore.save(state) { onChange() }
        }
    }

    /// Construye el estado compartido (no lo guarda).
    public static func makeState(user: UserStore?,
                              translationId: String,
                              book: Int,
                              chapter: Int,
                              referenceLabel: String,
                              snippet: String,
                              plan: WidgetSharedState.PlanProgress? = nil,
                              now: Date = Date(),
                              calendar: Calendar = .current) -> WidgetSharedState {
        let history = (try? user?.recentHistory(limit: 600)) ?? []
        let (streak, readToday, last7, total) = streakInfo(history: history, now: now, calendar: calendar)

        // Días del mes actual con lectura.
        let comps = calendar.dateComponents([.year, .month], from: now)
        let monthDays: [Int] = Set(history
            .map { Date(timeIntervalSince1970: $0.at) }
            .filter { calendar.dateComponents([.year, .month], from: $0) == comps }
            .map { calendar.component(.day, from: $0) })
            .sorted()

        // El llamador (la app) calcula el progreso del plan activo en cada sync; nil = sin plan activo.
        let planState = plan

        return WidgetSharedState(
            lastBook: book,
            lastChapter: chapter,
            lastReference: referenceLabel,
            lastTranslation: translationId,
            lastSnippet: String(snippet.prefix(160)),
            streakDays: streak,
            readToday: readToday,
            last7: last7,
            totalDays: total,
            calYear: comps.year ?? 2026,
            calMonth: comps.month ?? 1,
            monthDays: monthDays,
            plan: planState,
            updatedAt: now)
    }

    /// Racha de días consecutivos (hasta hoy o ayer), si se leyó hoy, actividad de los últimos 7 días y total de días.
    static func streakInfo(history: [HistoryEntry], now: Date, calendar: Calendar)
        -> (streak: Int, readToday: Bool, last7: [Bool], total: Int) {
        // Conjunto de días (medianoche local) con alguna lectura.
        let days: Set<Date> = Set(history.map { calendar.startOfDay(for: Date(timeIntervalSince1970: $0.at)) })
        let today = calendar.startOfDay(for: now)

        func dayOffset(_ n: Int) -> Date { calendar.date(byAdding: .day, value: -n, to: today) ?? today }

        let readToday = days.contains(today)

        // La racha cuenta hacia atrás desde hoy; si hoy aún no se ha leído, se permite empezar en ayer.
        var streak = 0
        var cursor = readToday ? today : dayOffset(1)
        if days.contains(cursor) {
            while days.contains(cursor) {
                streak += 1
                cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
            }
        }

        // Últimos 7 días: índice 0 = hace 6 días, índice 6 = hoy.
        let last7 = (0..<7).map { i in days.contains(dayOffset(6 - i)) }

        return (streak, readToday, last7, days.count)
    }
}

extension WidgetSharedState {
    /// Igualdad ignorando `updatedAt`.
    func equalsIgnoringTimestamp(_ other: WidgetSharedState) -> Bool {
        var a = self; var b = other
        a.updatedAt = .distantPast; b.updatedAt = .distantPast
        return a == b
    }
}
