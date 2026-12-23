import BibliaCore
import SwiftUI

/// Ventana "Acerca de Biblia": versión, fuentes y licencias (atribución requerida).
struct AboutView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        // La ventana no aplica el tema en `BibliaApp`: se aplica aquí, a una vista hija que sí lo lee del entorno.
        AboutContent().themedRoot(state.settings)
    }
}

private struct AboutContent: View {
    @Environment(AppState.self) private var state
    @Environment(\.theme) private var theme

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    if let icon = NSApp.applicationIconImage { Image(nsImage: icon).resizable().frame(width: 64, height: 64) }
                    VStack(alignment: .leading) {
                        Text("Biblia").font(theme.serifFont(size: 28, weight: .semibold))
                        Text("Versión \(version)").foregroundStyle(theme.palette.textSecondary)
                    }
                }
                Text("Lector bíblico independiente, gratuito y sin relación con ninguna otra aplicación bíblica. Todos los textos incluidos son de dominio público.")
                    .fixedSize(horizontal: false, vertical: true)

                SectionLabel("Versiones de la Biblia")
                ForEach(state.translations) { t in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.name).fontWeight(.semibold)
                        Text("Licencia: \(t.license ?? "—")").font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary)
                        if let s = t.sourceURL, let url = URL(string: s) { Link(s, destination: url).font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.accent) }
                    }
                }
                Text("Textos obtenidos de eBible.org mediante la API HelloAO Free Use Bible. KJV con números Strong: eBible.org / Crosswire Bible Society.")
                    .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary).fixedSize(horizontal: false, vertical: true)

                Text("Versiones adicionales: 和合本 tradicional (cmn_cuv), Berean Standard Bible (dominio público desde el 30 de abril de 2023, https://berean.bible/terms.htm), World English Bible y Santa Biblia libre para el mundo, todas de dominio público.")
                    .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary).fixedSize(horizontal: false, vertical: true)

                SectionLabel("Referencias cruzadas")
                Text("Referencias cruzadas: OpenBible.info, bajo licencia Creative Commons Atribución (CC BY 4.0), https://www.openbible.info/labs/cross-references/. Derivadas principalmente del Treasury of Scripture Knowledge (dominio público).")
                    .fixedSize(horizontal: false, vertical: true)

                SectionLabel("Léxico Strong")
                Text("Diccionarios hebreo y griego de Strong (dominio público) a través de OpenScriptures (https://github.com/openscriptures/strongs).")
                    .fixedSize(horizontal: false, vertical: true)

                SectionLabel("Estructura del texto")
                Text("La estructura de párrafos y poesía de la RV1909 se adapta de la Berean Standard Bible (dominio público, https://berean.bible/terms.htm).")
                    .fixedSize(horizontal: false, vertical: true)

                SectionLabel("Tipografía")
                Text("Texto latino en Literata, © 2017 The Literata Project Authors (https://github.com/googlefonts/literata), bajo la licencia SIL Open Font License 1.1 (https://openfontlicense.org). El texto chino usa Songti SC del sistema.")
                    .fixedSize(horizontal: false, vertical: true)

                SectionLabel("Software")
                Text("Usa GRDB.swift (licencia MIT, Gwendal Roué).")
                Text("KJV: en el Reino Unido la Corona restringe la impresión de ejemplares en papel; no afecta al uso digital en otros países.")
                    .font(theme.uiFont(size: 12)).foregroundStyle(theme.palette.textSecondary).fixedSize(horizontal: false, vertical: true)
            }
            .font(theme.uiFont(size: 13))
            .foregroundStyle(theme.palette.textPrimary)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
        .frame(width: 520, height: 560)
        .background(theme.palette.surface)
    }
}
