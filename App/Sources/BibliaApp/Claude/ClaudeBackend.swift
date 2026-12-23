import Foundation

/// Quien responde por Claude: la API con clave propia (`ClaudeClient`) o el Claude Code instalado en este Mac
/// (`ClaudeCodeClient`). El chat y los planes no saben cuál de los dos usan.
protocol ClaudeBackend: Sendable {
    /// Respuesta completa (planes: hace falta el JSON entero).
    func complete(system: String?, messages: [ClaudeMessage], maxTokens: Int) async throws -> String
    /// Fragmentos de texto conforme llegan (chat). Cancelar la tarea corta la petición.
    func stream(system: String?, messages: [ClaudeMessage], maxTokens: Int,
                onDelta: @escaping (String) -> Void) async throws
}

/// Forma de conectar con Claude, elegida en Ajustes.
enum ClaudeConnection: String, CaseIterable, Identifiable {
    case apiKey, claudeCode
    var id: String { rawValue }
    var label: String {
        switch self {
        case .apiKey: return "Clave API"
        case .claudeCode: return "Mi cuenta de Claude Code"
        }
    }
}

/// Lo que se sabe del Claude Code de este Mac. `unknown`: aún no se ha comprobado.
enum ClaudeCodeStatus: Equatable, Sendable {
    case unknown, missing, signedOut
    case signedIn(plan: String?)
}

/// Por qué no se puede usar Claude ahora mismo; cada pantalla explica cómo resolverlo.
enum ClaudeProblem: Equatable {
    case off, missingKey, cliMissing, signedOut
}
