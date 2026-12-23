import SwiftUI

/// Planes en su propia ventana: los mismos componentes que la barra lateral, con más ancho.
struct PlansView: View {
    @Environment(\.theme) private var theme

    var body: some View {
        PlansPanel()
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.palette.surface)
            .frame(minWidth: 360, minHeight: 480)
    }
}
