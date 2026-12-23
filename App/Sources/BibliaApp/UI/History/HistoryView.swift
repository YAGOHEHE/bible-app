import BibliaCore
import SwiftUI

/// S07: historial de lectura (hoja, ⌘Y).
struct HistoryView: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var days: [HistoryDay] = []
    @State private var confirmClear = false

    private func time(_ e: HistoryEntry) -> String {
        DateText.time(e.at)
    }
    private func reference(_ e: HistoryEntry) -> String {
        let lang = state.translations.first { $0.id == e.translationId }?.language ?? state.language
        let name = state.bookName(e.book, language: BookNameLanguage.forTranslation(id: e.translationId, language: lang))
        let sep = lang == "zh" ? "" : " "
        return "\(name)\(sep)\(e.chapter)" + (e.verse.map { ":\($0)" } ?? "")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Historial").font(theme.uiFont(size: 16, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Borrar historial", role: .destructive) { confirmClear = true }
                    .buttonStyle(.biblia(.danger)).disabled(days.isEmpty)
                Button("Cerrar") { dismiss() }
                    .buttonStyle(.biblia(.secondary)).keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            if days.isEmpty {
                EmptyState(title: "Sin historial", symbol: "clock", detail: "Los capítulos que leas aparecerán aquí.")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(days) { day in
                            SectionLabel(day.title).padding(.top, day.id == days.first?.id ? 0 : 8)
                            LazyVStack(spacing: 0) {
                                ForEach(day.entries) { e in
                                    if e.id != day.entries.first?.id {
                                        Rectangle().fill(theme.palette.border).frame(height: 1)
                                    }
                                    row(e)
                                }
                            }
                            .cardChrome(radius: 10)
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 16)
                }
            }
        }
        .frame(width: 520, height: 520)
        .background(theme.palette.surface)
        .onAppear { days = state.historyDays() }
        .confirmationDialog("¿Borrar todo el historial?", isPresented: $confirmClear) {
            Button("Borrar historial", role: .destructive) { state.clearHistory(); days = [] }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Esta acción no se puede deshacer.") }
    }

    private func row(_ e: HistoryEntry) -> some View {
        Button { state.openHistory(e) } label: {
            HStack(spacing: 8) {
                Text(reference(e)).font(theme.uiFont(size: 13, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary)
                PillLabel(text: e.translationId)
                Spacer(minLength: 8)
                Text(e.kind == "page" ? "Pasar página" : "Salto").font(theme.uiFont(size: 12))
                    .foregroundStyle(theme.palette.textMuted)
                Text(time(e)).font(theme.uiFont(size: 12)).monospacedDigit()
                    .foregroundStyle(theme.palette.textMuted)
                    .frame(minWidth: 36, alignment: .trailing)
            }
            .monospacedDigit()
            .padding(.horizontal, 12).padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(reference(e)), \(e.translationId), \(e.kind == "page" ? "pasar página" : "salto"), \(time(e))")
    }
}
