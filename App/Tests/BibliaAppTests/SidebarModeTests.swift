import Testing
import Foundation
@testable import BibliaApp
@testable import BibliaCore

@Suite @MainActor struct SidebarModeTests {
    @Test func showingAPanelAlwaysRevealsTheSidebar() {
        let st = AppState(settings: AppSettings())
        #expect(st.sidebarMode == .books)
        for m in SidebarMode.allCases {
            let before = st.sidebarReveal
            st.showSidebar(m)
            #expect(st.sidebarMode == m && st.sidebarReveal == before + 1)
        }
    }

    @Test func searchIsOneOfTheModes() {
        let st = AppState(settings: AppSettings()), search = SearchModel(state: st)
        search.activate()
        #expect(search.active && st.sidebarMode == .search)
        search.deactivate()
        #expect(!search.active && st.sidebarMode == .books)
        // cerrar una búsqueda que no está a la vista no cambia de apartado
        st.showSidebar(.plans); search.deactivate()
        #expect(st.sidebarMode == .plans)
    }
}

@Suite @MainActor struct RootLayoutTests {
    @Test func toolbarDropsLabelsOnlyWhenNarrow() {
        #expect(RootLayout.compactToolbar(windowWidth: 760))
        #expect(RootLayout.compactToolbar(windowWidth: 939))
        #expect(!RootLayout.compactToolbar(windowWidth: 940))
        #expect(!RootLayout.compactToolbar(windowWidth: 1280))
    }

    /// Un `AppState` de test no debe escribir en el App Group que leen los widgets instalados.
    @Test func widgetsArePublishedOnlyByTheApp() {
        #expect(!AppState(defaults: UserDefaults(suiteName: "w-\(UUID().uuidString)")!).publishesWidgets)
    }
}
