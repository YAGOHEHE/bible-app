import AppKit
import BibliaCore
import SwiftUI

extension View {
    /// Deslizar con dos dedos: hacia la izquierda, capítulo siguiente; hacia la derecha, el anterior.
    func chapterSwipe() -> some View { modifier(ChapterSwipeModifier()) }
}

private struct ChapterSwipeModifier: ViewModifier {
    @Environment(AppState.self) private var state
    @State private var swipe = ChapterSwipe()

    func body(content: Content) -> some View {
        content
            .background(SwipeArea(onChange: change) { $0 == .next ? state.goNext() : state.goPrev() })
            .overlay(alignment: swipe.direction == .previous ? .leading : .trailing) {
                if let direction = swipe.direction, let target = target(direction) {
                    SwipeHint(label: "\(state.bookName(target.book)) \(target.chapter)", direction: direction,
                              progress: swipe.progress)
                        .padding(.horizontal, 16)
                }
            }
    }

    private func target(_ direction: ChapterSwipe.Direction) -> ChapterPosition? {
        direction == .next ? state.nextPosition : state.prevPosition
    }

    private func change(_ new: ChapterSwipe) {
        // Toque en el panel al llegar al punto en que soltar ya cambia de capítulo.
        if new.progress >= 1, swipe.progress < 1, new.direction.flatMap(target) != nil {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
        swipe = new
    }
}

/// «← Juan 2» o «Juan 4 →»: aparece según se desliza y se pone azul cuando basta con soltar.
struct SwipeHint: View {
    @Environment(\.theme) private var theme
    let label: String
    let direction: ChapterSwipe.Direction
    let progress: Double

    var body: some View {
        let armed = progress >= 1
        HStack(spacing: 7) {
            if direction == .previous { Image(systemName: "arrow.left") }
            Text(label).lineLimit(1)
            if direction == .next { Image(systemName: "arrow.right") }
        }
        .font(theme.uiFont(size: 13, weight: .semibold))
        .foregroundStyle(armed ? theme.palette.onAccent : theme.palette.textPrimary)
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(Capsule().fill(armed ? theme.palette.accent : theme.palette.card))
        .overlay(Capsule().strokeBorder(armed ? Color.clear : theme.palette.border, lineWidth: 1))
        .opacity(0.25 + 0.75 * progress)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Vista vacía detrás del lector que marca la zona donde vale el gesto.
private struct SwipeArea: NSViewRepresentable {
    let onChange: (ChapterSwipe) -> Void
    let onSwipe: (ChapterSwipe.Direction) -> Void

    final class Coordinator {
        var area: SwipeArea
        var monitor: ChapterSwipeMonitor?
        init(_ area: SwipeArea) { self.area = area }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let coordinator = context.coordinator
        coordinator.monitor = ChapterSwipeMonitor(view: view,
                                                  onChange: { [unowned coordinator] in coordinator.area.onChange($0) },
                                                  onSwipe: { [unowned coordinator] in coordinator.area.onSwipe($0) })
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { context.coordinator.area = self }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) { coordinator.monitor = nil }
}
