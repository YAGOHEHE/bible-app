import Foundation

/// Estado compartido entre la app «Biblia» y la extensión de widgets.
///
/// La app lo ESCRIBE (ver `WidgetSync`) y la extensión lo LEE. El intercambio se hace por un fichero
/// JSON dentro del contenedor del App Group, así la extensión (en recinto de seguridad) no necesita
/// acceso ni a `user.sqlite` ni a la base bíblica de 229 MB.
///
/// Este fichero es Foundation puro y lo compilan AMBOS objetivos (BibliaCore y la extensión), por lo que
/// no debe depender de nada específico de la app.
public struct WidgetSharedState: Codable, Equatable {
    /// Identificador del App Group, `<equipo>.org.biblia.lector`. Lo escribe `make_app_widgets.sh` en el Info.plist
    /// de la app y de la extensión, igual que en sus *entitlements*. Con el prefijo del equipo no hace falta perfil de
    /// aprovisionamiento; con `group.…` macOS 15 pide permiso en cada arranque y la app espera a la respuesta.
    /// `nil` fuera de la app empaquetada (tests, `swift run`): entonces no se comparte nada.
    public static let appGroupID = Bundle.main.object(forInfoDictionaryKey: "BibliaAppGroup") as? String
    /// Nombre del fichero dentro del contenedor del grupo.
    public static let fileName = "widget-state.json"

    // «Continuar leyendo»: la posición actual del lector.
    public var lastBook: Int            // 1–66
    public var lastChapter: Int
    public var lastReference: String    // etiqueta legible en español, p. ej. «Juan 3»
    public var lastTranslation: String  // id de versión, p. ej. «CUV»
    public var lastSnippet: String      // primeras palabras del capítulo (vista previa)

    // Racha de lectura.
    public var streakDays: Int          // días consecutivos leyendo hasta hoy
    public var readToday: Bool
    public var last7: [Bool]            // actividad de los últimos 7 días (índice 0 = hace 6 días … 6 = hoy)
    public var totalDays: Int           // total de días distintos con lectura

    // Calendario del mes actual (para el widget de calendario de rachas).
    public var calYear: Int             // año del mes mostrado
    public var calMonth: Int            // mes 1–12
    public var monthDays: [Int]         // días del mes (1–31) con lectura

    // Plan de lectura activo (para el widget de progreso). nil si no hay plan.
    public var plan: PlanProgress?

    public var updatedAt: Date

    public struct PlanProgress: Codable, Equatable {
        public var title: String
        public var dayCurrent: Int       // día en curso (1-based)
        public var dayTotal: Int
        public var completed: Int        // días completados
        public var todayReference: String
        public var todayDone: Bool
        public init(title: String, dayCurrent: Int, dayTotal: Int, completed: Int,
                    todayReference: String, todayDone: Bool) {
            self.title = title; self.dayCurrent = dayCurrent; self.dayTotal = dayTotal
            self.completed = completed; self.todayReference = todayReference; self.todayDone = todayDone
        }
        public var fraction: Double { dayTotal > 0 ? Double(completed) / Double(dayTotal) : 0 }
    }

    public init(lastBook: Int = 43, lastChapter: Int = 3, lastReference: String = "Juan 3",
                lastTranslation: String = "RV1909", lastSnippet: String = "",
                streakDays: Int = 0, readToday: Bool = false, last7: [Bool] = Array(repeating: false, count: 7),
                totalDays: Int = 0, calYear: Int = 2026, calMonth: Int = 1, monthDays: [Int] = [],
                plan: PlanProgress? = nil, updatedAt: Date = Date()) {
        self.lastBook = lastBook
        self.lastChapter = lastChapter
        self.lastReference = lastReference
        self.lastTranslation = lastTranslation
        self.lastSnippet = lastSnippet
        self.streakDays = streakDays
        self.readToday = readToday
        self.last7 = last7
        self.totalDays = totalDays
        self.calYear = calYear
        self.calMonth = calMonth
        self.monthDays = monthDays
        self.plan = plan
        self.updatedAt = updatedAt
    }

    /// Valor por defecto cuando aún no hay datos (p. ej. recién instalada y nunca abierta).
    public static let placeholder = WidgetSharedState(
        lastReference: "Juan 3", lastSnippet: "Había un hombre de los fariseos que se llamaba Nicodemo…",
        streakDays: 0, readToday: false, last7: [false, false, false, false, false, false, false], totalDays: 0,
        calYear: 2026, calMonth: 1, monthDays: [],
        plan: PlanProgress(title: "Los Evangelios en 30 días", dayCurrent: 8, dayTotal: 30, completed: 7,
                           todayReference: "Mateo 8–9", todayDone: false))
}

public enum WidgetSharedStore {
    /// URL del fichero JSON dentro del contenedor del App Group (o `nil` si el grupo no está disponible).
    public static func fileURL() -> URL? {
        guard let group = WidgetSharedState.appGroupID else { return nil }
        return FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent(WidgetSharedState.fileName, isDirectory: false)
    }

    public static func load() -> WidgetSharedState? {
        guard let url = fileURL(), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder.widgetShared.decode(WidgetSharedState.self, from: data)
    }

    @discardableResult
    public static func save(_ state: WidgetSharedState) -> Bool {
        guard let url = fileURL() else { return false }
        guard let data = try? JSONEncoder.widgetShared.encode(state) else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}

extension JSONEncoder {
    static var widgetShared: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

extension JSONDecoder {
    static var widgetShared: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
