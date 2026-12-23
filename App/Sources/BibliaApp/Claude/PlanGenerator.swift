import Foundation
import BibliaCore

/// Plan devuelto por Claude (antes de guardarlo).
struct GeneratedPlan: Codable {
    struct Day: Codable { var reference: String; var note: String? }
    var title: String
    var subtitle: String?
    var days: [Day]
}

/// Genera un plan de lectura con Claude a partir de una petición en lenguaje natural.
enum PlanGenerator {
    static func system(bookNamesHint: String) -> String {
        """
        Eres un guía de lectura bíblica. A partir de la petición del usuario, diseñas un plan de lectura \
        realista y motivador. Devuelves EXCLUSIVAMENTE un objeto JSON válido (sin texto antes ni después, \
        sin ``` ni comentarios) con esta forma exacta:
        {"title": "...", "subtitle": "...", "days": [{"reference": "...", "note": "..."}, ...]}

        Reglas:
        - "title": breve y claro (máx. 60 caracteres). "subtitle": una frase que resuma el plan.
        - "days": un elemento por día, EN ORDEN. Respeta el número de días que pida el usuario; si no lo dice, \
          elige una duración razonable (entre 7 y 90 días).
        - "reference": la lectura de ese día como etiqueta legible en español usando nombres de libro en \
          español (p. ej. "Mateo 5–7", "Salmos 1; Proverbios 1", "Juan 1:1-18"). Reparte el material de forma \
          equilibrada; no dejes días vacíos.
        - "note": una frase breve (máx. 120 caracteres) con el enfoque o una pregunta para meditar ese día. \
          \(InterpretationGuide.planNote)
        - Usa solo los 66 libros del canon protestante. No inventes capítulos que no existen.
        - Responde en español salvo que el usuario pida otro idioma.
        """
    }

    /// Lanza `ClaudeError` o un error de parseo.
    static func generate(request: String, client: any ClaudeBackend) async throws -> GeneratedPlan {
        let text = try await client.complete(
            system: system(bookNamesHint: ""),
            messages: [ClaudeMessage(role: .user, content: request)],
            maxTokens: 8000)
        guard let json = extractJSON(text) else {
            throw ClaudeError.decoding("no se encontró un JSON de plan en la respuesta")
        }
        do {
            var plan = try JSONDecoder().decode(GeneratedPlan.self, from: Data(json.utf8))
            plan.days = plan.days.filter { !$0.reference.trimmingCharacters(in: .whitespaces).isEmpty }
            guard !plan.days.isEmpty else { throw ClaudeError.decoding("el plan no tiene días") }
            return plan
        } catch let e as ClaudeError {
            throw e
        } catch {
            throw ClaudeError.decoding("JSON de plan no válido: \(error.localizedDescription)")
        }
    }

    /// Recorta el primer objeto JSON equilibrado de un texto que puede traer envoltorios.
    private static func extractJSON(_ text: String) -> String? {
        guard let start = text.firstIndex(of: "{") else { return nil }
        var depth = 0
        var inString = false
        var escaped = false
        var i = start
        while i < text.endIndex {
            let c = text[i]
            if inString {
                if escaped { escaped = false }
                else if c == "\\" { escaped = true }
                else if c == "\"" { inString = false }
            } else {
                if c == "\"" { inString = true }
                else if c == "{" { depth += 1 }
                else if c == "}" {
                    depth -= 1
                    if depth == 0 { return String(text[start...i]) }
                }
            }
            i = text.index(after: i)
        }
        return nil
    }
}
