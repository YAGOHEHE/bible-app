import AppKit
import BibliaCore
import SwiftUI

/// Texto de una respuesta: se puede seleccionar y copiar, y las citas bíblicas se pulsan para abrir el pasaje.
/// Es un `NSTextView` porque en el `Text` de SwiftUI los enlaces no son fiables si el texto es seleccionable (ver `ReaderView`).
struct AnswerText: NSViewRepresentable {
    let text: AttributedString
    let color: Color
    let linkColor: Color
    let cursorColor: Color
    let isStreaming: Bool
    let open: (BibleRef) -> Void

    static let size: CGFloat = 13

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSTextView {
        let v = AnswerTextView(usingTextLayoutManager: false)
        v.isEditable = false
        v.isSelectable = true
        v.drawsBackground = false
        v.textContainerInset = .zero
        v.textContainer?.lineFragmentPadding = 0
        v.textContainer?.widthTracksTextView = true
        v.isVerticallyResizable = false
        v.delegate = context.coordinator
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return v
    }

    func updateNSView(_ v: NSTextView, context: Context) {
        context.coordinator.open = open
        v.linkTextAttributes = [.foregroundColor: NSColor(linkColor), .cursor: NSCursor.pointingHand]
        let new = attributed()
        // Sin cambios no se toca, para no perder lo que el usuario tenga seleccionado.
        if v.textStorage?.isEqual(to: new) != true { v.textStorage?.setAttributedString(new) }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView v: NSTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width > 0, width.isFinite else { return nil }
        let r = attributed().boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                          options: [.usesLineFragmentOrigin, .usesFontLeading])
        return CGSize(width: width, height: ceil(r.height))
    }

    private func attributed() -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 4
        let base: [NSAttributedString.Key: Any] = [.foregroundColor: NSColor(color), .paragraphStyle: style]
        let out = NSMutableAttributedString()
        for run in text.runs {
            var a = base
            a[.font] = Self.font(run.inlinePresentationIntent ?? [])
            a[.link] = run.link
            out.append(NSAttributedString(string: String(text[run.range].characters), attributes: a))
        }
        if isStreaming {
            out.append(NSAttributedString(string: "▍", attributes: base.merging(
                [.font: Self.font([]), .foregroundColor: NSColor(cursorColor)], uniquingKeysWith: { $1 })))
        }
        return out
    }

    private static func font(_ intent: InlinePresentationIntent) -> NSFont {
        if intent.contains(.code) { return .monospacedSystemFont(ofSize: size - 1, weight: .regular) }
        let f = NSFont.systemFont(ofSize: size, weight: intent.contains(.stronglyEmphasized) ? .semibold : .regular)
        guard intent.contains(.emphasized) else { return f }
        return NSFont(descriptor: f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.union(.italic)), size: size) ?? f
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var open: (BibleRef) -> Void = { _ in }

        /// Siempre `true`: ningún enlace sale de la app.
        func textView(_ v: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
            if let url = link as? URL, let ref = PassageLink.parse(url) { open(ref) }
            return true
        }
    }
}

/// La altura la decide SwiftUI (`sizeThatFits`), no el propio texto.
private final class AnswerTextView: NSTextView {
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric) }
}
