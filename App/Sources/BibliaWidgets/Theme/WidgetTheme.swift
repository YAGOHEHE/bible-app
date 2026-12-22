import SwiftUI

/// Paleta «Códice» para los widgets, adaptada a claro/oscuro. Refleja la del lector:
/// pergamino cálido, tinta, acento carmesí y cinta roja.
struct Codice {
    let background: Color
    let surface: Color
    let ink: Color
    let inkSecondary: Color
    let inkMuted: Color
    let accent: Color        // carmesí (números de versículo, cruz)
    let onAccent: Color
    let hairline: Color

    static func hex(_ v: UInt32) -> Color {
        Color(.sRGB,
              red: Double((v >> 16) & 0xFF) / 255,
              green: Double((v >> 8) & 0xFF) / 255,
              blue: Double(v & 0xFF) / 255,
              opacity: 1)
    }

    static let light = Codice(
        background: hex(0xFBFAF7), surface: hex(0xF2F0EA),
        ink: hex(0x1C1A17), inkSecondary: hex(0x57534B), inkMuted: hex(0x8A857B),
        accent: hex(0x9E2B1F), onAccent: hex(0xFFFFFF), hairline: hex(0xE4E0D6))

    static let dark = Codice(
        background: hex(0x16181B), surface: hex(0x1E2125),
        ink: hex(0xE9E5DB), inkSecondary: hex(0xB7B1A5), inkMuted: hex(0x8F897E),
        accent: hex(0xEE8B76), onAccent: hex(0x2A0F09), hairline: hex(0x2E3237))

    static func current(_ scheme: ColorScheme) -> Codice { scheme == .dark ? dark : light }
}

/// Fondo de pergamino con un degradado muy sutil, común a todos los widgets.
struct CodiceBackground: View {
    let palette: Codice
    var body: some View {
        LinearGradient(
            colors: [palette.background, palette.surface],
            startPoint: .top, endPoint: .bottom)
    }
}

/// Pequeña cruz de códice (libro + cruz) dibujada en vectorial, para marcas de agua y acentos.
struct CodiceCross: View {
    var color: Color
    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width, geo.size.height)
            Path { p in
                let cx = geo.size.width / 2
                let topY = geo.size.height * 0.12
                let botY = geo.size.height * 0.88
                let armY = geo.size.height * 0.38
                let armHalf = w * 0.22
                p.move(to: CGPoint(x: cx, y: topY))
                p.addLine(to: CGPoint(x: cx, y: botY))
                p.move(to: CGPoint(x: cx - armHalf, y: armY))
                p.addLine(to: CGPoint(x: cx + armHalf, y: armY))
            }
            .stroke(color, style: StrokeStyle(lineWidth: max(2, w * 0.05), lineCap: .round))
        }
    }
}

extension Font {
    /// Serif de lectura (coincide con el espíritu de Literata del lector).
    static func codiceSerif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}
