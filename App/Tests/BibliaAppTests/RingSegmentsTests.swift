import Testing
@testable import BibliaApp

@Suite struct RingSegmentsTests {
    @Test func oneSegmentPerDay() {
        let a = RingSegments.arcs(total: 30, done: 23)
        #expect(a.count == 30 && a.filter(\.done).count == 23)
        #expect(a[0].from == 0 && a.allSatisfy { $0.to > $0.from && $0.to <= 1 })
        #expect(zip(a, a.dropFirst()).allSatisfy { $0.to < $1.from })
    }
    @Test func longPlansUseAContinuousArc() {
        let a = RingSegments.arcs(total: 90, done: 45)
        #expect(a == [.init(from: 0, to: 1, done: false), .init(from: 0, to: 0.5, done: true)])
        #expect(RingSegments.arcs(total: 90, done: 0).count == 1)
    }
    @Test func edgeCases() {
        #expect(RingSegments.arcs(total: 0, done: 0) == [.init(from: 0, to: 1, done: false)])
        #expect(RingSegments.arcs(total: 1, done: 1) == [.init(from: 0, to: 1, done: true)])
        #expect(RingSegments.arcs(total: 5, done: 9).allSatisfy { $0.done })
    }
}
