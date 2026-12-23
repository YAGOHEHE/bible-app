import Testing
@testable import BibliaCore

@Suite struct ChapterSwipeTests {
    /// Un gesto entero; devuelve lo que decide al soltar.
    private func gesture(_ moves: [(Double, Double)], end: ChapterSwipe.Phase = .ended) -> ChapterSwipe.Direction? {
        var s = ChapterSwipe()
        var out = s.handle(.began, dx: 0, dy: 0)
        for (dx, dy) in moves { out = out ?? s.handle(.changed, dx: dx, dy: dy) }
        return out ?? s.handle(end, dx: 0, dy: 0)
    }

    @Test func fingersLeftGoNextAndRightGoBack() {
        #expect(gesture(Array(repeating: (-20, 1), count: 5)) == .next)
        #expect(gesture(Array(repeating: (20, -1), count: 5)) == .previous)
    }

    @Test func shortVerticalAndDiagonalGesturesDoNothing() {
        #expect(gesture([(-20, 0), (-30, 0)]) == nil)
        #expect(gesture(Array(repeating: (0, -40), count: 10)) == nil)
        #expect(gesture(Array(repeating: (-30, -20), count: 10)) == nil)
    }

    @Test func aGestureThatStartsVerticalNeverTurnsPages() {
        #expect(gesture([(0, -12)] + Array(repeating: (-40, 0), count: 10)) == nil)
    }

    @Test func goingBackOrCancellingUndoesIt() {
        #expect(gesture([(-60, 0), (-60, 0), (90, 0)]) == nil)
        #expect(gesture([(-60, 0), (-60, 0)], end: .cancelled) == nil)
    }

    @Test func progressFollowsTheFingersAndResets() {
        var s = ChapterSwipe()
        #expect(s.progress == 0 && s.direction == nil)
        _ = s.handle(.began, dx: 0, dy: 0)
        _ = s.handle(.changed, dx: 40, dy: 0)
        #expect(s.progress == 0.5 && s.direction == .previous)
        _ = s.handle(.changed, dx: 200, dy: 0)
        #expect(s.progress == 1)
        #expect(s.handle(.ended, dx: 0, dy: 0) == .previous)
        #expect(s == ChapterSwipe())
        // Un evento suelto sin principio no hace nada.
        #expect(s.handle(.changed, dx: -300, dy: 0) == nil && s.direction == nil)
    }
}
