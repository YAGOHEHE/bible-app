import Foundation
import Observation
import BibliaCore

/// Estado del chatbot de estudio bíblico (opcional, con Claude).
@Observable
@MainActor
final class ChatModel {
    struct Turn: Identifiable, Hashable {
        let id = UUID()
        var role: ClaudeMessage.Role
        var text: String
        var isStreaming: Bool = false
    }

    /// Fragmentos de la respuesta conforme llegan. Cancelar a quien los consume corta también la petición.
    typealias Transport = (_ system: String, _ messages: [ClaudeMessage]) -> AsyncThrowingStream<String, Error>

    /// Sirve para las dos conexiones (clave API y Claude Code).
    static let notConfigured = "Claude no está configurado. Revisa Ajustes → Claude."

    var turns: [Turn] = []
    var input: String = ""
    private(set) var isSending: Bool = false
    var error: String?

    private weak var state: AppState?
    private let isReady: () -> Bool
    private let makeTransport: () -> Transport?
    @ObservationIgnored private var sendTask: Task<Void, Never>?

    convenience init(settings: ClaudeSettings, state: AppState?) {
        self.init(state: state, isReady: { settings.isReady },
                  makeTransport: { settings.makeClient().map(ChatModel.transport) })
    }

    /// Inicializador con las dependencias sueltas: los tests lo usan sin red ni Llavero.
    init(state: AppState?, isReady: @escaping () -> Bool, makeTransport: @escaping () -> Transport?) {
        self.state = state
        self.isReady = isReady
        self.makeTransport = makeTransport
    }

    nonisolated private static func transport(_ client: any ClaudeBackend) -> Transport {
        { system, messages in
            AsyncThrowingStream { continuation in
                let task = Task {
                    do {
                        try await client.stream(system: system, messages: messages, maxTokens: 2048) {
                            continuation.yield($0)
                        }
                        continuation.finish()
                    } catch {
                        continuation.finish(throwing: error)
                    }
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }
    }

    var canSend: Bool {
        isReady() && !isSending && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    var canClear: Bool { !turns.isEmpty && !isSending }
    var canRetry: Bool { error != nil && !isSending && ChatLogic.retryTurns(turns) != nil }

    func clear() {
        guard !isSending else { return }
        turns.removeAll(); error = nil
    }

    /// Contexto del pasaje actual, para que «explícame este capítulo» funcione sin que el usuario lo escriba.
    private func systemPrompt() -> String {
        var ctx = ""
        if let s = state, s.load == .ready {
            let book = s.bookNames.first(where: { $0.book == s.book })?.name ?? "libro \(s.book)"
            ctx = "\n\nEl lector tiene abierto ahora: \(book) capítulo \(s.chapter) (versión \(s.translationId))."
        }
        return """
        Eres un asistente de estudio bíblico integrado en la app de lectura «Biblia». Ayudas a entender \
        la Escritura: contexto histórico y literario, significado de palabras, hilos temáticos, y \
        aplicación práctica. Respondes en el idioma del usuario (por defecto español), de forma clara y breve. \
        Cuando menciones un versículo, incluye su referencia (p. ej. «Juan 3:16»). Eres respetuoso con las \
        distintas tradiciones cristianas y, cuando un punto sea debatido entre ellas, lo señalas en vez de \
        imponer una sola postura. No inventes versículos ni citas: si no estás seguro, dilo.\(ctx)
        """
    }

    /// Envía `question` (una sugerencia) o, si es `nil`, lo escrito en el campo.
    /// Devuelve la tarea de la respuesta, o `nil` si no se envió nada.
    @discardableResult
    func send(_ question: String? = nil) -> Task<Void, Never>? {
        let text = (question ?? input).trimmingCharacters(in: .whitespacesAndNewlines)
        guard isReady(), !text.isEmpty, !isSending else { return nil }
        guard let transport = makeTransport() else {
            error = ChatModel.notConfigured; return nil
        }
        if question == nil { input = "" }
        turns.append(Turn(role: .user, text: text))
        return respond(using: transport)
    }

    /// Vuelve a pedir la respuesta a la última pregunta, sin repetirla en la conversación.
    @discardableResult
    func retry() -> Task<Void, Never>? {
        guard isReady(), !isSending, let kept = ChatLogic.retryTurns(turns) else { return nil }
        guard let transport = makeTransport() else {
            error = ChatModel.notConfigured; return nil
        }
        turns = kept
        return respond(using: transport)
    }

    /// Para la respuesta en curso; lo ya recibido se conserva.
    func stop() { sendTask?.cancel() }

    private func respond(using transport: Transport) -> Task<Void, Never> {
        error = nil
        isSending = true
        let history = turns.map { ClaudeMessage(role: $0.role, content: $0.text) }
        let reply = Turn(role: .assistant, text: "", isStreaming: true)
        turns.append(reply)
        let stream = transport(systemPrompt(), history)

        let task = Task { [weak self] in
            do {
                for try await delta in stream {
                    self?.append(delta, to: reply.id)
                }
            } catch {
                // Parar no es un fallo (URLSession lo comunica como error de red).
                if !Task.isCancelled {
                    self?.error = (error as? ClaudeError)?.errorDescription ?? error.localizedDescription
                }
            }
            self?.finish(reply.id)
        }
        sendTask = task
        return task
    }

    private func append(_ delta: String, to id: UUID) {
        guard let i = turns.firstIndex(where: { $0.id == id }) else { return }
        turns[i].text += delta
    }

    private func finish(_ id: UUID) {
        if let i = turns.firstIndex(where: { $0.id == id }) {
            if turns[i].text.isEmpty { turns.remove(at: i) } else { turns[i].isStreaming = false }
        }
        isSending = false
        sendTask = nil
    }
}

/// Lógica pura del asistente.
enum ChatLogic {
    /// Preguntas de arranque para el capítulo abierto. Son plantillas locales: no se consulta a Claude.
    static func suggestions(book: String, chapter: Int) -> [String] {
        ["Resume \(book) \(chapter) en tres ideas",
         "¿Cuál es el contexto de \(book) \(chapter)?",
         "¿Qué palabras clave tiene \(book) \(chapter)?"]
    }

    /// La conversación hasta la última pregunta (sin la respuesta a medias), o `nil` si no hay pregunta.
    static func retryTurns(_ turns: [ChatModel.Turn]) -> [ChatModel.Turn]? {
        guard let last = turns.lastIndex(where: { $0.role == .user }) else { return nil }
        return Array(turns[...last])
    }

    /// «## Título» → «**Título**»: el Markdown en línea no entiende títulos y dejaría las almohadillas a la vista.
    static func headingsAsBold(_ text: String) -> String {
        text.components(separatedBy: "\n").map { line in
            guard let mark = line.range(of: #"^#{1,6}\s+"#, options: .regularExpression) else { return line }
            let title = line[mark.upperBound...].replacingOccurrences(of: "**", with: "").trimmingCharacters(in: .whitespaces)
            return title.isEmpty ? "" : "**\(title)**"
        }.joined(separator: "\n")
    }

    /// Markdown en línea (negrita, cursiva…) conservando saltos y párrafos; si no se entiende, el texto tal cual.
    /// Los enlaces quedan como texto: la respuesta no debe poder abrir direcciones.
    static func markdown(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        guard var out = try? AttributedString(markdown: headingsAsBold(text), options: options) else { return AttributedString(text) }
        for range in out.runs.filter({ $0.link != nil }).map(\.range) { out[range].link = nil }
        return out
    }
}
