import Foundation
import Observation

/// Ajustes del módulo opcional de Claude. Desactivado por defecto; el núcleo lector sigue sin conexión.
@Observable
@MainActor
final class ClaudeSettings {
    var enabled: Bool { didSet { defaults.set(enabled, forKey: Keys.enabled) } }
    var model: ClaudeModel { didSet { defaults.set(model.rawValue, forKey: Keys.model) } }
    private(set) var hasKey: Bool

    private let defaults: UserDefaults
    private enum Keys { static let enabled = "claude.enabled"; static let model = "claude.model" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.enabled = defaults.bool(forKey: Keys.enabled)
        self.model = ClaudeModel(rawValue: defaults.string(forKey: Keys.model) ?? "") ?? .sonnet
        self.hasKey = Keychain.loadAPIKey() != nil
    }

    func setAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        Keychain.save(apiKey: trimmed)
        hasKey = !trimmed.isEmpty
    }

    func clearAPIKey() {
        Keychain.deleteAPIKey()
        hasKey = false
    }

    /// `true` si el módulo está activo y hay clave: las funciones de Claude pueden usarse.
    var isReady: Bool { enabled && hasKey }

    /// Cliente listo para usar, o `nil` si falta activación o clave.
    func makeClient() -> ClaudeClient? {
        guard enabled, let key = Keychain.loadAPIKey() else { return nil }
        return ClaudeClient(apiKey: key, model: model.rawValue)
    }
}
