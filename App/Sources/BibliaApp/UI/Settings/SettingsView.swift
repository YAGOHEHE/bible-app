import BibliaCore
import SwiftUI

/// S08: ajustes. Todo se aplica en vivo.
struct SettingsView: View {
    @Environment(AppState.self) private var state
    @Environment(AppSettings.self) private var settings
    @Environment(ClaudeSettings.self) private var claude
    @Environment(\.theme) private var theme
    @State private var keyField: String = ""
    @FocusState private var keyFocused: Bool

    var body: some View {
        @Bindable var s = settings
        @Bindable var claude = claude
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                group("Lectura") {
                    row("Versión predeterminada") {
                        Picker("Versión predeterminada", selection: Binding(
                            get: { s.defaultTranslation },
                            set: { s.defaultTranslation = $0; state.setTranslation($0) })) {
                            ForEach(state.translations) { Text("\($0.name) (\($0.id))").tag($0.id) }
                        }
                        .labelsHidden().frame(maxWidth: 280, alignment: .trailing)
                    }
                    line
                    row("Tamaño de texto") {
                        Slider(value: $s.fontScale, in: FontScale.min...FontScale.max, step: FontScale.step)
                            .frame(maxWidth: 220)
                            .accessibilityLabel("Tamaño de lectura")
                            .accessibilityValue("\(Int((s.fontScale * 100).rounded())) por ciento")
                        Text("\(Int((s.fontScale * 100).rounded())) %").monospacedDigit().frame(width: 52, alignment: .trailing)
                    }
                    line
                    row("Diseño") {
                        Picker("Diseño", selection: $s.verseLayout) {
                            ForEach(VerseLayout.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden().fixedSize()
                    }
                    line
                    switchRow("Mostrar títulos de sección", isOn: $s.showHeadings)
                }

                versions

                group("Apariencia") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tema")
                        SegmentedChoice(options: ThemeChoice.allCases.map { (value: $0, label: $0.label) },
                                        selection: $s.themeChoice)
                            .accessibilityLabel("Tema")
                        caption("Sepia usa fondo de papel y apariencia clara en toda la ventana.")
                    }
                    .padding(.horizontal, 12).padding(.vertical, 10)
                }

                group("Claude (opcional)") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Activar asistente y planes con Claude").accessibilityHidden(true)
                            Spacer(minLength: 8)
                            toggle("Activar asistente y planes con Claude", isOn: $claude.enabled)
                        }
                        caption("Función opcional que usa internet y tu cuenta de Anthropic. El resto de la app funciona sin conexión; nada se envía hasta que escribes en el chat o generas un plan.")
                    }
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    line
                    row("Modelo") {
                        Picker("Modelo", selection: $claude.model) {
                            ForEach(ClaudeModel.allCases) { Text($0.displayName).tag($0) }
                        }
                        .labelsHidden().fixedSize()
                        .disabled(!claude.enabled)
                    }
                    if claude.offersClaudeCode {
                        line
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Conexión")
                            SegmentedChoice(options: ClaudeConnection.allCases.map { (value: $0, label: $0.label) },
                                            selection: $claude.connection)
                                .accessibilityLabel("Conexión")
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                    }
                    line
                    if claude.connection == .claudeCode { claudeCode } else { apiKeyBlock }
                }

                VStack(alignment: .leading, spacing: 6) {
                    SectionLabel("Vista previa")
                    preview
                }
            }
            .font(theme.uiFont(size: 13))
            .foregroundStyle(theme.palette.textPrimary)
            .padding(16)
        }
        // Altura fija: cabe en una pantalla de 13 pulgadas y el resto se recorre con desplazamiento.
        .frame(width: 520, height: 700)
        .background(theme.palette.surface)
        .onAppear { claude.refreshClaudeCode() }
    }

    private var apiKeyBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("Clave API de Anthropic")
                Spacer(minLength: 8)
                apiKey
            }
            caption("La clave se guarda cifrada en el Llavero de tu Mac, nunca en disco en claro. Consíguela en console.anthropic.com. Cada persona usa y paga su propia clave.")
            if claude.enabled && !claude.hasKey {
                warning("Añade una clave para usar el chat y los planes.")
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
    }

    private var claudeCode: some View {
        VStack(alignment: .leading, spacing: 8) {
            if claude.enabled { claudeCodeStatus }
            caption("Usa el Claude Code instalado en este Mac con tu sesión. El consumo cuenta en tu plan de Claude, no en una clave API. Claude no ve tus archivos y la conversación no se guarda en el Mac.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12).padding(.vertical, 10)
    }

    @ViewBuilder private var claudeCodeStatus: some View {
        switch claude.claudeCodeStatus {
        case .unknown:
            Text(claude.checkingClaudeCode ? "Comprobando…" : "No se ha podido comprobar la sesión. Puedes probar igualmente.")
                .foregroundStyle(theme.palette.textSecondary)
        case .signedIn(let plan):
            Label(plan.map { "Sesión iniciada, plan \($0.capitalized)" } ?? "Sesión iniciada",
                  systemImage: "checkmark.circle")
        case .missing:
            problemNotice(.cliMissing)
        case .signedOut:
            problemNotice(.signedOut)
            ClaudeSignInCommand()
        }
    }

    @ViewBuilder private func problemNotice(_ problem: ClaudeProblem) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            warning(problem.title)
            Text(problem.message).font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle")
            .font(theme.uiFont(size: 11.5, weight: .medium)).foregroundStyle(theme.palette.danger)
    }

    private var versions: some View {
        let ordered = state.versionSet.order.compactMap { id in state.translations.first { $0.id == id } }
        return VStack(alignment: .leading, spacing: 6) {
            SectionLabel("Versiones (vista paralela)")
            VersionEmptyNote()
            VStack(spacing: 0) {
                ForEach(ordered) { t in
                    VersionRow(t: t, showMoveButtons: true)
                    if t.id != ordered.last?.id { line }
                }
            }
            .cardChrome(radius: 10)
            Button("Importar módulo…") {}.buttonStyle(.biblia(.secondary)).disabled(true).help("Próximamente")
        }
    }

    /// Con clave guardada solo se puede quitar; sin clave, campo seguro y «Guardar». La clave nunca se muestra.
    @ViewBuilder private var apiKey: some View {
        if claude.hasKey {
            Text("Guardada en el Llavero").foregroundStyle(theme.palette.textSecondary)
            Button("Quitar") { claude.clearAPIKey() }.buttonStyle(.biblia(.secondary))
        } else {
            SecureField(text: $keyField, prompt: Text("")) { Text("Clave API de Anthropic") }
                .labelsHidden()
                .textFieldStyle(.plain)
                .fieldHint("sk-ant-…", visible: keyField.isEmpty)
                .focused($keyFocused)
                .padding(.horizontal, 9).frame(minHeight: 30)
                .fieldChrome(focused: keyFocused)
                .frame(maxWidth: 220)
                .accessibilityLabel("Clave API de Anthropic")
            Button("Guardar") { claude.setAPIKey(keyField); keyField = "" }
                .buttonStyle(.biblia(.secondary))
                .disabled(keyField.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private var line: some View { Rectangle().fill(theme.palette.border).frame(height: 1) }

    /// Sección: título discreto y tarjeta con las filas.
    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(title)
            VStack(alignment: .leading, spacing: 0) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardChrome(radius: 10)
        }
    }

    /// Fila «etiqueta … control». El control conserva su propia etiqueta de accesibilidad.
    private func row<Control: View>(_ label: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 8) {
            Text(label).accessibilityHidden(true)
            Spacer(minLength: 8)
            control()
        }
        .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 40)
    }

    private func toggle(_ label: String, isOn: Binding<Bool>) -> some View {
        Toggle(label, isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(.small).tint(theme.palette.accent)
    }

    private func switchRow(_ label: String, isOn: Binding<Bool>) -> some View {
        row(label) { toggle(label, isOn: isOn) }
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(theme.uiFont(size: 11.5)).foregroundStyle(theme.palette.textMuted)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(VerseText.attributed(verses: [DisplayVerse(number: 16, endNumber: 16, text: "神爱世人，甚至将他的独生子赐给他们。", headings: [])],
                                      theme: theme, latin: false, selected: []))
                .lineSpacing(theme.lineSpacing(latin: false))
            Text(VerseText.attributed(verses: [DisplayVerse(number: 16, endNumber: 16, text: "Porque de tal manera amó Dios al mundo.", headings: [])],
                                      theme: theme, latin: true, selected: []))
                .lineSpacing(theme.lineSpacing(latin: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(theme.palette.background)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(theme.palette.border, lineWidth: 1))
    }
}
