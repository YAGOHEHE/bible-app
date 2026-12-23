import BibliaCore
import SwiftUI
import AppKit

enum ThemeChoice: String, CaseIterable, Codable, Identifiable {
    case system, light, dark, sepia
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: "Sistema"
        case .light: "Claro"
        case .dark: "Oscuro"
        case .sepia: "Sepia"
        }
    }
}

extension Color {
    static func hex(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double((v >> 16) & 0xFF) / 255,
              green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

/// Valores copiados de `replica/design/tokens.json` (único sitio con colores literales).
///
/// Regla de los dos acentos: `accent` (azul) = lo que se pulsa o está seleccionado; `brass*` (latón) = la Escritura
/// (números, referencias del día) y el progreso de lectura. No intercambiarlos.
/// Fondos: `background` = página del lector; `surface` = ventana, barra lateral y hojas; `card` = tarjetas y campos.
struct ThemePalette {
    let background, surface, card, textPrimary, textSecondary, textMuted: Color
    let accent, onAccent, verseNumber, heading, strongUnderline: Color
    /// Latón: `brass` para texto e iconos, `brassFill` para rellenos (con `onBrassFill` encima), `brassSoft` para fondos suaves.
    let brass, brassFill, onBrassFill, brassSoft: Color
    /// Carril de barras de progreso y fondo de los selectores segmentados.
    let track: Color
    let searchHighlight, selection, border, borderInput, focusRing, danger: Color
    /// Fondos de resaltado (bajo el texto) y su mezcla con `selection` cuando el versículo está seleccionado.
    let highlight: [HighlightColor: Color]
    let highlightSelected: [HighlightColor: Color]
    let bookmarkMarker: Color

    /// `y,g,b,p,o` = amarillo, verde, azul, rosa, naranja (orden de `HighlightColor.allCases`).
    private static func highlights(_ hex: [UInt32], selection: UInt32)
        -> ([HighlightColor: Color], [HighlightColor: Color]) {
        var a: [HighlightColor: Color] = [:], b: [HighlightColor: Color] = [:]
        for (c, h) in zip(HighlightColor.allCases, hex) {
            a[c] = .hex(h); b[c] = .hex(mix(h, selection))
        }
        return (a, b)
    }
    static func mix(_ a: UInt32, _ b: UInt32) -> UInt32 {
        func ch(_ s: Int) -> UInt32 { ((((a >> s) & 0xFF) + ((b >> s) & 0xFF)) / 2) << s }
        return ch(16) | ch(8) | ch(0)
    }

    static let light = ThemePalette(
        background: .hex(0xFFFFFF), surface: .hex(0xF1F4F8), card: .hex(0xFFFFFF),
        textPrimary: .hex(0x161B22), textSecondary: .hex(0x4A5462), textMuted: .hex(0x5F6978),
        accent: .hex(0x2457D6), onAccent: .hex(0xFFFFFF), verseNumber: .hex(0x795808),
        heading: .hex(0x161B22), strongUnderline: .hex(0xB5842A),
        brass: .hex(0x795808), brassFill: .hex(0xB5842A), onBrassFill: .hex(0x1D1503), brassSoft: .hex(0xF0E3C8),
        track: .hex(0xE4E9F0),
        searchHighlight: .hex(0xF9E9A6), selection: .hex(0xE3EBFD), border: .hex(0xDCE2EA),
        borderInput: .hex(0x7E8896), focusRing: .hex(0x2457D6), danger: .hex(0xB3261E),
        highlight: highlights([0xF9E9A6, 0xD8ECCB, 0xCFE3F5, 0xF6D8DF, 0xF5DDC4], selection: 0xE3EBFD).0,
        highlightSelected: highlights([0xF9E9A6, 0xD8ECCB, 0xCFE3F5, 0xF6D8DF, 0xF5DDC4], selection: 0xE3EBFD).1,
        bookmarkMarker: .hex(0x795808))

    static let dark = ThemePalette(
        background: .hex(0x1B1813), surface: .hex(0x15130F), card: .hex(0x262119),
        textPrimary: .hex(0xECE3D1), textSecondary: .hex(0xC2B79F), textMuted: .hex(0xA0957F),
        accent: .hex(0x9DB8FF), onAccent: .hex(0x101A33), verseNumber: .hex(0xD9AF61),
        heading: .hex(0xECE3D1), strongUnderline: .hex(0xD9AF61),
        brass: .hex(0xD9AF61), brassFill: .hex(0xD9AF61), onBrassFill: .hex(0x231A08), brassSoft: .hex(0x463A22),
        track: .hex(0x393225),
        searchHighlight: .hex(0x4F431C), selection: .hex(0x2A3045), border: .hex(0x393225),
        borderInput: .hex(0x7F7561), focusRing: .hex(0x9DB8FF), danger: .hex(0xFF9A8F),
        highlight: highlights([0x4F431C, 0x2C4329, 0x243C50, 0x4D2C35, 0x523820], selection: 0x2A3045).0,
        highlightSelected: highlights([0x4F431C, 0x2C4329, 0x243C50, 0x4D2C35, 0x523820], selection: 0x2A3045).1,
        bookmarkMarker: .hex(0xD9AF61))

    static let sepia = ThemePalette(
        background: .hex(0xF6EFDF), surface: .hex(0xECE3CF), card: .hex(0xFBF6EA),
        textPrimary: .hex(0x33291D), textSecondary: .hex(0x54452F), textMuted: .hex(0x685841),
        accent: .hex(0x2B4C8C), onAccent: .hex(0xFFFFFF), verseNumber: .hex(0x7A4E0C),
        heading: .hex(0x33291D), strongUnderline: .hex(0xA8741F),
        brass: .hex(0x7A4E0C), brassFill: .hex(0xA8741F), onBrassFill: .hex(0x150E02), brassSoft: .hex(0xE9D7AE),
        track: .hex(0xDFD3B8),
        searchHighlight: .hex(0xF0DF9F), selection: .hex(0xDDDFE0), border: .hex(0xD8CBAE),
        borderInput: .hex(0x85704F), focusRing: .hex(0x2B4C8C), danger: .hex(0xA3271B),
        highlight: highlights([0xF0DF9F, 0xD2DFAF, 0xC6D8DB, 0xECCDC7, 0xEDCA9D], selection: 0xDDDFE0).0,
        highlightSelected: highlights([0xF0DF9F, 0xD2DFAF, 0xC6D8DB, 0xECCDC7, 0xEDCA9D], selection: 0xDDDFE0).1,
        bookmarkMarker: .hex(0x7A4E0C))
}

struct Theme {
    let palette: ThemePalette
    let fontScale: Double
    let isSepia: Bool

    /// Tamaño de lectura base (pt) al 100 %; `fontScale` lo multiplica.
    static let baseSize: CGFloat = 19
    /// Ancho máximo de la columna de texto del lector (pt).
    static let readingColumnWidth: CGFloat = 640
    /// Interlineado (múltiplo del tamaño): latino / chino.
    static let lineMultipleLatin: CGFloat = 1.72
    static let lineMultipleCJK: CGFloat = 1.9

    // MARK: fuentes de lectura (Literata + Songti SC; .serif del sistema si Literata no se registró)

    enum ReadingWeight { case regular, medium, semibold }

    /// Fuente AppKit de lectura: única fuente de verdad para SwiftUI (`readingFont`) y para medir/dibujar fondos redondeados.
    static func readingNSFont(latin: Bool, size: CGFloat, weight: ReadingWeight = .regular, italic: Bool = false) -> NSFont {
        if latin {
            if FontRegistry.literataAvailable {
                let weightName: String = switch weight {
                case .regular: "Literata-Regular"
                case .medium: "Literata-Medium"
                case .semibold: "Literata-SemiBold"
                }
                let name = italic ? "Literata-Italic" : weightName
                if let f = NSFont(name: name, size: size) { return f }
            }
            let w: NSFont.Weight = switch weight { case .regular: .regular; case .medium: .medium; case .semibold: .semibold }
            let base = NSFont.systemFont(ofSize: size, weight: w)
            var d = base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor
            if italic { d = d.withSymbolicTraits(.italic) }
            return NSFont(descriptor: d, size: size) ?? base
        }
        return NSFont(name: "Songti SC", size: size) ?? NSFont.systemFont(ofSize: size)
    }

    func readingNSFont(latin: Bool, size: CGFloat? = nil, weight: ReadingWeight = .regular, italic: Bool = false) -> NSFont {
        Theme.readingNSFont(latin: latin, size: (size ?? Theme.baseSize) * fontScale, weight: weight, italic: italic)
    }

    /// Fuente de lectura (`size` es el tamaño al 100 %; se multiplica por `fontScale`).
    func readingFont(latin: Bool, size: CGFloat = Theme.baseSize, weight: ReadingWeight = .regular, italic: Bool = false) -> Font {
        Font(readingNSFont(latin: latin, size: size, weight: weight, italic: italic) as CTFont)
    }
    /// Serif latina (Literata) a un tamaño ABSOLUTO en pt (títulos y cabeceras ya escalados).
    func serifFont(size: CGFloat, weight: ReadingWeight = .regular, italic: Bool = false) -> Font {
        Font(Theme.readingNSFont(latin: true, size: size, weight: weight, italic: italic) as CTFont)
    }
    /// Fuente de interfaz: SF del sistema (no escala con el lector).
    func uiFont(size: CGFloat, weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight) }

    /// Interlineado extra (SwiftUI/AppKit lo suman a la altura natural de la fuente) para lograr 1,72 / 1,9.
    func lineSpacing(latin: Bool, size: CGFloat? = nil) -> CGFloat {
        let s = (size ?? Theme.baseSize) * fontScale
        let natural = Theme.naturalLineHeight(readingNSFont(latin: latin, size: size))
        return max(0, s * (latin ? Theme.lineMultipleLatin : Theme.lineMultipleCJK) - natural)
    }
    static func naturalLineHeight(_ f: NSFont) -> CGFloat { ceil(f.ascender - f.descender + f.leading) }

    var pt: CGFloat { Theme.baseSize * fontScale }

    // MARK: número de versículo y cabeceras

    /// SF semibold a 0,58 del tamaño de lectura.
    var verseNumberFont: Font { .system(size: pt * 0.58, weight: .semibold).monospacedDigit() }
    var verseNumberNSFont: NSFont { NSFont.monospacedDigitSystemFont(ofSize: pt * 0.58, weight: .semibold) }
    var verseNumberBaseline: CGFloat { pt * 0.40 }

    var headingFont: Font { serifFont(size: pt * 0.92, weight: .semibold) }
    /// Cabecera de capítulo: número grande (Literata Medium, 3,8 × tamaño de lectura, latón) y, a su derecha,
    /// el nombre del libro en la fuente del sistema.
    var chapterNumberFont: Font { serifFont(size: pt * 3.8, weight: .medium) }
    var chapterBookFont: Font { .system(size: max(20, pt * 1.25), weight: .semibold) }
    var verseGap: CGFloat { pt * 0.35 }
    var paragraphGap: CGFloat { pt * 0.9 }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme(palette: .light, fontScale: 1, isSepia: false)
}
extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Aplicar UNA vez en la raíz de cada ventana (lector y Ajustes).
struct ThemedRoot: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var settings: AppSettings

    func body(content: Content) -> some View {
        let palette: ThemePalette = switch settings.themeChoice {
        case .light: .light
        case .dark: .dark
        case .sepia: .sepia
        case .system: scheme == .dark ? .dark : .light
        }
        content
            .environment(\.theme, Theme(palette: palette, fontScale: settings.fontScale,
                                        isSepia: settings.themeChoice == .sepia))
            .tint(palette.accent)                      // controles nativos (interruptores, menús, casillas) en azul
            .preferredColorScheme(settings.themeChoice == .sepia ? .light :
                                    settings.themeChoice == .light ? .light :
                                    settings.themeChoice == .dark ? .dark : nil)
    }
}

extension View {
    func themedRoot(_ settings: AppSettings) -> some View { modifier(ThemedRoot(settings: settings)) }
}
