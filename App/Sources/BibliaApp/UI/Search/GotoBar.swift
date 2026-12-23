import BibliaCore
import SwiftUI

/// Barra "Ir a referencia" (⌘L): flotante sobre el lector. Acepta zh/es/en, rangos y solo capítulo.
struct GotoBar: View {
    @Environment(AppState.self) private var state
    @Environment(SearchModel.self) private var search
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var scheme
    @State private var text = ""
    @State private var error: String?
    @State private var offerSearch = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.turn.down.right").foregroundStyle(theme.palette.textSecondary)
                TextField("Ir a referencia", text: $text, prompt: Text(""))
                    .textFieldStyle(.plain).foregroundStyle(theme.palette.textPrimary)
                    .fieldHint("Ir a referencia: Juan 3:16, 约3:16, Rom 8:28-39", visible: text.isEmpty)
                    .font(theme.uiFont(size: 15))
                    .focused($focused)
                    .onSubmit(go)
                    .onKeyPress(.escape) { close(); return .handled }
                    .onChange(of: text) { _, _ in error = nil; offerSearch = false }
                    .accessibilityLabel("Ir a referencia")
                Button("Ir", action: go).buttonStyle(.biblia(.primary)).disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if let error {
                Text(error).font(.callout).foregroundStyle(theme.palette.danger)
                    .accessibilityLabel("Error: \(error)")
                if offerSearch {
                    Button("Buscar «\(text.trimmingCharacters(in: .whitespaces))»") {
                        let q = text.trimmingCharacters(in: .whitespaces)
                        close(); search.start(q)
                    }
                    .buttonStyle(.plain)
                    .font(theme.uiFont(size: 13, weight: .medium))
                    .foregroundStyle(theme.palette.accent)
                }
            }
        }
        .padding(12)
        .frame(width: 460)
        .cardChrome(radius: Radius.floating)
        .compositingGroup()
        .shadow(color: .black.opacity(scheme == .dark ? 0.5 : 0.14), radius: 15, y: 8)
        .padding(.top, 10)
        .onAppear { focused = true }
    }

    private func go() {
        let input = text
        guard !input.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        switch state.goTo(input) {
        case .went: close()
        case .failed(let f):
            error = state.gotoMessage(f, input: input)
            offerSearch = (f == .notReference)
        }
    }

    private func close() { state.showGoto = false }
}
