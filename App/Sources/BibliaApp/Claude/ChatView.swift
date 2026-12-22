import SwiftUI
import BibliaCore

struct ChatView: View {
    @Environment(ClaudeSettings.self) private var claude
    @Environment(AppState.self) private var state
    @State private var model: ChatModel?

    var body: some View {
        Group {
            if let model {
                chat(model)
            } else {
                Color.clear.onAppear { model = ChatModel(settings: claude, state: state) }
            }
        }
        .frame(minWidth: 420, minHeight: 480)
    }

    @ViewBuilder private func chat(_ model: ChatModel) -> some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            if !claude.isReady {
                notReadyBanner
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if model.turns.isEmpty { emptyState }
                        ForEach(model.turns) { turn in
                            bubble(turn).id(turn.id)
                        }
                        if let err = model.error {
                            Text(err).font(.callout).foregroundStyle(.red)
                                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                                .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(16)
                }
                .onChange(of: model.turns.last?.text) {
                    if let last = model.turns.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
            }
            Divider()
            inputBar(model)
        }
    }

    private func bubble(_ turn: ChatModel.Turn) -> some View {
        HStack {
            if turn.role == .assistant {
                VStack(alignment: .leading, spacing: 4) {
                    Text(turn.text.isEmpty && turn.isStreaming ? "…" : turn.text)
                        .textSelection(.enabled)
                        .padding(10)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                }
                Spacer(minLength: 40)
            } else {
                Spacer(minLength: 40)
                Text(turn.text)
                    .textSelection(.enabled)
                    .padding(10)
                    .foregroundStyle(.white)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Asistente de estudio bíblico").font(.headline)
            Text("Pregunta sobre el pasaje que lees, el significado de una palabra, el contexto histórico o cómo aplicarlo. Las respuestas las genera Claude.")
                .foregroundStyle(.secondary).font(.callout)
            Text("Las conversaciones se envían a Anthropic solo cuando escribes. El resto de la app funciona sin conexión.")
                .foregroundStyle(.tertiary).font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 20)
    }

    private var notReadyBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(claude.hasKey ? "Activa Claude en Ajustes para usar el chat."
                               : "Añade tu clave API de Anthropic en Ajustes → Claude.")
                .font(.callout)
            Spacer()
        }
        .padding(10)
        .background(.orange.opacity(0.1))
    }

    private func inputBar(_ model: ChatModel) -> some View {
        @Bindable var model = model
        return HStack(spacing: 8) {
            TextField("Escribe tu pregunta…", text: $model.input, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .padding(8)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .onSubmit { Task { await model.send() } }
                .disabled(!claude.isReady)
            Button {
                Task { await model.send() }
            } label: {
                Image(systemName: model.isSending ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(!model.canSend)
            .keyboardShortcut(.return, modifiers: .command)
        }
        .padding(10)
    }
}
