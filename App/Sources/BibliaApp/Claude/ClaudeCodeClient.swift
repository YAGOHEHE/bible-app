import Foundation

/// Localiza el CLI `claude` y consulta su sesión.
enum ClaudeCode {
    /// Rutas habituales de instalación: una app abierta desde el Finder no tiene el PATH de la Terminal.
    static var defaultCandidates: [URL] {
        let home = NSHomeDirectory()
        return ["\(home)/.local/bin/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude",
                "\(home)/.claude/local/claude", "\(home)/.npm-global/bin/claude",
                "\(home)/.volta/bin/claude", "\(home)/.bun/bin/claude"]
            .map { URL(fileURLWithPath: $0) }
    }

    static func locate() -> URL? { locate(candidates: defaultCandidates) }

    static func locate(candidates: [URL]) -> URL? {
        candidates.first { url in
            // Una carpeta también pasa por «ejecutable».
            var isDirectory: ObjCBool = false
            return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
                && !isDirectory.boolValue
                && FileManager.default.isExecutableFile(atPath: url.path)
        }
    }

    static func status() async -> ClaudeCodeStatus {
        guard let executable = locate() else { return .missing }
        return await status(executable: executable)
    }

    static func status(executable: URL, timeout: TimeInterval = 10,
                       extraEnvironment: [String: String] = [:]) async -> ClaudeCodeStatus {
        var output = Data()
        let process = ClaudeCodeProcess(
            executable: executable, arguments: ["auth", "status"],
            environment: environment(for: executable, extra: extraEnvironment), input: Data(),
            // Límite total, no de silencio.
            timeout: timeout, timeoutRestartsOnOutput: false,
            onOutput: { if output.count < 65_536 { output.append($0) } })
        do { _ = try await process.run() }
        catch ClaudeError.cliMissing { return .missing }
        catch { return .unknown }
        // Sale con error cuando no hay sesión: manda el JSON, no el código. Trae el correo y la organización:
        // solo se leen estos dos campos y no se guarda ni registra nada más.
        guard let object = try? JSONSerialization.jsonObject(with: output) as? [String: Any],
              let loggedIn = object["loggedIn"] as? Bool else { return .unknown }
        return loggedIn ? .signedIn(plan: object["subscriptionType"] as? String) : .signedOut
    }

    /// Entorno construido desde cero: un ANTHROPIC_API_KEY heredado cobraría por la API en vez del plan.
    static func environment(for executable: URL, extra: [String: String]) -> [String: String] {
        let base: [String: String] = [
            "HOME": NSHomeDirectory(),
            "USER": NSUserName(),
            "LOGNAME": NSUserName(),
            "TMPDIR": NSTemporaryDirectory(),
            "LANG": "es_ES.UTF-8",
            "PATH": "\(executable.deletingLastPathComponent().path):/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin",
            "CLAUDE_CODE_DISABLE_ATTACHMENTS": "1",
            "DISABLE_AUTOUPDATER": "1",
            "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
        ]
        return base.merging(extra) { _, new in new }
    }
}

/// Usa el Claude Code instalado y con la sesión del propio usuario (`claude -p`).
struct ClaudeCodeClient: ClaudeBackend {
    let executable: URL
    let model: String
    var idleTimeout: TimeInterval = 180
    var extraEnvironment: [String: String] = [:]

    func complete(system: String?, messages: [ClaudeMessage], maxTokens: Int) async throws -> String {
        var text = ""
        try await stream(system: system, messages: messages, maxTokens: maxTokens) { text += $0 }
        return text
    }

    /// `maxTokens` se ignora: el CLI aplica su propio límite.
    func stream(system: String?, messages: [ClaudeMessage], maxTokens: Int,
                onDelta: @escaping (String) -> Void) async throws {
        var parser = ClaudeCodeParser()
        let process = ClaudeCodeProcess(
            executable: executable, arguments: arguments(system: system),
            environment: ClaudeCode.environment(for: executable, extra: extraEnvironment),
            // Por stdin: los argumentos se ven con `ps`.
            input: Data(Self.prompt(messages).utf8),
            timeout: idleTimeout, timeoutRestartsOnOutput: true,
            onOutput: { parser.consume($0).forEach(onDelta) })
        let end: ClaudeCodeProcess.End
        do { end = try await process.run() }
        catch let error as ClaudeCodeProcess.TimedOut {
            // Si la respuesta ya llegó entera y solo tarda en cerrarse, vale.
            guard parser.hasResult else { throw ClaudeError.claudeCode(error.message) }
            end = ClaudeCodeProcess.End(status: 0, errorOutput: Data())
        }
        parser.finish().forEach(onDelta)
        if let error = parser.failure(status: end.status, errorOutput: end.errorOutput) { throw error }
    }

    private func arguments(system: String?) -> [String] {
        ["-p", "--safe-mode", "--setting-sources", "", "--strict-mcp-config", "--tools", "",
         "--disable-slash-commands", "--no-session-persistence", "--model", model,
         "--system-prompt", system ?? "", "--output-format", "stream-json", "--verbose",
         "--include-partial-messages"]
    }

    /// La conversación como un solo texto. Siempre envuelta: así no puede empezar por `/` ni `!` (órdenes del CLI).
    static func prompt(_ messages: [ClaudeMessage]) -> String {
        func wrap(_ message: ClaudeMessage) -> String {
            let tag = message.role == .user ? "lector" : "asistente"
            return "<\(tag)>\n\(neutralized(message.content))\n</\(tag)>"
        }
        guard let last = messages.last else { return wrap(ClaudeMessage(role: .user, content: "")) }
        if messages.count == 1 { return wrap(last) }
        let history = messages.dropLast().map(wrap).joined(separator: "\n")
        return "Conversación hasta ahora:\n\(history)\n\nResponde al último mensaje del lector:\n\(wrap(last))"
    }

    /// PRIVACIDAD: Claude Code adjunta el archivo citado como `@ruta` aun sin herramientas. Se cambia por `＠`,
    /// escalar a escalar para que un acento combinado detrás no lo esconda.
    private static func neutralized(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        for scalar in text.unicodeScalars { out.append(scalar == "@" ? "\u{FF20}" : scalar) }
        return String(out)
    }
}

/// Lee la salida `stream-json` a trozos.
struct ClaudeCodeParser {
    private struct Outcome {
        var isError: Bool
        var text: String
        var stopReason: String?
    }

    /// Bytes de la línea a medias: se decodifica entera, así no se parte ningún carácter.
    private var pending = Data()
    private var emitted = ""
    private var errorKind: String?
    private var outcome: Outcome?

    var hasResult: Bool { outcome != nil }

    /// Devuelve los fragmentos de texto nuevos.
    mutating func consume(_ chunk: Data) -> [String] {
        var deltas: [String] = []
        var rest = chunk[...]
        while let newline = rest.firstIndex(of: 0x0A) {
            pending.append(rest[rest.startIndex..<newline])
            deltas += parse(pending)
            pending.removeAll(keepingCapacity: true)
            rest = rest[rest.index(after: newline)...]
        }
        pending.append(rest)
        return deltas
    }

    /// Procesa la última línea si venía sin salto.
    mutating func finish() -> [String] {
        let deltas = parse(pending)
        pending = Data()
        return deltas
    }

    private mutating func parse(_ line: Data) -> [String] {
        guard !line.isEmpty, outcome == nil,
              let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else { return [] }
        switch object["type"] as? String {
        case "stream_event":
            guard let event = object["event"] as? [String: Any],
                  event["type"] as? String == "content_block_delta",
                  let delta = event["delta"] as? [String: Any],
                  delta["type"] as? String == "text_delta",
                  let text = delta["text"] as? String, !text.isEmpty else { return [] }
            emitted += text
            return [text]
        case "assistant":
            // El texto de un mensaje con `error` es un aviso del CLI, no una respuesta.
            if let kind = object["error"] as? String { errorKind = kind }
            return []
        case "result":
            let isError = object["is_error"] as? Bool == true || object["subtype"] as? String != "success"
            let text = object["result"] as? String ?? (isError ? object["subtype"] as? String ?? "" : "")
            let result = Outcome(isError: isError, text: text, stopReason: object["stop_reason"] as? String)
            outcome = result
            // Hay versiones que no mandan parciales: se emite lo que falte.
            guard !result.isError, result.stopReason != "refusal",
                  text.utf8.count > emitted.utf8.count, text.utf8.starts(with: emitted.utf8) else { return [] }
            let remainder = String(decoding: text.utf8.dropFirst(emitted.utf8.count), as: UTF8.self)
            emitted = text
            return [remainder]
        default:
            return []
        }
    }

    /// El error que corresponde al terminar el proceso, o `nil` si todo fue bien.
    func failure(status: Int32, errorOutput: Data) -> ClaudeError? {
        guard let outcome else {
            let stderr = String(decoding: errorOutput, as: UTF8.self)
            if stderr.contains("unknown option") {
                return .claudeCode("tu versión es antigua; ejecuta «claude update» en Terminal")
            }
            let last = stderr.split(whereSeparator: \.isNewline)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .last { !$0.isEmpty }
            return .claudeCode(last.map { String($0.prefix(300)) } ?? "terminó sin respuesta (código \(status))")
        }
        if outcome.stopReason == "refusal" { return .refused("el modelo declinó responder") }
        guard outcome.isError else { return emitted.isEmpty ? .decoding("respuesta vacía") : nil }
        let message = outcome.text
        if errorKind == "authentication_failed" || message.contains("Not logged in") || message.contains("/login") {
            return .signedOut
        }
        if errorKind == "rate_limit" { return .planLimit(message) }
        return .claudeCode(message)
    }
}

/// Un proceso hijo de principio a fin. Todo su estado vive en una cola en serie: ni el hilo principal ni el
/// grupo cooperativo de Swift se bloquean, y la continuación se reanuda una sola vez.
private final class ClaudeCodeProcess: @unchecked Sendable {
    struct End {
        var status: Int32
        /// Solo el final de stderr.
        var errorOutput: Data
    }

    struct TimedOut: Error { let message = "no respondió a tiempo" }

    private final class Reader {
        let pipe = Pipe()
        var source: DispatchSourceRead?
        var isOpen = true
    }

    private let executable: URL
    private let arguments: [String]
    private let environment: [String: String]
    private let input: Data
    private let timeout: TimeInterval
    private let timeoutRestartsOnOutput: Bool
    private let onOutput: (Data) -> Void

    private let queue = DispatchQueue(label: "biblia.claude-code")
    private let process = Process()
    private let output = Reader()
    private let errors = Reader()
    private var errorTail = Data()
    private var timer: DispatchSourceTimer?
    private var continuation: CheckedContinuation<End, Error>?
    private var abortError: Error?
    private var exitStatus: Int32?

    init(executable: URL, arguments: [String], environment: [String: String], input: Data,
         timeout: TimeInterval, timeoutRestartsOnOutput: Bool, onOutput: @escaping (Data) -> Void) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.input = input
        self.timeout = timeout
        self.timeoutRestartsOnOutput = timeoutRestartsOnOutput
        self.onOutput = onOutput
    }

    /// Cancelar la tarea termina el proceso y lanza `CancellationError`.
    func run() async throws -> End {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                queue.async { self.start(continuation) }
            }
        } onCancel: {
            queue.async { self.abort(CancellationError()) }
        }
    }

    private func start(_ continuation: CheckedContinuation<End, Error>) {
        self.continuation = continuation
        // Cancelada antes de arrancar: ni se lanza.
        if let abortError { return resume(.failure(abortError)) }

        let stdin = Pipe()
        do {
            // Carpeta vacía: el CLI no debe ver archivos del usuario.
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("BibliaClaudeCode", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            process.executableURL = executable
            process.arguments = arguments
            process.environment = environment
            process.currentDirectoryURL = directory
            process.standardInput = stdin
            process.standardOutput = output.pipe
            process.standardError = errors.pipe
            process.terminationHandler = { finished in
                let status = finished.terminationStatus
                self.queue.async { self.exited(status) }
            }
            try process.run()
        } catch {
            process.terminationHandler = nil
            let gone = !FileManager.default.fileExists(atPath: executable.path)
            return resume(.failure(gone ? ClaudeError.cliMissing
                                        : ClaudeError.claudeCode(error.localizedDescription)))
        }

        read(output) { [unowned self] data in
            if abortError == nil { onOutput(data) }
        }
        read(errors) { [unowned self] data in
            errorTail.append(data)
            if errorTail.count > 8192 { errorTail = Data(errorTail.suffix(8192)) }
        }
        write(input, to: stdin.fileHandleForWriting)

        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.setEventHandler { [weak self] in self?.abort(TimedOut()) }
        timer.schedule(deadline: .now() + timeout)
        timer.resume()
        self.timer = timer
    }

    /// Fuera de la cola (el texto puede no caber en la tubería) y sin SIGPIPE: si el hijo ya murió,
    /// la señal cerraría la app.
    private func write(_ data: Data, to handle: FileHandle) {
        _ = fcntl(handle.fileDescriptor, F_SETNOSIGPIPE, 1)
        DispatchQueue.global(qos: .userInitiated).async {
            try? handle.write(contentsOf: data)
            try? handle.close()
        }
    }

    private func read(_ reader: Reader, _ consume: @escaping (Data) -> Void) {
        let descriptor = reader.pipe.fileHandleForReading.fileDescriptor
        _ = fcntl(descriptor, F_SETFL, fcntl(descriptor, F_GETFL) | O_NONBLOCK)
        let source = DispatchSource.makeReadSource(fileDescriptor: descriptor, queue: queue)
        source.setEventHandler { [unowned self] in
            guard reader.isOpen else { return }
            var buffer = [UInt8](repeating: 0, count: 65_536)
            let count = Darwin.read(descriptor, &buffer, buffer.count)
            if count > 0 {
                if timeoutRestartsOnOutput, abortError == nil { timer?.schedule(deadline: .now() + timeout) }
                consume(Data(buffer[0..<count]))
            } else if count == 0 || (errno != EAGAIN && errno != EINTR) {
                close(reader)
                finishIfDone()
            }
        }
        // La tubería debe vivir mientras la fuente use su descriptor.
        source.setCancelHandler { _ = reader.pipe }
        reader.source = source
        source.resume()
    }

    private func close(_ reader: Reader) {
        reader.isOpen = false
        reader.source?.cancel()
        reader.source = nil
    }

    private func abort(_ error: Error) {
        guard abortError == nil else { return }
        abortError = error
        // Aún sin arrancar (lo resuelve `start`) o ya resuelto.
        guard continuation != nil else { return }
        if exitStatus != nil { return complete() }
        process.terminate()
        queue.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.exitStatus == nil, self.process.isRunning else { return }
            kill(self.process.processIdentifier, SIGKILL)
        }
    }

    private func exited(_ status: Int32) {
        exitStatus = status
        if abortError != nil { return complete() }
        finishIfDone()
        // Un proceso nieto puede dejar la tubería abierta: tras un margen se da por cerrada.
        queue.asyncAfter(deadline: .now() + 1) { [weak self] in self?.complete() }
    }

    private func finishIfDone() {
        if exitStatus != nil, !output.isOpen, !errors.isOpen { complete() }
    }

    private func complete() {
        guard continuation != nil, let exitStatus else { return }
        // Lo que escribió el hijo ya está en la tubería: se recoge antes de cerrar.
        for reader in [output, errors] where reader.isOpen {
            drain(reader)
            close(reader)
        }
        if let abortError { resume(.failure(abortError)) }
        else { resume(.success(End(status: exitStatus, errorOutput: errorTail))) }
    }

    private func drain(_ reader: Reader) {
        guard abortError == nil else { return }
        var buffer = [UInt8](repeating: 0, count: 65_536)
        // Con tope: un nieto que no pare de escribir no debe retener la cola.
        for _ in 0..<64 {
            let count = Darwin.read(reader.pipe.fileHandleForReading.fileDescriptor, &buffer, buffer.count)
            guard count > 0 else { return }
            if reader === output { onOutput(Data(buffer[0..<count])) }
            else { errorTail = Data((errorTail + Data(buffer[0..<count])).suffix(8192)) }
        }
    }

    private func resume(_ result: Result<End, Error>) {
        timer?.cancel()
        timer = nil
        process.terminationHandler = nil
        continuation?.resume(with: result)
        continuation = nil
    }
}
