import AppKit
import SwiftUI
import WidgetKit

// Renderiza las vistas reales de los widgets a PNG, en los tres tamaños y en claro/oscuro, para
// previsualizar el portafolio sin instalar la extensión. Usa ImageRenderer (macOS 13+).

// Tamaños aproximados de los widgets de macOS (puntos).
let sizes: [(WidgetFamily, CGSize)] = [
    (.systemSmall, CGSize(width: 170, height: 170)),
    (.systemMedium, CGSize(width: 364, height: 170)),
    (.systemLarge, CGSize(width: 364, height: 382)),
]

// Carga un versículo real del JSON generado (por ruta, ya que aquí no hay Bundle de widget).
func loadVerse() -> DailyVerse {
    let path = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "App/Sources/BibliaWidgets/Resources/verses-of-day.json"
    if let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
       let list = try? JSONDecoder().decode([DailyVerse].self, from: data),
       let pick = list.first(where: { $0.ref == "Juan 3:16" }) ?? list.first {
        return pick
    }
    return .fallback
}

let outDir = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "build/widget-snapshots"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let verse = loadVerse()
let verseEntry = VerseEntry(date: Date(), verse: verse)
let sample = WidgetSharedState(
    lastBook: 43, lastChapter: 3, lastReference: "Juan 3",
    lastTranslation: "RV1909",
    lastSnippet: "Había un hombre de los fariseos que se llamaba Nicodemo, príncipe de los judíos.",
    streakDays: 5, readToday: true,
    last7: [false, true, true, true, false, true, true], totalDays: 23,
    calYear: 2026, calMonth: 12,
    monthDays: [1, 2, 3, 5, 6, 8, 9, 10, 12, 15, 16, 17, 18, 19, 22, 23],
    plan: WidgetSharedState.PlanProgress(title: "Los Evangelios en 30 días", dayCurrent: 8, dayTotal: 30,
                                         completed: 7, todayReference: "Mateo 8–9", todayDone: false),
    updatedAt: Date())
let readingEntry = ReadingEntry(date: Date(), state: sample)

@MainActor
func render<V: View>(_ view: V, size: CGSize, scheme: ColorScheme, name: String) {
    let palette = Codice.current(scheme)
    let wrapped = ZStack {
        CodiceBackground(palette: palette)
        view.padding(16)
    }
        .environment(\.colorScheme, scheme)
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

    let renderer = ImageRenderer(content: wrapped)
    renderer.scale = 2.0
    guard let img = renderer.nsImage,
          let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: NSBitmapImageRep.FileType.png, properties: [:]) else {
        print("fallo al renderizar \(name)"); return
    }
    let url = URL(fileURLWithPath: outDir).appendingPathComponent("\(name).png")
    try? png.write(to: url)
    print("escrito \(url.lastPathComponent)")
}

@MainActor
func run() {
    for (family, size) in sizes {
        let suffix: String
        switch family {
        case .systemSmall: suffix = "small"
        case .systemLarge: suffix = "large"
        default: suffix = "medium"
        }
        for (scheme, sname) in [(ColorScheme.light, "light"), (ColorScheme.dark, "dark")] {
            render(VerseOfDayView(entry: verseEntry, forcedFamily: family), size: size, scheme: scheme,
                   name: "verse-\(suffix)-\(sname)")
            if family != .systemLarge {
                render(ContinueReadingView(entry: readingEntry, forcedFamily: family), size: size, scheme: scheme,
                       name: "continue-\(suffix)-\(sname)")
                render(StreakView(entry: readingEntry, forcedFamily: family), size: size, scheme: scheme,
                       name: "streak-\(suffix)-\(sname)")
                render(QuickActionsView(entry: readingEntry, forcedFamily: family, renderLinks: false), size: size, scheme: scheme,
                       name: "actions-\(suffix)-\(sname)")
                render(PlanProgressView(entry: readingEntry, forcedFamily: family), size: size, scheme: scheme,
                       name: "plan-\(suffix)-\(sname)")
            }
            if family != .systemSmall {
                render(StreakCalendarView(entry: readingEntry, forcedFamily: family), size: size, scheme: scheme,
                       name: "calendar-\(suffix)-\(sname)")
            }
        }
    }
}

MainActor.assumeIsolated { run() }
