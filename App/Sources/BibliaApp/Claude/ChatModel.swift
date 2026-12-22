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

    var turns: [Turn] = []
    var input: String = ""
    var isSending: Bool = false
    var error: String?

    private let settings: ClaudeSettings
    private weak var state: AppState?

    init(settings: ClaudeSettings, state: AppState?) {
        self.settings = settings
        self.state = state
    }

    var canSend: Bool {
        settings.isReady && !isSending && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func clear() { turns.removeAll(); error = nil }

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

    func send() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard settings.isReady, !text.isEmpty, !isSending else { return }
        guard let client = settings.makeClient() else {
            error = ClaudeError.noAPIKey.errorDescription; return
        }
        error = nil
        input = ""
        isSending = true
        turns.append(Turn(role: .user, text: text))
        var reply = Turn(role: .assistant, text: "", isStreaming: true)
        turns.append(reply)
        let replyIndex = turns.count - 1

        let history = turns.prefix(replyIndex).map { ClaudeMessage(role: $0.role, content: $0.text) }

        do {
            try await client.stream(system: systemPrompt(), messages: Array(history), maxTokens: 2048) { [weak self] delta in
                guard let self else { return }
                reply.text += delta
                if self.turns.indices.contains(replyIndex) { self.turns[replyIndex].text = reply.text }
            }
        } catch {
            self.error = (error as? ClaudeError)?.errorDescription ?? error.localizedDescription
            if reply.text.isEmpty, turns.indices.contains(replyIndex) { turns.remove(at: replyIndex) }
        }
        if turns.indices.contains(replyIndex) { turns[replyIndex].isStreaming = false }
        isSending = false
    }
}
