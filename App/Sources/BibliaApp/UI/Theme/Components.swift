import SwiftUI

/// Piezas comunes del diseño «Nocturno + Lumen». Radios: 7 controles, 8 campos, 12 paneles y tarjetas, 14 lo que flota.
enum Radius {
    static let control: CGFloat = 7, field: CGFloat = 8, card: CGFloat = 12, floating: CGFloat = 14
}

// MARK: botones

/// `.buttonStyle(.biblia(.primary))`: azul macizo. `.secondary`: tarjeta con borde. `.danger`: igual, con texto rojo.
struct BibliaButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, danger }
    let kind: Kind
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let p = theme.palette
        let shape = RoundedRectangle(cornerRadius: Radius.control)
        configuration.label
            .font(theme.uiFont(size: 13, weight: .medium)).lineLimit(1)
            .foregroundStyle(kind == .primary ? p.onAccent : kind == .danger ? p.danger : p.textPrimary)
            .padding(.horizontal, 12).frame(minHeight: 28)
            .background(shape.fill(kind == .primary ? p.accent : p.card))
            .overlay(shape.strokeBorder(kind == .primary ? Color.clear : p.border, lineWidth: 1))
            .opacity(!isEnabled ? 0.45 : configuration.isPressed ? 0.8 : 1)
            .contentShape(shape)
    }
}
extension ButtonStyle where Self == BibliaButtonStyle {
    static func biblia(_ kind: BibliaButtonStyle.Kind) -> BibliaButtonStyle { BibliaButtonStyle(kind: kind) }
}

// MARK: campos y tarjetas

private struct FieldChrome: ViewModifier {
    @Environment(\.theme) private var theme
    let focused: Bool
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.field)
        content
            .background(shape.fill(theme.palette.card))
            .overlay(shape.strokeBorder(focused ? theme.palette.focusRing : theme.palette.border, lineWidth: focused ? 1.5 : 1))
    }
}
private struct CardChrome: ViewModifier {
    @Environment(\.theme) private var theme
    let radius: CGFloat
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .background(shape.fill(theme.palette.card))
            .overlay(shape.strokeBorder(theme.palette.border, lineWidth: 1))
    }
}
private struct FieldHint: ViewModifier {
    @Environment(\.theme) private var theme
    let hint: String
    let visible: Bool
    func body(content: Content) -> some View {
        content.overlay(alignment: .leading) {
            if visible {
                Text(hint).foregroundStyle(theme.palette.textMuted).lineLimit(1)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }
}
extension View {
    /// Texto de ayuda de un campo vacío. macOS no respeta el color de `prompt`, y su gris apenas se ve sobre `card`.
    /// El campo se crea con `prompt: Text("")` y la misma fuente que rodea a este modificador.
    func fieldHint(_ hint: String, visible: Bool) -> some View { modifier(FieldHint(hint: hint, visible: visible)) }
    /// Fondo y borde de un campo (el relleno interior lo pone quien llama).
    func fieldChrome(focused: Bool = false) -> some View { modifier(FieldChrome(focused: focused)) }
    /// Fondo y borde de una tarjeta.
    func cardChrome(radius: CGFloat = Radius.card) -> some View { modifier(CardChrome(radius: radius)) }
}

// MARK: etiquetas

/// Cápsula de filtro o de elección (va dentro de un `Button(...) {}.buttonStyle(.plain)`).
struct ChipLabel: View {
    @Environment(\.theme) private var theme
    let text: String
    var active = false
    var trailingSymbol: String?

    var body: some View {
        HStack(spacing: 5) {
            Text(text).lineLimit(1).monospacedDigit()
            if let trailingSymbol { Image(systemName: trailingSymbol).font(.system(size: 9, weight: .semibold)) }
        }
        .font(theme.uiFont(size: 12, weight: active ? .semibold : .regular))
        .foregroundStyle(active ? theme.palette.accent : theme.palette.textSecondary)
        .padding(.horizontal, 9).frame(height: 23)
        .background(Capsule().fill(active ? theme.palette.selection : Color.clear))
        .overlay(Capsule().strokeBorder(active ? Color.clear : theme.palette.border, lineWidth: 1))
        .contentShape(Capsule())
    }
}

/// Etiqueta informativa pequeña (no se pulsa): «Español», «Principal», «RV1909».
struct PillLabel: View {
    @Environment(\.theme) private var theme
    let text: String
    var active = false

    var body: some View {
        Text(text).font(theme.uiFont(size: 11, weight: .medium)).lineLimit(1)
            .foregroundStyle(active ? theme.palette.accent : theme.palette.textSecondary)
            .padding(.horizontal, 7).padding(.vertical, 1.5)
            .background(Capsule().fill(active ? theme.palette.selection : Color.clear))
            .overlay(Capsule().strokeBorder(active ? Color.clear : theme.palette.border, lineWidth: 1))
    }
}

/// Título de sección discreto (sin mayúsculas forzadas).
struct SectionLabel: View {
    @Environment(\.theme) private var theme
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(theme.uiFont(size: 12, weight: .semibold)).foregroundStyle(theme.palette.textMuted)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: selector segmentado

/// Segmentado de anchos iguales con el estilo de la app.
struct SegmentedChoice<Value: Hashable>: View {
    @Environment(\.theme) private var theme
    let options: [(value: Value, label: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { o in
                let on = o.value == selection
                Button { selection = o.value } label: {
                    Text(o.label).font(theme.uiFont(size: 12.5, weight: on ? .semibold : .regular)).lineLimit(1)
                        .foregroundStyle(on ? theme.palette.textPrimary : theme.palette.textSecondary)
                        .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 26)
                        .background(RoundedRectangle(cornerRadius: Radius.control).fill(on ? theme.palette.card : Color.clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 9).fill(theme.palette.track))
        .accessibilityElement(children: .contain)
    }
}

// MARK: progreso (latón)

/// Marca circular de un día: relleno = leído, contorno = pendiente. Se entiende sin color.
struct DayTick: View {
    @Environment(\.theme) private var theme
    let done: Bool
    var size: CGFloat = 18

    var body: some View {
        ZStack {
            Circle().fill(done ? theme.palette.brassFill : Color.clear)
            Circle().strokeBorder(done ? theme.palette.brassFill : theme.palette.borderInput, lineWidth: 1.6)
            if done {
                Image(systemName: "checkmark").font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(theme.palette.onBrassFill)
            }
        }
        .frame(width: size, height: size).contentShape(Circle())
    }
}

/// Anillo del plan con el día en curso en el centro.
struct PlanRing: View {
    @Environment(\.theme) private var theme
    let total: Int
    let done: Int
    let current: Int
    var size: CGFloat = 76

    var body: some View {
        SegmentedRing(total: total, done: done, fill: theme.palette.brassFill, track: theme.palette.track)
            .frame(width: size, height: size)
            .overlay {
                VStack(spacing: 0) {
                    Text("\(current)").font(theme.serifFont(size: size * 0.25, weight: .semibold))
                        .foregroundStyle(theme.palette.textPrimary).monospacedDigit()
                    Text("de \(total)").font(theme.uiFont(size: max(10, size * 0.12))).monospacedDigit()
                        .foregroundStyle(theme.palette.textMuted)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Día \(current) de \(total), \(done) completados")
    }
}

/// Barra fina de progreso.
struct BrassBar: View {
    @Environment(\.theme) private var theme
    let fraction: Double

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.palette.track)
                Capsule().fill(theme.palette.brassFill).frame(width: g.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 4).accessibilityHidden(true)
    }
}

// MARK: estado vacío

/// Estado vacío o de error: icono discreto, frase corta y, si hay, un botón. Sustituye a `ContentUnavailableView`,
/// que usa los grises y el título grande del sistema.
struct EmptyState<Actions: View>: View {
    @Environment(\.theme) private var theme
    let title: String
    let symbol: String
    let detail: String
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 28, weight: .light))
                .foregroundStyle(theme.palette.textMuted).accessibilityHidden(true)
            Text(title).font(theme.uiFont(size: 15, weight: .semibold)).foregroundStyle(theme.palette.textPrimary)
            Text(detail).font(theme.uiFont(size: 13)).foregroundStyle(theme.palette.textSecondary)
            actions().padding(.top, 6)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 340).padding(20)
        .frame(minHeight: 0, maxHeight: .infinity).frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}
extension EmptyState where Actions == EmptyView {
    init(title: String, symbol: String, detail: String) {
        self.init(title: title, symbol: symbol, detail: detail) { EmptyView() }
    }
}
