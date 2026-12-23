import SwiftUI

/// Geometría del anillo de un plan: un segmento por día mientras quepan; si no, un arco continuo.
/// SwiftUI puro y sin dependencias del tema: lo compilan la app y la extensión de widgets (ver `project.yml`).
enum RingSegments {
    /// Con más días los huecos se comerían los segmentos.
    static let maxSegments = 45
    static let gapFraction = 0.26

    struct Arc: Equatable { var from: Double; var to: Double; var done: Bool }

    /// Arcos en fracción de vuelta (0 = arriba, sentido horario).
    static func arcs(total: Int, done: Int) -> [Arc] {
        guard total > 0 else { return [Arc(from: 0, to: 1, done: false)] }
        let done = min(max(done, 0), total)
        guard total <= maxSegments else {
            let f = Double(done) / Double(total)
            var out = [Arc(from: 0, to: 1, done: false)]           // carril completo debajo
            if f > 0 { out.append(Arc(from: 0, to: f, done: true)) }
            return out
        }
        let step = 1 / Double(total), gap = total == 1 ? 0 : step * gapFraction
        return (0..<total).map { Arc(from: Double($0) * step, to: Double($0 + 1) * step - gap, done: $0 < done) }
    }
}

/// Anillo segmentado. `lineWidth` es proporcional al tamaño (9 %), como en el diseño.
struct SegmentedRing: View {
    let total: Int
    let done: Int
    let fill: Color
    let track: Color

    var body: some View {
        GeometryReader { g in
            let size = min(g.size.width, g.size.height), w = size * 0.09
            ZStack {
                ForEach(Array(RingSegments.arcs(total: total, done: done).enumerated()), id: \.offset) { _, a in
                    Circle().inset(by: w / 2)
                        .trim(from: a.from, to: a.to)
                        .stroke(a.done ? fill : track, style: StrokeStyle(lineWidth: w, lineCap: .butt))
                }
            }
            .rotationEffect(.degrees(-90))
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}
