import Foundation

/// Cintas del calendario de rachas: los días seguidos de una misma semana se dibujan unidos.
/// Foundation puro: lo compilan BibliaCore y la extensión de widgets.
public enum StreakBands {
    public struct Cell: Equatable {
        public var day: Int
        public var column: Int          // 0 = lunes … 6 = domingo
        public var read: Bool
        public var current: Bool        // pertenece a la racha en curso
        public var startsBand: Bool     // extremo redondeado a la izquierda
        public var endsBand: Bool       // extremo redondeado a la derecha
        public var future: Bool
    }
    public struct Month: Equatable {
        public var leading: Int         // huecos antes del día 1
        public var cells: [Cell]
        public var weeks: Int { (leading + cells.count + 6) / 7 }
    }

    /// `today` = día del mes de hoy (nil si el mes mostrado no es el actual).
    public static func month(year: Int, month: Int, readDays: [Int], streakDays: Int, readToday: Bool,
                             today: Int?, calendar: Calendar = .current) -> Month {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = calendar.timeZone
        guard let first = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let count = cal.range(of: .day, in: .month, for: first)?.count else { return Month(leading: 0, cells: []) }
        let leading = (cal.component(.weekday, from: first) + 5) % 7
        let read = Set(readDays)
        var run = Set<Int>()
        if let today, streakDays > 0 {
            let last = readToday ? today : today - 1
            run = Set((last - streakDays + 1)...last).intersection(read)
        }
        let cells = (1...count).map { d -> Cell in
            let col = (leading + d - 1) % 7, r = read.contains(d)
            return Cell(day: d, column: col, read: r, current: run.contains(d),
                        startsBand: r && (col == 0 || !read.contains(d - 1)),
                        endsBand: r && (col == 6 || !read.contains(d + 1)),
                        future: today.map { d > $0 } ?? false)
        }
        return Month(leading: leading, cells: cells)
    }
}

extension WidgetSharedState {
    /// El fichero solo se reescribe al usar la app. Esta copia lo pone al día para `now`: tras la medianoche hoy cuenta
    /// como no leído, y si se saltó un día entero la racha es 0. Sin esto el widget diría «Hoy ya has leído» para siempre.
    public func asOf(_ now: Date, calendar: Calendar = .current) -> WidgetSharedState {
        let from = calendar.startOfDay(for: updatedAt), to = calendar.startOfDay(for: now)
        let elapsed = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        guard elapsed > 0 else { return self }
        var s = self
        if elapsed > 1 || !readToday { s.streakDays = 0 }
        s.readToday = false
        s.last7 = Array((last7 + Array(repeating: false, count: min(elapsed, 7))).suffix(7))
        let c = calendar.dateComponents([.year, .month], from: now)
        if let y = c.year, let m = c.month, y != calYear || m != calMonth {
            s.calYear = y; s.calMonth = m; s.monthDays = []
        }
        return s
    }
}
