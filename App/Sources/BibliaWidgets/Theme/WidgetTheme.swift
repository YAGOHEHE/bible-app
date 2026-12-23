import CoreText
import SwiftUI
import WidgetKit

/// Paleta de los widgets (tokens de `replica/design/tokens.json`). Regla de los dos acentos:
/// azul (`accent`) = lo que se pulsa; latón (`brass*`) = la Escritura y el progreso de lectura.
struct Codice {
    let background: Color    // fondo del widget
    let card: Color
    let canvas: Color        // «surface»: ventana
    let tile: Color          // mosaicos de Accesos (canvas en claro, card en oscuro)
    let ink: Color
    let ink2: Color
    let mute: Color
    let accent: Color
    let brass: Color         // texto e iconos en latón
    let brassFill: Color     // relleno CON texto encima
    let onBrassFill: Color
    let brassSoft: Color
    let progress: Color      // relleno de progreso SIN texto encima (puntos, anillo)
    let track: Color
    let ctl: Color           // contorno de «no leído» (border-input)
    let border: Color

    static func hex(_ v: UInt32) -> Color {
        Color(.sRGB,
              red: Double((v >> 16) & 0xFF) / 255,
              green: Double((v >> 8) & 0xFF) / 255,
              blue: Double(v & 0xFF) / 255,
              opacity: 1)
    }

    static let light = Codice(
        background: hex(0xFFFFFF), card: hex(0xFFFFFF), canvas: hex(0xF1F4F8), tile: hex(0xF1F4F8),
        ink: hex(0x161B22), ink2: hex(0x4A5462), mute: hex(0x5F6978),
        accent: hex(0x2457D6), brass: hex(0x795808), brassFill: hex(0xB5842A), onBrassFill: hex(0x1D1503),
        brassSoft: hex(0xF0E3C8), progress: hex(0xB5842A), track: hex(0xE4E9F0),
        ctl: hex(0x7E8896), border: hex(0xDCE2EA))

    static let dark = Codice(
        background: hex(0x1B1813), card: hex(0x262119), canvas: hex(0x15130F), tile: hex(0x262119),
        ink: hex(0xECE3D1), ink2: hex(0xC2B79F), mute: hex(0xA0957F),
        accent: hex(0x9DB8FF), brass: hex(0xD9AF61), brassFill: hex(0xD9AF61), onBrassFill: hex(0x231A08),
        brassSoft: hex(0x463A22), progress: hex(0xD9AF61), track: hex(0x393225),
        ctl: hex(0x7F7561), border: hex(0x393225))

    /// Sin color (escritorio en segundo plano): el sistema solo respeta la opacidad, así que todo sale de `primary`
    /// y los rellenos con texto encima son translúcidos para que el texto siga legible.
    static let mono = Codice(
        background: .clear, card: .clear, canvas: .clear, tile: .primary.opacity(0.12),
        ink: .primary, ink2: .primary.opacity(0.85), mute: .primary.opacity(0.65),
        accent: .primary, brass: .primary, brassFill: .primary.opacity(0.42), onBrassFill: .primary,
        brassSoft: .primary.opacity(0.15), progress: .primary.opacity(0.85), track: .primary.opacity(0.18),
        ctl: .primary.opacity(0.5), border: .primary.opacity(0.2))

    static func current(_ scheme: ColorScheme) -> Codice { scheme == .dark ? dark : light }

    static func current(_ scheme: ColorScheme, _ mode: WidgetRenderingMode) -> Codice {
        mode == .fullColor ? current(scheme) : mono
    }
}

/// Fondo plano, común a todos los widgets.
struct CodiceBackground: View {
    let palette: Codice
    var body: some View { palette.background }
}

/// Literata (OFL), la letra de la Escritura en la app. La extensión lleva su propia copia en `Resources/Fonts`.
enum WidgetFonts {
    /// Carpeta de las fuentes; la previsualización (`tools/widget_snapshots`) la cambia porque no tiene Bundle.
    static var directory = Bundle.main.resourceURL?.appendingPathComponent("Fonts")

    /// Registra los TTF una vez. `false` si falta alguno: entonces se usa la serif del sistema.
    static let literata: Bool = {
        guard let directory else { return false }
        for name in ["Literata-Regular", "Literata-Medium", "Literata-SemiBold"] {
            CTFontManagerRegisterFontsForURL(directory.appendingPathComponent(name + ".ttf") as CFURL, .process, nil)
            // CoreText devuelve una fuente de sustitución si el nombre no existe: se comprueba el nombre obtenido.
            let font = CTFontCreateWithName(name as CFString, 12, nil)
            if CTFontCopyPostScriptName(font) as String != name { return false }
        }
        return true
    }()
}

extension Font {
    /// Letra de la Escritura y de los números importantes.
    static func codiceSerif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        guard WidgetFonts.literata else { return .system(size: size, weight: weight, design: .serif) }
        let name = weight == .semibold ? "Literata-SemiBold" : weight == .medium ? "Literata-Medium" : "Literata-Regular"
        return .custom(name, fixedSize: size)
    }
}

extension View {
    /// Alto de línea de un párrafo de la Escritura, en múltiplos del tamaño de letra. Literata trae 1,485 de serie, más
    /// de lo que cabe en un widget, y `lineSpacing` no puede restar: por eso se fija el múltiplo de línea.
    @ViewBuilder func codiceLineHeight(_ multiple: CGFloat, size: CGFloat) -> some View {
        if WidgetFonts.literata {
            environment(\._lineHeightMultiple, multiple / 1.485)
        } else {
            lineSpacing(max(0, (multiple - 1.19) * size))
        }
    }
}

/// «1 día», «5 días».
func dias(_ n: Int) -> String { n == 1 ? "1 día" : "\(n) días" }

/// Cabecera: icono en latón y rótulo en minúscula normal, con un dato opcional a la derecha.
struct WidgetHeader: View {
    let palette: Codice
    let symbol: String
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(palette.brass)
                .frame(width: 13)
                .widgetAccentable()
                .accessibilityHidden(true)
            Text(title).lineLimit(1)
            Spacer(minLength: 0)
            if let trailing { Text(trailing).monospacedDigit().lineLimit(1) }
        }
        .font(.system(size: 11.5, weight: .medium))
        .foregroundStyle(palette.mute)
    }
}

/// «Reanudar ›», «Leer ›»…: azul porque se pulsa.
struct GoLabel: View {
    let palette: Codice
    let title: String

    var body: some View {
        HStack(spacing: 6) {
            Text(title).font(.system(size: 12.5, weight: .semibold))
            Image(systemName: "chevron.right").font(.system(size: 9.5, weight: .bold))
        }
        .foregroundStyle(palette.accent)
        .lineLimit(1)
        .widgetAccentable()
    }
}

/// Número grande en latón (capítulo o racha), con la caja ceñida como en el diseño.
struct BigNumber: View {
    let palette: Codice
    let text: String
    let size: CGFloat

    var body: some View {
        Text(text)
            .font(.codiceSerif(size, weight: .medium))
            .tracking(-0.02 * size)
            .monospacedDigit()
            .foregroundStyle(palette.brass)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .fixedSize(horizontal: false, vertical: true)
            .frame(height: size * 0.95)
            .widgetAccentable()
    }
}
