import Testing
import Foundation
@testable import BibliaApp

/// Comprobación falsa de Claude Code: no responde hasta que el test llama a `answer`.
private actor Gate {
    private(set) var calls = 0
    private var waiting: CheckedContinuation<ClaudeCodeStatus, Never>?
    func status() async -> ClaudeCodeStatus {
        calls += 1
        return await withCheckedContinuation { waiting = $0 }
    }
    func answer(_ status: ClaudeCodeStatus) async {
        while waiting == nil { await Task.yield() }
        waiting?.resume(returning: status)
        waiting = nil
    }
}

/// Preferencias de usar y tirar.
private struct TempDefaults {
    let name = "cc-\(UUID().uuidString)"
    let defaults: UserDefaults
    init() { defaults = UserDefaults(suiteName: name)! }
    func remove() { defaults.removePersistentDomain(forName: name) }
}

@MainActor private func settings(_ d: UserDefaults, offers: Bool = true, key: String? = nil,
                                 status: ClaudeCodeStatus = .missing, gate: Gate? = nil) -> ClaudeSettings {
    ClaudeSettings(defaults: d, offersClaudeCode: offers,
                   status: { if let gate { return await gate.status() }; return status },
                   locate: { URL(fileURLWithPath: "/usr/local/bin/claude") },
                   loadKey: { key })
}

@Suite @MainActor struct ClaudeConnectionTests {

    @Test func apagadoYClaveAPI() {
        let s = TempDefaults(); defer { s.remove() }
        let c = settings(s.defaults)
        #expect(c.problem == .off && !c.isReady)
        #expect(c.makeClient() == nil)
        c.enabled = true
        #expect(c.connection == .apiKey)
        #expect(c.problem == .missingKey)
        #expect(c.makeClient() == nil)
        let k = settings(s.defaults, key: "sk-test")
        #expect(k.problem == nil && k.isReady)
        #expect(k.makeClient() is ClaudeClient)
    }

    @Test(arguments: [(ClaudeCodeStatus.missing, ClaudeProblem.cliMissing as ClaudeProblem?),
                      (.signedOut, .signedOut), (.signedIn(plan: "team"), nil)])
    func estadosDeClaudeCode(status: ClaudeCodeStatus, problem: ClaudeProblem?) async {
        let s = TempDefaults(); defer { s.remove() }
        let c = settings(s.defaults, status: status)
        c.enabled = true
        c.connection = .claudeCode
        #expect(c.claudeCodeStatus == .unknown)
        #expect(c.problem == nil)   // sin comprobar cuenta como listo
        await c.claudeCodeCheck?.value
        #expect(c.claudeCodeStatus == status)
        #expect(c.problem == problem)
        #expect(c.makeClient() is ClaudeCodeClient)
    }

    @Test func sinOfrecerloSiempreEsLaClave() {
        let s = TempDefaults(); defer { s.remove() }
        s.defaults.set(true, forKey: "claude.enabled")
        s.defaults.set("claudeCode", forKey: "claude.connection")
        let c = settings(s.defaults, offers: false, key: "sk-test")
        #expect(c.connection == .apiKey)
        #expect(c.claudeCodeCheck == nil)
        #expect(c.makeClient() is ClaudeClient)
        c.connection = .claudeCode
        #expect(c.connection == .apiKey)
    }

    @Test func seGuardaLaConexion() {
        let s = TempDefaults(); defer { s.remove() }
        let c = settings(s.defaults)
        c.enabled = true
        c.connection = .claudeCode
        let again = settings(s.defaults)
        #expect(again.enabled && again.connection == .claudeCode)
        #expect(again.claudeCodeCheck != nil)   // comprueba al arrancar
    }

    @Test func noCompruebaApagadoNiConClave() {
        let s = TempDefaults(); defer { s.remove() }
        let c = settings(s.defaults)
        c.connection = .claudeCode          // apagado
        c.refreshClaudeCode()
        #expect(c.claudeCodeCheck == nil)
        c.connection = .apiKey
        c.enabled = true
        c.refreshClaudeCode()
        #expect(c.claudeCodeCheck == nil)
    }

    @Test func unaSolaComprobacionYLaTardiaSeDescarta() async {
        let s = TempDefaults(); defer { s.remove() }
        let gate = Gate()
        let c = settings(s.defaults, gate: gate)
        c.enabled = true
        c.connection = .claudeCode
        c.refreshClaudeCode()
        let check = c.claudeCodeCheck
        c.connection = .apiKey
        await gate.answer(.signedOut)
        await check?.value
        #expect(await gate.calls == 1)
        #expect(c.claudeCodeStatus == .unknown)
        #expect(c.claudeCodeCheck == nil)
    }
}
