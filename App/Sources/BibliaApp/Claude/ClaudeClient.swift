import Foundation

/// Modelos de Claude ofrecidos en Ajustes.
enum ClaudeModel: String, CaseIterable, Identifiable {
    case sonnet = "claude-sonnet-5-6"
    case haiku = "claude-haiku-5-5"
    case opus = "claude-opus-5-6"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .sonnet: return "Sonnet 5.6 (equilibrio)"
        case .haiku: return "Haiku 5.5 (económico)"
        case .opus: return "Opus 5.6 (máxima calidad)"
        }
    }
}

struct ClaudeMessage: Codable, Hashable {
    enum Role: String, Codable { case user, assistant }
    var role: Role
    var content: String
}

enum ClaudeError: LocalizedError {
    case noAPIKey
    case http(Int, String)
    case network(String)
    case decoding(String)
    case refused(String)
    // Claude Code
    case cliMissing
    case signedOut
    case planLimit(String)
    case claudeCode(String)

    var errorDescription: String? {
        switch self {
        case .noAPIKey: return "No hay clave API. Añádela en Ajustes → Claude."
        case .http(let code, let msg): return "Error \(code) de la API de Claude: \(msg)"
        case .network(let m): return "Error de red: \(m)"
        case .decoding(let m): return "Respuesta inesperada de la API: \(m)"
        case .refused(let m): return "La solicitud fue rechazada: \(m)"
        case .cliMissing: return "No se encuentra Claude Code en este Mac. Instálalo o usa una clave API en Ajustes → Claude."
        case .signedOut: return "Claude Code no tiene la sesión iniciada. Abre Terminal y ejecuta: claude auth login"
        case .planLimit(let m): return "Has llegado al límite de tu plan de Claude. \(m)"
        case .claudeCode(let m): return "Claude Code no pudo responder: \(m)"
        }
    }
}

/// Cliente mínimo de la API de Mensajes de Anthropic sobre URLSession (no hay SDK de Swift oficial).
struct ClaudeClient: ClaudeBackend {
    let apiKey: String
    let model: String
    var apiVersion = "2023-06-01"
    var endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    private func request(body: [String: Any], stream: Bool) throws -> URLRequest {
        guard !apiKey.isEmpty else { throw ClaudeError.noAPIKey }
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = stream ? 120 : 60
        return req
    }

    private func body(system: String?, messages: [ClaudeMessage], maxTokens: Int, stream: Bool) -> [String: Any] {
        var b: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "messages": messages.map { ["role": $0.role.rawValue, "content": $0.content] },
        ]
        if let system, !system.isEmpty { b["system"] = system }
        if stream { b["stream"] = true }
        return b
    }

    // MARK: no streaming (para generar planes: se necesita el JSON completo)

    func complete(system: String?, messages: [ClaudeMessage], maxTokens: Int = 4096) async throws -> String {
        let req = try request(body: body(system: system, messages: messages, maxTokens: maxTokens, stream: false),
                              stream: false)
        let (data, resp): (Data, URLResponse)
        do { (data, resp) = try await URLSession.shared.data(for: req) }
        catch { throw ClaudeError.network(error.localizedDescription) }
        guard let http = resp as? HTTPURLResponse else { throw ClaudeError.network("sin respuesta HTTP") }
        guard (200..<300).contains(http.statusCode) else {
            throw ClaudeError.http(http.statusCode, Self.errorMessage(from: data))
        }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ClaudeError.decoding("JSON no válido")
        }
        if let stop = obj["stop_reason"] as? String, stop == "refusal" {
            throw ClaudeError.refused("el modelo declinó responder")
        }
        let blocks = (obj["content"] as? [[String: Any]]) ?? []
        let text = blocks.compactMap { $0["type"] as? String == "text" ? $0["text"] as? String : nil }.joined()
        guard !text.isEmpty else { throw ClaudeError.decoding("respuesta vacía") }
        return text
    }

    // MARK: streaming (para el chat: texto incremental)

    /// Emite fragmentos de texto conforme llegan. Lanza `ClaudeError` en caso de fallo.
    func stream(system: String?, messages: [ClaudeMessage], maxTokens: Int = 2048,
                onDelta: @escaping (String) -> Void) async throws {
        let req = try request(body: body(system: system, messages: messages, maxTokens: maxTokens, stream: true),
                              stream: true)
        let (bytes, resp): (URLSession.AsyncBytes, URLResponse)
        do { (bytes, resp) = try await URLSession.shared.bytes(for: req) }
        catch { throw ClaudeError.network(error.localizedDescription) }
        guard let http = resp as? HTTPURLResponse else { throw ClaudeError.network("sin respuesta HTTP") }
        guard (200..<300).contains(http.statusCode) else {
            var collected = Data()
            for try await b in bytes { collected.append(b) }
            throw ClaudeError.http(http.statusCode, Self.errorMessage(from: collected))
        }
        for try await line in bytes.lines {
            guard line.hasPrefix("data:") else { continue }
            let json = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if json.isEmpty || json == "[DONE]" { continue }
            guard let data = json.data(using: .utf8),
                  let evt = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let type = evt["type"] as? String else { continue }
            switch type {
            case "content_block_delta":
                if let delta = evt["delta"] as? [String: Any],
                   delta["type"] as? String == "text_delta",
                   let t = delta["text"] as? String {
                    onDelta(t)
                }
            case "error":
                let msg = (evt["error"] as? [String: Any])?["message"] as? String ?? "error de streaming"
                throw ClaudeError.http(http.statusCode, msg)
            case "message_stop":
                return
            default:
                break
            }
        }
    }

    private static func errorMessage(from data: Data) -> String {
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let err = obj["error"] as? [String: Any], let m = err["message"] as? String {
            return m
        }
        return String(data: data, encoding: .utf8) ?? "desconocido"
    }
}
