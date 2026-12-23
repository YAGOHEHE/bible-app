import BibliaCore
import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme
    @State private var columns: NavigationSplitViewVisibility = .all

    var body: some View {
        switch state.load {
        case .loading:
            ProgressView().frame(minWidth: 560, minHeight: 500)
        case .missingData:
            ContentUnavailableView("Datos no encontrados", systemImage: "books.vertical",
                                   description: Text("No se encontró bible.sqlite dentro de la aplicación."))
                .frame(minWidth: 560, minHeight: 500)
        case .failed(let msg):
            ContentUnavailableView("Error al abrir los datos", systemImage: "exclamationmark.triangle",
                                   description: Text(msg)).frame(minWidth: 560, minHeight: 500)
        case .ready:
            NavigationSplitView(columnVisibility: $columns) {
                VStack(spacing: 0) {
                    SidebarModeBar()
                    switch state.sidebarMode {
                    case .books: BookSidebar()
                    case .search: SearchPanel()
                    case .notes: NotesPanel()
                    case .assistant: AssistantPanel()
                    case .plans: PlansPanel()
                    }
                }
                // `minHeight: 0`: al medir el mínimo con un ancho casi nulo, los textos que saltan de línea pedían una
                // altura enorme y toda la ventana se desbordaba (se veía el lector descolocado y sin este selector).
                .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                .background(theme.palette.surface)
                .navigationSplitViewColumnWidth(min: 220, ideal: 300, max: 460)
            } detail: {
                Group { if state.parallelOn { ParallelView() } else { ReaderView() } }
                    .chapterSwipe()
                    .inspector(isPresented: Binding(get: { state.showInspector }, set: { state.showInspector = $0 })) {
                        InspectorView().inspectorColumnWidth(min: 260, ideal: 320, max: 440)
                    }
                    // Línea bajo la barra de herramientas con el color del tema (también en oscuro y sepia).
                    .overlay(alignment: .top) {
                        Rectangle().fill(theme.palette.border).frame(height: 1).allowsHitTesting(false)
                    }
            }
            .navigationTitle("\(state.bookName(state.book)) \(state.chapter)")
            .navigationSubtitle(state.glossMode
                                ? ([state.translationId] + state.glossSet.effective(primary: state.translationId)).joined(separator: " · ")
                                : state.parallelOn && state.parallelColumns.count > 1
                                ? state.parallelColumns.map(\.id).joined(separator: " · ")
                                : (state.currentTranslation?.name ?? state.translationId))
            .frame(minWidth: 560, minHeight: 500)
            // Ventana estrecha (< 720 pt): la barra lateral se oculta sola para dejar sitio al lector; se vuelve a
            // mostrar con su botón o al ensanchar la ventana.
            .background(GeometryReader { g in
                Color.clear
                    .onChange(of: RootLayout.sidebarVisibility(windowWidth: g.size.width), initial: true) { _, v in columns = v }
                    .onChange(of: RootLayout.compactToolbar(windowWidth: g.size.width), initial: true) { _, v in state.compactToolbar = v }
            })
            .onChange(of: state.sidebarReveal) { _, _ in columns = .all }
            .overlay(alignment: .top) {
                if state.showGoto { GotoBar().transition(.opacity) }
            }
            .toolbar { ReaderToolbar() }
            .modifier(HiddenToolbarTitle())
            .toolbarBackground(theme.palette.surface, for: .windowToolbar)
            .toolbarBackground(.visible, for: .windowToolbar)
            .sheet(isPresented: Binding(get: { state.showVersions }, set: { state.showVersions = $0 })) {
                VersionManagerView()
            }
            .sheet(isPresented: Binding(get: { state.showHistory }, set: { state.showHistory = $0 })) {
                HistoryView()
            }
        }
    }
}

/// Quita «Juan 3 / Reina-Valera 1909» de la barra: ya lo dicen el botón de referencia y el menú de versión.
/// El título de la ventana se conserva para el menú Ventana y Mission Control. En macOS 14 no se puede quitar.
private struct HiddenToolbarTitle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) { content.toolbar(removing: .title) } else { content }
    }
}

/// Etiqueta de los botones de la barra («Paralelo», «Strong», «Aa», inspector): activo = azul sobre `selection`.
struct ToolbarToggleLabel: View {
    @Environment(\.theme) private var theme
    var icon: String? = nil
    var glyph: String? = nil
    var title: String? = nil
    let active: Bool

    var body: some View {
        HStack(spacing: 5) {
            if let icon { Image(systemName: icon).font(.system(size: 13)) }
            if let glyph { Text(glyph).font(theme.serifFont(size: 16, weight: .medium)) }
            if let title { Text(title).font(theme.uiFont(size: 12.5, weight: .medium)) }
        }
        .foregroundStyle(active ? theme.palette.accent : theme.palette.textSecondary)
        .padding(.horizontal, 7)
        .frame(minWidth: 28, minHeight: 28)
        .background(RoundedRectangle(cornerRadius: Radius.control).fill(active ? theme.palette.selection : Color.clear))
        .contentShape(RoundedRectangle(cornerRadius: Radius.control))
    }
}

/// Botón ancho con la referencia actual y la pista ⌘L; abre «Ir a referencia».
struct ReferenceButton: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some View {
        Button { state.showGoto = true } label: {
            HStack(spacing: 10) {
                Text("\(state.bookName(state.book)) \(state.chapter)")
                    .font(theme.uiFont(size: 13, weight: .semibold))
                    .foregroundStyle(theme.palette.textPrimary).lineLimit(1)
                if !state.compactToolbar {
                    Spacer(minLength: 6)
                    Text("⌘L").font(theme.uiFont(size: 11)).foregroundStyle(theme.palette.textMuted)
                }
            }
            .padding(.horizontal, 10)
            .frame(minWidth: state.compactToolbar ? 96 : 128, idealWidth: state.compactToolbar ? nil : 170, maxWidth: state.compactToolbar ? 150 : 200, minHeight: 28)
            .background(RoundedRectangle(cornerRadius: Radius.field).fill(theme.palette.card))
            .overlay(RoundedRectangle(cornerRadius: Radius.field).strokeBorder(theme.palette.border, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Ir a referencia (⌘L)")
        .accessibilityLabel("Ir a referencia, \(state.bookName(state.book)) \(state.chapter)")
    }
}

/// «Aa»: tema y tamaño de letra en un popover.
struct AaButton: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.theme) private var theme
    @State private var open = false

    var body: some View {
        @Bindable var s = settings
        Button { open.toggle() } label: {
            ToolbarToggleLabel(title: "Aa", active: open)
        }
        .buttonStyle(.plain)
        .help("Apariencia: tema y tamaño de letra")
        .accessibilityLabel("Apariencia y tamaño de letra")
        .popover(isPresented: $open, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 7) {
                SectionLabel("Tema")
                SegmentedChoice(options: ThemeChoice.allCases.map { (value: $0, label: $0.label) },
                                selection: $s.themeChoice)
                    .accessibilityLabel("Tema de la aplicación")
                SectionLabel("Tamaño").padding(.top, 7)
                HStack(spacing: 14) {
                    Button { settings.stepFont(-1) } label: { Image(systemName: "minus").frame(width: 16, height: 16) }
                        .disabled(settings.fontScale <= FontScale.min + 0.001)
                        .help("Reducir tamaño (⌘−)").accessibilityLabel("Reducir tamaño de letra")
                    Text("\(Int((settings.fontScale * 100).rounded())) %")
                        .font(theme.uiFont(size: 13, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(theme.palette.textPrimary)
                        .frame(minWidth: 52)
                        .accessibilityLabel("Tamaño de letra \(Int((settings.fontScale * 100).rounded())) por ciento")
                    Button { settings.stepFont(1) } label: { Image(systemName: "plus").frame(width: 16, height: 16) }
                        .disabled(settings.fontScale >= FontScale.max - 0.001)
                        .help("Aumentar tamaño (⌘+)").accessibilityLabel("Aumentar tamaño de letra")
                }
                .buttonStyle(.biblia(.secondary))
                .frame(maxWidth: .infinity)
            }
            .padding(16).frame(width: 300)
            .background(theme.palette.card)
        }
    }
}

/// Barra de herramientas «Códice». Historial (⌘Y) y Versiones (⌥⌘V) viven en el menú «Leer» (ReaderCommands).
/// «Columnas | Intercalado» y el menú «Glosas» van en la franja superior de la vista paralela.
struct ReaderToolbar: ToolbarContent {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button { state.goPrev() } label: { Image(systemName: "chevron.left") }
                .help(state.prevPosition.map { "Capítulo anterior, \(state.bookName($0.book)) \($0.chapter)" } ?? "Principio de la Biblia")
                .disabled(!state.canGoPrev)
                .accessibilityLabel(state.prevPosition.map { "Capítulo anterior, \(state.bookName($0.book)) \($0.chapter)" } ?? "Capítulo anterior")
            Button { state.goNext() } label: { Image(systemName: "chevron.right") }
                .help(state.nextPosition.map { "Siguiente, \(state.bookName($0.book)) \($0.chapter)" } ?? "Final de la Biblia")
                .disabled(!state.canGoNext)
                .accessibilityLabel(state.nextPosition.map { "Siguiente, \(state.bookName($0.book)) \($0.chapter)" } ?? "Siguiente")
        }
        ToolbarItem(placement: .navigation) {   // junto a las flechas
            HStack(spacing: 8) {
                ReferenceButton()
                Menu {
                    Picker("Versión", selection: Binding(get: { state.translationId }, set: { state.setTranslation($0) })) {
                        ForEach(state.translations) { Text("\($0.id) · \($0.name)").tag($0.id) }
                    }
                    .pickerStyle(.inline).labelsHidden()
                } label: {
                    Text(state.translationId).font(theme.uiFont(size: 13, weight: .semibold))
                        .foregroundStyle(theme.palette.textPrimary)
                }
                .menuStyle(.borderlessButton).fixedSize()
                .tint(theme.palette.textPrimary)
                .help("Versión de la Biblia")
                .accessibilityLabel("Versión de la Biblia, \(state.translationId)")
            }
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Spacer()   // sin título ni elemento central, es lo que lleva estos botones al borde derecho
            Button { state.toggleParallel() } label: {
                ToolbarToggleLabel(icon: "rectangle.split.2x1", title: state.compactToolbar ? nil : "Paralelo", active: state.parallelOn)
            }
            .buttonStyle(.plain)
            .help("Vista paralela (⌘\\)")
            .accessibilityLabel("Vista paralela, \(state.parallelOn ? "activada" : "desactivada")")
            Button { state.toggleStrongMode() } label: {
                ToolbarToggleLabel(glyph: "α", title: state.compactToolbar ? nil : "Strong", active: state.strongMode && state.strongAvailable)
            }
            .buttonStyle(.plain)
            .disabled(!state.strongAvailable)
            .opacity(state.strongAvailable ? 1 : 0.4)
            .help(state.strongAvailable ? "Modo Strong (⌥⌘S)" : "Esta versión no tiene números Strong")
            .accessibilityLabel("Modo Strong, \(state.strongMode && state.strongAvailable ? "activado" : "desactivado")")
            AaButton()
            Button { state.toggleInspector() } label: {
                ToolbarToggleLabel(icon: "sidebar.right", active: state.showInspector)
            }
            .buttonStyle(.plain)
                .help("Inspector Strong (⌘I)").accessibilityLabel("Panel lateral: Strong, nota y referencias")
        }
    }
}

enum RootLayout {
    static let autoHideSidebarBelow: CGFloat = 720
    /// Por debajo, «Paralelo» y «Strong» muestran solo el icono; con rótulo, la barra mandaba botones al menú «»».
    static let compactToolbarBelow: CGFloat = 940
    static func compactToolbar(windowWidth: CGFloat) -> Bool { windowWidth < compactToolbarBelow }
    static func sidebarVisibility(windowWidth: CGFloat) -> NavigationSplitViewVisibility {
        windowWidth < autoHideSidebarBelow ? .detailOnly : .all
    }
}
