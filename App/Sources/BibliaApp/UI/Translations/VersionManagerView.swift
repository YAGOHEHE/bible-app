import BibliaCore
import SwiftUI

/// S04: gestor de versiones (hoja ⌥⌘V). Lista con orden por arrastre, activar para la vista paralela y principal.
struct VersionManagerView: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Versiones").font(theme.uiFont(size: 16, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Importar módulo…") {}.buttonStyle(.biblia(.secondary)).disabled(true).help("Próximamente")
                Button("Listo") { dismiss() }.buttonStyle(.biblia(.primary)).keyboardShortcut(.defaultAction)
            }
            Text(verbatim: "Activa 2 o 3 versiones para la vista paralela (⌘\\), arrástralas para ordenarlas y elige la principal (estrella). La principal es la del lector y va siempre en la primera columna.")
                .font(theme.uiFont(size: 12.5)).foregroundStyle(theme.palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            VersionEmptyNote()
            // `List` (y no una pila) para conservar el orden por arrastre.
            List {
                ForEach(orderedTranslations) { t in
                    VersionRow(t: t, showMoveButtons: true, showDragHandle: true)
                        .overlay(alignment: .bottom) {
                            if t.id != orderedTranslations.last?.id {
                                Rectangle().fill(theme.palette.border).frame(height: 1)
                            }
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .onMove { state.moveVersions(from: $0, to: $1) }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
            .frame(minHeight: 200)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .cardChrome(radius: 10)
            GlossSection()
        }
        .padding(16)
        .frame(width: 600, height: 620)
        .background(theme.palette.surface)
    }

    private var orderedTranslations: [Translation] {
        state.versionSet.order.compactMap { id in state.translations.first { $0.id == id } }
    }
}

struct VersionEmptyNote: View {
    @Environment(AppState.self) private var state

    var body: some View {
        if state.activeVersionCount < 2 {
            VersionNotice(text: "Solo hay una versión activa. Marca la casilla de otra versión para poder compararlas en paralelo.")
        } else if state.activeVersionCount > VersionSet.maxColumns {
            VersionNotice(text: "Hay más de 3 versiones activas: la vista paralela muestra la principal y las dos primeras del orden.")
        }
    }
}

private struct VersionNotice: View {
    @Environment(\.theme) private var theme
    let text: String

    var body: some View {
        Label(text, systemImage: "info.circle")
            .font(theme.uiFont(size: 12.5))
            .foregroundStyle(theme.palette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardChrome(radius: Radius.field)
    }
}

struct VersionRow: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    let t: Translation
    var showMoveButtons: Bool
    /// Solo donde la fila se puede arrastrar (la hoja Versiones).
    var showDragHandle = false

    private var isPrimary: Bool { t.id == state.translationId }
    private var enabled: Bool { isPrimary || state.versionSet.enabled.contains(t.id) }
    private var index: Int { state.versionSet.order.firstIndex(of: t.id) ?? 0 }

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Toggle("Activar \(t.id)", isOn: Binding(get: { enabled }, set: { state.setVersionEnabled(t.id, $0) }))
                .toggleStyle(.checkbox)
                .tint(theme.palette.accent)
                .labelsHidden()
                .disabled(isPrimary)
                .help(isPrimary ? "La versión principal siempre está activa" : "Incluir en la vista paralela")
            VStack(alignment: .leading, spacing: 4) {
                (Text(t.name).font(theme.uiFont(size: 13, weight: .semibold)).foregroundColor(theme.palette.textPrimary)
                    + Text("  \(t.id)").font(theme.uiFont(size: 13)).foregroundColor(theme.palette.textMuted))
                    .lineLimit(2)
                HStack(spacing: 5) {
                    PillLabel(text: languageName(t.language))
                    if t.hasStrongs { PillLabel(text: "tiene Strong") }
                    if isPrimary { PillLabel(text: "Principal", active: true) }
                }
                Text("Licencia: \(t.license ?? "no indicada")")
                    .font(theme.uiFont(size: 11)).foregroundStyle(theme.palette.textMuted)
                if let u = t.sourceURL {
                    Text("Fuente: \(u)").font(theme.uiFont(size: 11)).foregroundStyle(theme.palette.textMuted)
                        .textSelection(.enabled).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer(minLength: 0)
            Button { state.setPrimary(t.id) } label: {
                Image(systemName: isPrimary ? "star.fill" : "star")
                    .foregroundStyle(isPrimary ? theme.palette.brass : theme.palette.textMuted)
            }
            .buttonStyle(.borderless)
            .help(isPrimary ? "Versión principal" : "Establecer como principal")
            .accessibilityLabel(isPrimary ? "Versión principal" : "Establecer \(t.id) como principal")
            if showMoveButtons {
                moveButton("chevron.up", by: -1, help: "Subir", disabled: index == 0)
                moveButton("chevron.down", by: 1, help: "Bajar", disabled: index >= state.versionSet.order.count - 1)
            }
            if showDragHandle {
                Image(systemName: "line.3.horizontal").foregroundStyle(theme.palette.textMuted)
                    .help("Arrastra para ordenar").accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .accessibilityElement(children: .contain)
    }

    private func moveButton(_ symbol: String, by delta: Int, help: String, disabled: Bool) -> some View {
        Button { state.moveVersion(t.id, by: delta) } label: {
            Image(systemName: symbol).foregroundStyle(theme.palette.textSecondary).opacity(disabled ? 0.35 : 1)
        }
        .buttonStyle(.borderless).disabled(disabled).help(help)
        .accessibilityLabel("\(help) \(t.id)")
    }
}

/// Glosas del modo intercalado: por idioma, máx. 3, sin la principal (se guardan aparte de las columnas).
struct GlossSection: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Glosas del modo intercalado").font(theme.uiFont(size: 13, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary).accessibilityAddTraits(.isHeader)
                Text("Versiones que aparecen en letra pequeña bajo cada versículo de la principal (máx. \(GlossSet.maxGlosses)).")
                    .font(theme.uiFont(size: 12.5)).foregroundStyle(theme.palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(GlossSet.grouped(state.translations, primary: state.translationId), id: \.language) { group in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    SectionLabel(languageName(group.language)).frame(width: 64, alignment: .leading)
                    CapsuleFlow(spacing: 6) {
                        ForEach(group.items) { t in
                            Toggle(t.id, isOn: Binding(get: { state.glossSet.contains(t.id) }, set: { _ in state.toggleGloss(t.id) }))
                                .toggleStyle(ChipToggleStyle())
                                .disabled(!state.glossSet.canAdd(t.id, primary: state.translationId))
                                .help(t.name)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

/// Cápsula conmutable (aspecto de `ChipLabel`); para accesibilidad sigue siendo un interruptor.
private struct ChipToggleStyle: ToggleStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn
        Button { configuration.isOn.toggle() } label: {
            configuration.label
                .font(theme.uiFont(size: 12, weight: on ? .semibold : .regular)).lineLimit(1)
                .foregroundStyle(on ? theme.palette.accent : theme.palette.textSecondary)
                .padding(.horizontal, 9).frame(height: 23)
                .background(Capsule().fill(on ? theme.palette.selection : Color.clear))
                .overlay(Capsule().strokeBorder(on ? Color.clear : theme.palette.border, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}
