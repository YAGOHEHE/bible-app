import SwiftUI
import WidgetKit

/// Portafolio de widgets de Biblia (macOS 14+, Centro de Notificaciones y escritorio).
@main
struct BibliaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        VerseOfDayWidget()
        ContinueReadingWidget()
        StreakWidget()
        StreakCalendarWidget()
        PlanProgressWidget()
        QuickActionsWidget()
    }
}
