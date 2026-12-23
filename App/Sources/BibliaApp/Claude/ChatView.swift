import SwiftUI

/// Asistente en su propia ventana: los mismos componentes que la barra lateral, con más ancho.
struct ChatView: View {
    @Environment(\.theme) private var theme

    var body: some View {
        AssistantPanel(inWindow: true)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.palette.surface)
            .frame(minWidth: 360, minHeight: 440)
    }
}
