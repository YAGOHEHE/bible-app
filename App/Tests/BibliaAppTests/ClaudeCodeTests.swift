import Testing
import Foundation
@testable import BibliaApp

/// El `claude` de estas pruebas es un guion de shell: nunca se ejecuta el real.
@Suite(.serialized) final class ClaudeCodeTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("cc-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    // MARK: ayudas

    private func file(_ name: String) -> URL { folder.appendingPathComponent(name) }

    private func fake(_ body: String, name: String = "claude") throws -> URL {
        let url = file(name)
        try "#!/bin/sh\nD='\(folder.path)'\n\(body)\n".write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        return url
    }

    /// Guion que consume stdin y vuelca las líneas dadas.
    private func replying(_ lines: [String], then tail: String = "") throws -> URL {
        try lines.joined(separator: "\n").appending("\n")
            .write(to: file("out.jsonl"), atomically: true, encoding: .utf8)
        return try fake("cat >/dev/null\ncat \"$D/out.jsonl\"\n\(tail)")
    }

    private func delta(_ text: String) -> String {
        #"{"type":"stream_event","event":{"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"\#(text)"}}}"#
    }

    private func result(_ text: String, isError: Bool = false, stop: String = "end_turn") -> String {
        #"{"type":"result","subtype":"success","is_error":\#(isError),"stop_reason":"\#(stop)","result":"\#(text)"}"#
    }

    private func synthetic(_ error: String) -> String {
        #"{"type":"assistant","message":{"model":"<synthetic>","content":[{"type":"text","text":"aviso"}]},"error":"\#(error)"}"#
    }

    private func client(_ url: URL, idle: TimeInterval = 20) -> ClaudeCodeClient {
        ClaudeCodeClient(executable: url, model: "modelo-x", idleTimeout: idle)
    }

    private let question = [ClaudeMessage(role: .user, content: "Hola")]

    private func run(_ url: URL, idle: TimeInterval = 20,
                     messages: [ClaudeMessage]? = nil) async -> (deltas: [String], error: Error?) {
        var deltas: [String] = []
        do {
            try await client(url, idle: idle).stream(system: nil, messages: messages ?? question,
                                                     maxTokens: 10) { deltas.append($0) }
            return (deltas, nil)
        } catch {
            return (deltas, error)
        }
    }

    private func assertError(_ url: URL, _ expected: String, idle: TimeInterval = 20,
                             at: SourceLocation = #_sourceLocation) async {
        let error = await run(url, idle: idle).error
        #expect(error.map { "\($0)" } == expected, sourceLocation: at)
    }

    /// Espera a que el guion anote su pid.
    private func pid() async throws -> pid_t {
        for _ in 0..<500 {
            if let text = try? String(contentsOf: file("pid"), encoding: .utf8),
               let pid = pid_t(text.trimmingCharacters(in: .whitespacesAndNewlines)) { return pid }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        throw CocoaError(.fileNoSuchFile)
    }

    // MARK: texto enviado

    @Test func promptDeUnMensajeNeutralizaArrobasYBarras() {
        let text = ClaudeCodeClient.prompt([ClaudeMessage(role: .user, content: "/clear @/etc/hosts @\u{301}x")])
        #expect(text == "<lector>\n/clear ＠/etc/hosts ＠\u{301}x\n</lector>")
        #expect(!text.unicodeScalars.contains("@"))
        #expect(ClaudeCodeClient.prompt([ClaudeMessage(role: .user, content: "!ls")]).hasPrefix("<lector>"))
    }

    @Test func promptDeUnaConversacion() {
        let text = ClaudeCodeClient.prompt([
            ClaudeMessage(role: .user, content: "a@b"),
            ClaudeMessage(role: .assistant, content: "@c"),
            ClaudeMessage(role: .user, content: "d"),
        ])
        #expect(text == """
        Conversación hasta ahora:
        <lector>
        a＠b
        </lector>
        <asistente>
        ＠c
        </asistente>

        Responde al último mensaje del lector:
        <lector>
        d
        </lector>
        """)
    }

    @Test func argumentosEntornoCarpetaYEntradaQueRecibeElHijo() async throws {
        setenv("ANTHROPIC_API_KEY", "clave-que-no-debe-llegar", 1)
        defer { unsetenv("ANTHROPIC_API_KEY") }
        try (result("ok") + "\n").write(to: file("out.jsonl"), atomically: true, encoding: .utf8)
        let url = try fake("""
        printf '%s\\0' "$@" > "$D/args"
        /usr/bin/env > "$D/env"
        pwd > "$D/cwd"
        cat > "$D/stdin"
        cat "$D/out.jsonl"
        """)
        var cli = client(url)
        cli.extraEnvironment = ["EXTRA": "1"]
        let answer = try await cli.complete(system: "sistema", messages: question, maxTokens: 1)
        #expect(answer == "ok")

        let args = try String(contentsOf: file("args"), encoding: .utf8).components(separatedBy: "\0").dropLast()
        #expect(Array(args) == [
            "-p", "--safe-mode", "--setting-sources", "", "--strict-mcp-config", "--tools", "",
            "--disable-slash-commands", "--no-session-persistence", "--model", "modelo-x",
            "--system-prompt", "sistema", "--output-format", "stream-json", "--verbose",
            "--include-partial-messages"])

        var env: [String: String] = [:]
        for line in try String(contentsOf: file("env"), encoding: .utf8).split(separator: "\n") {
            let parts = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            env[String(parts[0])] = parts.count > 1 ? String(parts[1]) : ""
        }
        #expect(env["ANTHROPIC_API_KEY"] == nil)
        let expected: Set = ["HOME", "USER", "LOGNAME", "TMPDIR", "LANG", "PATH", "EXTRA",
                             "CLAUDE_CODE_DISABLE_ATTACHMENTS", "DISABLE_AUTOUPDATER",
                             "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"]
        // El shell y macOS añaden las suyas.
        #expect(Set(env.keys).subtracting(["PWD", "SHLVL", "_", "OLDPWD", "__CF_USER_TEXT_ENCODING"]) == expected)
        #expect(env["CLAUDE_CODE_DISABLE_ATTACHMENTS"] == "1")
        #expect(env["LANG"] == "es_ES.UTF-8")
        #expect(env["PATH"] == "\(folder.path):/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin")

        let cwd = try String(contentsOf: file("cwd"), encoding: .utf8)
        #expect(cwd.hasSuffix("/BibliaClaudeCode\n"))
        #expect(try String(contentsOf: file("stdin"), encoding: .utf8) == "<lector>\nHola\n</lector>")
    }

    // MARK: lectura de la salida

    @Test func fragmentosEnOrdenYSinElPensamiento() async throws {
        let thinking = #"{"type":"stream_event","event":{"type":"content_block_delta","delta":{"type":"thinking_delta","thinking":"mmm"}}}"#
        let url = try replying(["no es JSON", #"{"type":"otro"}"#, thinking, delta("uno "), delta("dos "),
                                delta("tres"), result("uno dos tres")])
        let out = await run(url)
        #expect(out.error == nil)
        #expect(out.deltas == ["uno ", "dos ", "tres"])
    }

    @Test func lineasYCaracteresPartidosEntreTrozos() {
        let data = Data((delta("canción") + "\n" + result("canción")).utf8)
        // Cada corte posible, incluido el de en medio de la «ó».
        for cut in 0...data.count {
            var parser = ClaudeCodeParser()
            var text = parser.consume(Data(data.prefix(cut)))
            text += parser.consume(Data(data.dropFirst(cut)))
            text += parser.finish()
            #expect(text == ["canción"], "corte \(cut)")
            #expect(parser.failure(status: 0, errorOutput: Data()) == nil)
        }
    }

    @Test func emiteElRestoSiFaltanParciales() async throws {
        let partial = await run(try replying([delta("Ho"), result("Hola")]))
        #expect(partial.deltas == ["Ho", "la"])
        let none = await run(try replying([result("Entero")]))
        #expect(none.deltas == ["Entero"])
    }

    @Test func ultimaLineaSinSalto() async throws {
        try result("fin").write(to: file("out.jsonl"), atomically: true, encoding: .utf8)
        let out = await run(try fake("cat >/dev/null\ncat \"$D/out.jsonl\""))
        #expect(out.deltas == ["fin"])
        #expect(out.error == nil)
    }

    // MARK: errores

    @Test func cadaErrorDelResultado() async throws {
        let cases: [([String], String)] = [
            ([synthetic("authentication_failed"), result("x", isError: true)], "signedOut"),
            ([result("Not logged in · Please run /login", isError: true)], "signedOut"),
            ([synthetic("rate_limit"), result("vuelve luego", isError: true)], "planLimit(\"vuelve luego\")"),
            ([synthetic("server_error"), result("caído", isError: true)], "claudeCode(\"caído\")"),
            ([result("no", stop: "refusal")], "refused(\"el modelo declinó responder\")"),
            ([result("")], "decoding(\"respuesta vacía\")"),
        ]
        for (lines, expected) in cases {
            let out = await run(try replying(lines))
            #expect(out.error.map { "\($0)" } == expected)
            #expect(out.deltas == [], "\(expected)")
        }
    }

    @Test func sinResultado() async throws {
        await assertError(try fake("echo primero >&2; echo '  último fallo  ' >&2; echo >&2; exit 3"),
                          "claudeCode(\"último fallo\")")
        await assertError(try fake("exit 7"), "claudeCode(\"terminó sin respuesta (código 7)\")")
        await assertError(try fake("echo \"error: unknown option '--safe-mode'\" >&2; exit 1"),
                          "claudeCode(\"tu versión es antigua; ejecuta «claude update» en Terminal\")")
        await assertError(try fake("printf '%0400d' 0 >&2; exit 1"),
                          "claudeCode(\"\(String(repeating: "0", count: 300))\")")
    }

    @Test func ejecutableDesaparecido() async {
        await assertError(file("no-existe"), "cliMissing")
    }

    // MARK: proceso

    @Test func muchoStderrYPreguntaEnormeNoSeBloquean() async throws {
        try (result("ok") + "\n").write(to: file("out.jsonl"), atomically: true, encoding: .utf8)
        // Llena stderr antes de leer stdin: sin lectura simultánea se quedaría parado.
        let url = try fake("""
        head -c 200000 /dev/zero >&2
        cat > "$D/stdin"
        cat "$D/out.jsonl"
        """)
        let long = String(repeating: "a", count: 300_000)
        let out = await run(url, messages: [ClaudeMessage(role: .user, content: long)])
        #expect(out.error == nil)
        #expect(out.deltas == ["ok"])
        #expect(try Data(contentsOf: file("stdin")).count > 300_000)
    }

    @Test func hijoQueSaleSinLeerStdin() async throws {
        let long = String(repeating: "a", count: 300_000)
        let out = await run(try fake("exit 2"), messages: [ClaudeMessage(role: .user, content: long)])
        #expect(out.error.map { "\($0)" } == "claudeCode(\"terminó sin respuesta (código 2)\")")
    }

    @Test func nietoQueRetieneLaTuberiaNoBloquea() async throws {
        let out = await run(try replying([result("ok")], then: "sleep 4 &"))
        #expect(out.error == nil)
        #expect(out.deltas == ["ok"])
    }

    private func assertCancellation(_ script: String, at: SourceLocation = #_sourceLocation) async throws {
        try? FileManager.default.removeItem(at: file("pid"))
        let cli = client(try fake(script))
        let messages = question
        let task = Task { try await cli.complete(system: nil, messages: messages, maxTokens: 1) }
        let child = try await pid()
        let start = Date()
        task.cancel()
        do {
            _ = try await task.value
            Issue.record("debía cancelarse", sourceLocation: at)
        } catch {
            #expect(error is CancellationError, "\(error)", sourceLocation: at)
        }
        #expect(Date().timeIntervalSince(start) < 4, sourceLocation: at)
        #expect(kill(child, 0) == -1, "el hijo sigue vivo", sourceLocation: at)
    }

    @Test func cancelarTerminaElHijo() async throws {
        try await assertCancellation("echo $$ > \"$D/pid\"; exec sleep 30")
    }

    @Test func cancelarMataAlHijoQueIgnoraLaSenal() async throws {
        try await assertCancellation("trap '' TERM; echo $$ > \"$D/pid\"; exec sleep 30")
    }

    @Test func canceladaAntesDeLanzarNoArranca() async throws {
        let cli = client(try fake("touch \"$D/arrancado\""))
        let messages = question
        let task = Task {
            while !Task.isCancelled { await Task.yield() }
            return try await cli.complete(system: nil, messages: messages, maxTokens: 1)
        }
        task.cancel()
        do {
            _ = try await task.value
            Issue.record("debía cancelarse")
        } catch {
            #expect(error is CancellationError, "\(error)")
        }
        #expect(!FileManager.default.fileExists(atPath: file("arrancado").path))
    }

    @Test func sinSalidaDemasiadoTiempo() async throws {
        let url = try fake("echo $$ > \"$D/pid\"; exec sleep 30")
        await assertError(url, "claudeCode(\"no respondió a tiempo\")", idle: 1)
        let child = try await pid()
        #expect(kill(child, 0) == -1)
    }

    // MARK: sesión y localización

    @Test func estadoEnSusCuatroResultados() async throws {
        func status(_ body: String, timeout: TimeInterval = 5) async throws -> ClaudeCodeStatus {
            await ClaudeCode.status(executable: try fake(body), timeout: timeout)
        }
        let signedIn = try await status(#"""
        [ "$1 $2" = "auth status" ] && echo '{"loggedIn":true,"subscriptionType":"team","email":"x"}'
        """#)
        #expect(signedIn == .signedIn(plan: "team"))
        let signedOut = try await status(#"echo '{"loggedIn":false}'; exit 1"#)
        #expect(signedOut == .signedOut)
        let garbled = try await status("echo vaya")
        #expect(garbled == .unknown)
        let slow = try await status("exec sleep 30", timeout: 0.5)
        #expect(slow == .unknown)
    }

    @Test func localizaElPrimerEjecutableEnOrden() throws {
        let plain = file("sin-permiso")
        try "x".write(to: plain, atomically: true, encoding: .utf8)
        let first = try fake("", name: "a")
        let second = try fake("", name: "b")
        #expect(ClaudeCode.locate(candidates: [file("nada"), folder, plain, first, second]) == first)
        #expect(ClaudeCode.locate(candidates: [second, first]) == second)
        #expect(ClaudeCode.locate(candidates: [plain]) == nil)
        let home = NSHomeDirectory()
        #expect(ClaudeCode.defaultCandidates.map(\.path) == [
            "\(home)/.local/bin/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude",
            "\(home)/.claude/local/claude", "\(home)/.npm-global/bin/claude",
            "\(home)/.volta/bin/claude", "\(home)/.bun/bin/claude"])
    }
}
