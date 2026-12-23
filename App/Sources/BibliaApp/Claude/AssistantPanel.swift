import AppKit
import BibliaCore
import SwiftUI

/// Asistente en la barra lateral.
struct AssistantPanel: View {
    var inWindow = false
    @Environment(ClaudeSettings.self) private var claude

    var body: some View {
        if claude.isReady {
            AssistantConversation(inWindow: inWindow)
        } else {
            AssistantOffView(enabled: claude.enabled)
        }
    }
}

/// Claude desactivado, o activado pero sin clave.
struct AssistantOffView: View {
    @Environment(\.theme) private var theme
    let enabled: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: enabled ? "key" : "text.bubble")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(theme.palette.brass)
                    .accessibilityHidden(true)
                Text(enabled ? "Falta tu clave de Anthropic" : "El asistente está apagado")
                    .font(theme.uiFont(size: 16, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(enabled
                     ? "El asistente está activado, pero necesita tu clave API. Añádela en Ajustes → Claude."
                     : "Funciona con tu propia cuenta de Anthropic y necesita internet. Leer, buscar y anotar siguen funcionando sin conexión.")
                    .font(theme.uiFont(size: 13)).lineSpacing(3)
                    .foregroundStyle(theme.palette.textSecondary)
                SettingsLink { Text("Abrir Ajustes") }
                    .buttonStyle(.biblia(.primary))
                    .padding(.top, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 420, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 24)
        }
        .frame(maxHeight: .infinity)
        .defaultScrollAnchor(.center)
    }
}

/// La conversación: referencia abierta, mensajes y campo de entrada.
struct AssistantConversation: View {
    var inWindow = false
    @Environment(ChatModel.self) private var model
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    @Environment(\.openWindow) private var openWindow
    @FocusState private var focused: Bool

    private static let bottom = "final"

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.turns.isEmpty { welcome } else { transcript }
            VStack(alignment: .leading, spacing: 7) {
                if let error = model.error { errorBox(error) }
                inputField
                Text("Se envían tus mensajes y la referencia abierta, no el texto del capítulo.")
                    .font(theme.uiFont(size: 11))
                    .foregroundStyle(theme.palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 11)
        }
        .frame(maxHeight: .infinity)
    }

    private var header: some View {
        HStack(spacing: 4) {
            if state.load == .ready {
                PillLabel(text: "\(state.bookName(state.book)) \(state.chapter), \(state.translationId)")
            }
            Spacer(minLength: 4)
            iconButton("plus", "Conversación nueva") { model.clear() }
                .disabled(!model.canClear)
            if !inWindow {
                iconButton("arrow.up.forward.square", "Abrir en una ventana") { openWindow(id: "chat") }
            }
        }
        .padding(.horizontal, 12).padding(.top, 10)
    }

    private func iconButton(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13))
                .frame(width: 24, height: 24).contentShape(Rectangle())
        }
        .buttonStyle(IconButtonStyle())
        .help(label)
        .accessibilityLabel(label)
    }

    // MARK: conversación nueva

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pregunta sobre lo que lees")
                .font(theme.uiFont(size: 16, weight: .semibold))
                .foregroundStyle(theme.palette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 4)
                .accessibilityAddTraits(.isHeader)
            if state.load == .ready {
                // En español, como la pregunta, aunque la versión abierta sea la china o la inglesa.
                ForEach(ChatLogic.suggestions(book: BookNameLanguage.name(state.book, language: "es"), chapter: state.chapter),
                        id: \.self) { suggestion($0) }
            }
        }
        .padding(.horizontal, 12).padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(BottomScroll())
    }

    private func suggestion(_ question: String) -> some View {
        Button { model.send(question) } label: {
            HStack(spacing: 8) {
                Text(question).font(theme.uiFont(size: 13))
                    .foregroundStyle(theme.palette.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(theme.palette.accent).accessibilityHidden(true)
            }
            .padding(.horizontal, 11).padding(.vertical, 9)
            .cardChrome(radius: 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: mensajes

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 11) {
                    ForEach(model.turns) { turn in message(turn) }
                    Color.clear.frame(height: 1).id(Self.bottom)
                }
                .padding(.horizontal, 12).padding(.top, 14)
            }
            .onAppear { proxy.scrollTo(Self.bottom, anchor: .bottom) }
            .onChange(of: model.turns.last?.text) { proxy.scrollTo(Self.bottom, anchor: .bottom) }
            .onChange(of: model.turns.count) { proxy.scrollTo(Self.bottom, anchor: .bottom) }
        }
    }

    @ViewBuilder private func message(_ turn: ChatModel.Turn) -> some View {
        if turn.role == .user {
            HStack(spacing: 0) {
                Spacer(minLength: 24)
                Text(turn.text)
                    .font(theme.uiFont(size: 13)).lineSpacing(2)
                    .foregroundStyle(theme.palette.textPrimary)
                    .textSelection(.enabled)
                    .padding(.horizontal, 11).padding(.vertical, 7)
                    .background(UnevenRoundedRectangle(topLeadingRadius: 13, bottomLeadingRadius: 13,
                                                       bottomTrailingRadius: 4, topTrailingRadius: 13)
                        .fill(theme.palette.selection))
            }
        } else {
            Text(answer(turn))
                .font(theme.uiFont(size: 13)).lineSpacing(4)
                .foregroundStyle(theme.palette.textPrimary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func answer(_ turn: ChatModel.Turn) -> AttributedString {
        var text = ChatLogic.markdown(turn.text)
        if turn.isStreaming {
            var cursor = AttributedString("▍")
            cursor.foregroundColor = theme.palette.brassFill
            text += cursor
        }
        return text
    }

    // MARK: error y entrada

    private func errorBox(_ error: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(error).font(theme.uiFont(size: 12))
                .foregroundStyle(theme.palette.danger)
                .lineLimit(6).textSelection(.enabled).help(error)
                .fixedSize(horizontal: false, vertical: true)
            if model.canRetry {
                Button("Reintentar") { model.retry() }.buttonStyle(.biblia(.secondary))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inputField: some View {
        @Bindable var model = model
        return HStack(alignment: .bottom, spacing: 6) {
            TextField("Pregunta", text: $model.input, prompt: Text(""), axis: .vertical)
                .textFieldStyle(.plain)
                .foregroundStyle(theme.palette.textPrimary)
                .fieldHint("Escribe tu pregunta…", visible: model.input.isEmpty)
                .font(theme.uiFont(size: 13))
                .lineLimit(1...5)
                .focused($focused)
                .onSubmit { model.send() }
                .onKeyPress(keys: [.return], phases: .down) { press in
                    guard press.modifiers.contains(.shift) else { return .ignored }   // Intro solo: onSubmit
                    NSApp.sendAction(#selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)), to: nil, from: nil)
                    return .handled
                }
                .padding(.vertical, 5)
                .accessibilityLabel("Pregunta")
            sendButton
        }
        .padding(.leading, 11).padding([.top, .bottom, .trailing], 5)
        .cardChrome()
        .overlay(RoundedRectangle(cornerRadius: Radius.card)
            .strokeBorder(focused ? theme.palette.focusRing : .clear, lineWidth: 1.5))
    }

    private var sendButton: some View {
        let label = model.isSending ? "Parar la respuesta" : "Enviar"
        return Button {
            if model.isSending { model.stop() } else { model.send() }
        } label: {
            Image(systemName: model.isSending ? "stop.fill" : "arrow.up")
                .font(.system(size: model.isSending ? 10 : 13, weight: .bold))
                .foregroundStyle(theme.palette.onAccent)
                .frame(width: 26, height: 26)
                .background(Circle().fill(theme.palette.accent))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!model.isSending && !model.canSend)
        .opacity(!model.isSending && !model.canSend ? 0.45 : 1)
        .help(label)
        .accessibilityLabel(label)
    }
}

/// Botón de icono discreto, atenuado cuando no se puede pulsar.
private struct IconButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(theme.palette.textSecondary)
            .opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.6 : 1)
    }
}

/// Contenido pegado abajo que se puede desplazar si no cabe.
private struct BottomScroll: ViewModifier {
    func body(content: Content) -> some View {
        ScrollView { content }
            .defaultScrollAnchor(.bottom)
    }
}
