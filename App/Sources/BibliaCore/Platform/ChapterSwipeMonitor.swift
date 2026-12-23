import AppKit

/// Observa el panel táctil (o el Magic Mouse) sobre una vista y avisa al deslizar en horizontal. Solo mira los
/// eventos: el lector sigue recibiéndolos y el desplazamiento vertical no cambia.
///
/// No consulta el ajuste del sistema «Deslizar entre páginas»: aquí el gesto es propio de la app. Si ese ajuste usa
/// tres dedos, llega como `.swipe` y también sirve.
public final class ChapterSwipeMonitor {
    private weak var view: NSView?
    private let onChange: (ChapterSwipe) -> Void
    private let onSwipe: (ChapterSwipe.Direction) -> Void
    private var swipe = ChapterSwipe()
    private var following = false
    private var monitor: Any?

    /// `onChange` solo se llama durante un gesto horizontal y una vez más, ya a cero, al acabar.
    public init(view: NSView, onChange: @escaping (ChapterSwipe) -> Void = { _ in },
                onSwipe: @escaping (ChapterSwipe.Direction) -> Void) {
        self.view = view
        self.onChange = onChange
        self.onSwipe = onSwipe
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel, .swipe]) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    deinit { if let monitor = monitor { NSEvent.removeMonitor(monitor) } }

    private func handle(_ event: NSEvent) {
        if event.type == .swipe {
            guard isOver(event), event.deltaX != 0 else { return }
            onSwipe(event.deltaX > 0 ? .next : .previous)   // AppKit: positivo = hacia la izquierda
            return
        }
        // Sin fase es una rueda de ratón; con impulso, los dedos ya se han levantado.
        guard event.momentumPhase.isEmpty, let phase = Self.phase(event.phase) else { return }
        if phase == .began { following = isOver(event) }
        guard following else { return }

        // Con el desplazamiento «natural» desactivado, el signo llega al revés que los dedos.
        let sign: CGFloat = event.isDirectionInvertedFromDevice ? 1 : -1
        let before = swipe
        let result = swipe.handle(phase, dx: Double(sign * event.scrollingDeltaX), dy: Double(event.scrollingDeltaY))
        if swipe.direction != nil || before.direction != nil { onChange(swipe) }
        if phase == .ended || phase == .cancelled { following = false }
        if let direction = result { onSwipe(direction) }
    }

    private static func phase(_ phase: NSEvent.Phase) -> ChapterSwipe.Phase? {
        if phase.contains(.began) { return .began }
        if phase.contains(.changed) { return .changed }
        if phase.contains(.ended) { return .ended }
        if phase.contains(.cancelled) { return .cancelled }
        return nil
    }

    private func isOver(_ event: NSEvent) -> Bool {
        guard let view = view, let window = view.window, event.window === window, window.attachedSheet == nil else { return false }
        return view.bounds.contains(view.convert(event.locationInWindow, from: nil))
    }
}
