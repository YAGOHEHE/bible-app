import Foundation

/// Deslizar en horizontal con dos dedos para cambiar de capítulo. Lógica pura: recibe el movimiento de los dedos
/// (`dx` positivo = hacia la derecha) y decide al levantarlos, así que volver atrás a mitad del gesto lo anula.
public struct ChapterSwipe: Equatable {
    public enum Direction: Equatable { case previous, next }
    public enum Phase { case began, changed, ended, cancelled }
    private enum Axis { case undecided, horizontal, vertical }

    /// Puntos que hay que deslizar para cambiar.
    public static let threshold = 80.0
    /// Puntos antes de decidir si el gesto es horizontal o es leer hacia abajo.
    static let decision = 10.0

    private var axis = Axis.vertical
    private var x = 0.0
    private var y = 0.0

    public init() {}

    /// Capítulo hacia el que va el gesto en curso; `nil` si no es horizontal.
    public var direction: Direction? {
        axis == .horizontal && x != 0 ? (x < 0 ? .next : .previous) : nil
    }

    /// De 0 a 1; con 1, al soltar se cambia de capítulo.
    public var progress: Double { axis == .horizontal ? min(abs(x) / Self.threshold, 1) : 0 }

    /// Devuelve la dirección cuando el gesto termina y toca cambiar.
    public mutating func handle(_ phase: Phase, dx: Double, dy: Double) -> Direction? {
        if phase == .began { self = ChapterSwipe(); axis = .undecided }
        x += dx; y += dy
        if axis == .undecided, max(abs(x), abs(y)) >= Self.decision {
            // Leer en diagonal es normal: solo cuenta lo claramente horizontal, y ya no cambia en todo el gesto.
            axis = abs(x) > 2 * abs(y) ? .horizontal : .vertical
        }
        guard phase == .ended || phase == .cancelled else { return nil }
        defer { self = ChapterSwipe() }
        return phase == .ended && progress >= 1 ? direction : nil
    }
}
