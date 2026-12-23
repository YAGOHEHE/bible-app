import Testing
import Foundation
@testable import BibliaCore

private let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date { utc.date(from: DateComponents(year: y, month: m, day: d, hour: h))! }

@Suite struct StreakBandsTests {
    private let read = [1, 2, 3, 5, 6, 7, 9, 10, 12, 13, 14, 15, 16, 17, 19, 20, 21, 22, 23]
    private func dec(streak: Int = 5, readToday: Bool = true, today: Int? = 23) -> StreakBands.Month {
        StreakBands.month(year: 2026, month: 12, readDays: read, streakDays: streak, readToday: readToday, today: today, calendar: utc)
    }

    @Test func monthStartsOnItsWeekday() {
        let m = dec()
        #expect(m.leading == 1 && m.cells.count == 31 && m.weeks == 5)      // 1 dic 2026 = martes
        #expect(StreakBands.month(year: 2026, month: 2, readDays: [], streakDays: 0, readToday: false, today: nil, calendar: utc).leading == 6)
    }

    @Test func bandsBreakOnGapsAndSundays() {
        let c = Dictionary(uniqueKeysWithValues: dec().cells.map { ($0.day, $0) })
        #expect(c[1]!.startsBand && !c[1]!.endsBand && c[3]!.endsBand)
        #expect(!c[4]!.read && !c[4]!.startsBand && !c[4]!.endsBand)
        #expect(c[6]!.endsBand && c[7]!.startsBand && c[7]!.endsBand)       // domingo corta la cinta; el 7 queda solo
    }

    @Test func onlyTheCurrentRunIsMarked() {
        #expect(dec().cells.filter(\.current).map(\.day) == [19, 20, 21, 22, 23])
        #expect(dec(streak: 4, readToday: false, today: 24).cells.filter(\.current).map(\.day) == [20, 21, 22, 23])
        #expect(dec(streak: 0).cells.allSatisfy { !$0.current })
        // racha que viene del mes anterior: no se sale del mes
        let jan = StreakBands.month(year: 2027, month: 1, readDays: [1, 2], streakDays: 9, readToday: true, today: 2, calendar: utc)
        #expect(jan.cells.filter(\.current).map(\.day) == [1, 2])
        #expect(dec().cells.filter(\.future).map(\.day) == Array(24...31))
    }
}

@Suite struct WidgetStateAgingTests {
    private func state(_ readToday: Bool = true) -> WidgetSharedState {
        WidgetSharedState(streakDays: 5, readToday: readToday, last7: [true, false, true, true, true, true, readToday],
                          totalDays: 64, calYear: 2026, calMonth: 12, monthDays: [21, 22, 23], updatedAt: date(2026, 12, 23))
    }

    @Test func sameDayIsUntouched() { #expect(state().asOf(date(2026, 12, 23, 23), calendar: utc) == state()) }

    @Test func nextDayKeepsStreakButAsksToRead() {
        let s = state().asOf(date(2026, 12, 24, 0), calendar: utc)
        #expect(s.streakDays == 5 && !s.readToday && s.totalDays == 64)
        #expect(s.last7 == [false, true, true, true, true, true, false])
        #expect(s.monthDays == [21, 22, 23])
    }

    @Test func skippingADayBreaksTheStreak() {
        #expect(state().asOf(date(2026, 12, 25), calendar: utc).streakDays == 0)
        #expect(state(false).asOf(date(2026, 12, 24), calendar: utc).streakDays == 0)
        #expect(state().asOf(date(2027, 1, 20), calendar: utc).last7 == Array(repeating: false, count: 7))
    }

    @Test func newMonthStartsEmpty() {
        let s = state().asOf(date(2027, 1, 1), calendar: utc)
        #expect(s.calYear == 2027 && s.calMonth == 1 && s.monthDays.isEmpty)
    }
}
