import AppKit
import Foundation
import Observation

/// Ajustes del módulo opcional de Claude. Desactivado por defecto; el núcleo lector sigue sin conexión.
@Observable
@MainActor
final class ClaudeSettings {
    var enabled: Bool {
        didSet {
            defaults.set(enabled, forKey: Keys.enabled)
            refreshClaudeCode()
        }
    }
    var model: ClaudeModel { didSet { defaults.set(model.rawValue, forKey: Keys.model) } }
    private(set) var hasKey: Bool
    private(set) var claudeCodeStatus: ClaudeCodeStatus = .unknown
    private(set) var checkingClaudeCode = false

    /// Solo la compilación personal del autor (`BibliaClaudeCode` en Info.plist): los términos de Anthropic no
    /// permiten que una app distribuida use los planes de Claude de sus usuarios sin aprobación.
    let offersClaudeCode: Bool

    /// Forma de conectar. Si no se ofrece Claude Code, siempre la clave API, diga lo que diga lo guardado.
    var connection: ClaudeConnection {
        get { offersClaudeCode ? storedConnection : .apiKey }
        set {
            storedConnection = newValue
            defaults.set(newValue.rawValue, forKey: Keys.connection)
            refreshClaudeCode()
        }
    }
    private var storedConnection: ClaudeConnection

    /// Comprobación en curso; como mucho una.
    @ObservationIgnored private(set) var claudeCodeCheck: Task<Void, Never>?
    @ObservationIgnored private let status: @Sendable () async -> ClaudeCodeStatus
    @ObservationIgnored private let locate: () -> URL?
    @ObservationIgnored private let loadKey: () -> String?
    private let defaults: UserDefaults
    private enum Keys {
        static let enabled = "claude.enabled"
        static let model = "claude.model"
        static let connection = "claude.connection"
    }

    init(defaults: UserDefaults = .standard,
         offersClaudeCode: Bool = Bundle.main.object(forInfoDictionaryKey: "BibliaClaudeCode") as? Bool ?? false,
         status: @escaping @Sendable () async -> ClaudeCodeStatus = { await ClaudeCode.status() },
         locate: @escaping () -> URL? = { ClaudeCode.locate() },
         loadKey: @escaping () -> String? = { Keychain.loadAPIKey() }) {
        self.defaults = defaults
        self.offersClaudeCode = offersClaudeCode
        self.status = status
        self.locate = locate
        self.loadKey = loadKey
        self.enabled = defaults.bool(forKey: Keys.enabled)
        self.model = ClaudeModel(rawValue: defaults.string(forKey: Keys.model) ?? "") ?? .sonnet
        self.storedConnection = ClaudeConnection(rawValue: defaults.string(forKey: Keys.connection) ?? "") ?? .apiKey
        self.hasKey = loadKey() != nil
        // Al volver de Terminal tras iniciar sesión se vuelve a comprobar.
        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshClaudeCode() }
        }
        refreshClaudeCode()
    }

    private var usesClaudeCode: Bool { enabled && connection == .claudeCode }

    /// Consulta la sesión de Claude Code, solo si el módulo está activo y se usa esa conexión.
    func refreshClaudeCode() {
        guard usesClaudeCode, claudeCodeCheck == nil else { return }
        checkingClaudeCode = true
        claudeCodeCheck = Task { [weak self, status] in
            let result = await status()
            guard let self else { return }
            claudeCodeCheck = nil
            checkingClaudeCode = false
            // Si mientras tanto se cambió de conexión o se apagó, el resultado ya no interesa.
            if usesClaudeCode { claudeCodeStatus = result }
        }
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

    /// Por qué no se puede usar Claude, o `nil` si está listo. Sin comprobar (`unknown`) cuenta como listo para que
    /// la pantalla no parpadee al arrancar; si algo falla, la petición lo explica.
    var problem: ClaudeProblem? {
        guard enabled else { return .off }
        switch connection {
        case .apiKey:
            return hasKey ? nil : .missingKey
        case .claudeCode:
            switch claudeCodeStatus {
            case .missing: return .cliMissing
            case .signedOut: return .signedOut
            case .unknown, .signedIn: return nil
            }
        }
    }

    var isReady: Bool { problem == nil }

    /// Cliente listo para usar, o `nil` si falta activación, clave o Claude Code.
    func makeClient() -> (any ClaudeBackend)? {
        guard enabled else { return nil }
        switch connection {
        case .apiKey: return loadKey().map { ClaudeClient(apiKey: $0, model: model.rawValue) }
        case .claudeCode: return locate().map { ClaudeCodeClient(executable: $0, model: model.rawValue) }
        }
    }
}
