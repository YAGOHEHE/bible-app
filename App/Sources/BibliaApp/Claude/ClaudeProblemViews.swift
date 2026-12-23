import AppKit
import SwiftUI

/// Cómo se explica cada problema, en el asistente, los planes y Ajustes.
extension ClaudeProblem {
    var symbol: String {
        switch self {
        case .off: return "text.bubble"
        case .missingKey: return "key"
        case .cliMissing: return "questionmark.app"
        case .signedOut: return "person.crop.circle.badge.exclamationmark"
        }
    }

    var title: String {
        switch self {
        case .off: return "El asistente está apagado"
        case .missingKey: return "Falta tu clave de Anthropic"
        case .cliMissing: return "No se encuentra Claude Code"
        case .signedOut: return "Inicia sesión en Claude Code"
        }
    }

    var message: String {
        switch self {
        case .off: return "Funciona con tu propia cuenta de Anthropic y necesita internet. Leer, buscar y anotar siguen funcionando sin conexión."
        case .missingKey: return "El asistente está activado, pero necesita tu clave API. Añádela en Ajustes → Claude."
        case .cliMissing: return "Instala Claude Code en este Mac, o cambia a una clave API en Ajustes → Claude."
        case .signedOut: return "Abre la app Terminal, ejecuta el comando y vuelve aquí."
        }
    }

    /// El mismo aviso donde se crean los planes.
    var planMessage: String {
        switch self {
        case .off: return "Claude está apagado. Actívalo en Ajustes para crear planes; los que ya tienes siguen funcionando."
        case .missingKey: return "Falta tu clave API de Anthropic. Añádela en Ajustes → Claude para crear planes."
        case .cliMissing, .signedOut: return "\(title). \(message)"
        }
    }
}

/// Orden para iniciar sesión, que ejecuta el usuario en Terminal: la app no inicia sesión por él.
struct ClaudeSignInCommand: View {
    static let command = "claude auth login"
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Self.command)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(theme.palette.textPrimary)
                .textSelection(.enabled)
                .padding(.horizontal, 9).padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fieldChrome()
            HStack(spacing: 8) {
                Button("Copiar") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(Self.command, forType: .string)
                }
                .accessibilityLabel("Copiar el comando")
                Button("Abrir Terminal") { openTerminal() }
            }
            .buttonStyle(.biblia(.secondary))
        }
    }

    private func openTerminal() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
}
