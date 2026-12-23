import AppKit
import SwiftUI
import WidgetKit

// Renderiza las vistas reales de los widgets a PNG, en sus tamaños y en claro/oscuro, para compararlas con el
// diseño sin instalar la extensión. Usa ImageRenderer (macOS 13+). Uso: [verses-of-day.json] [carpeta de salida].
// Termina con código distinto de 0 si algo no se renderiza.

// Tamaños de los widgets del diseño (puntos).
let sizes: [WidgetFamily: (String, CGSize)] = [
    .systemSmall: ("small", CGSize(width: 170, height: 170)),
    .systemMedium: ("medium", CGSize(width: 364, height: 170)),
    .systemLarge: ("large", CGSize(width: 364, height: 382)),
]

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

// Versículos del JSON de la extensión (por ruta, ya que aquí no hay Bundle de widget).
let versesPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "App/Sources/BibliaWidgets/Resources/verses-of-day.json"
guard let versesData = try? Data(contentsOf: URL(fileURLWithPath: versesPath)),
      let verses = try? JSONDecoder().decode([DailyVerse].self, from: versesData),
      let verse = verses.first(where: { $0.ref == "Salmos 119:105" }),
      let longVerse = verses.max(by: { $0.text.count < $1.text.count })
else { fail("no se pudo leer \(versesPath)") }

// Literata, de la copia de la app (aquí tampoco hay Bundle).
WidgetFonts.directory = URL(fileURLWithPath: "App/Resources/Fonts")
guard WidgetFonts.literata else { fail("no se pudo registrar Literata (ejecutar desde la raíz del repo)") }

let outDir = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "build/widget-snapshots"
do { try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true) }
catch { fail("no se pudo crear \(outDir): \(error)") }

func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}
let today = day(2026, 12, 23)

let sample = WidgetSharedState(
    lastBook: 43, lastChapter: 3, lastReference: "Juan 3",
    lastTranslation: "RV1909",
    lastSnippet: "Y HABÍA un hombre de los Fariseos que se llamaba Nicodemo, príncipe de los Judíos. Este vino á Jesús de noche, y díjole: Rabbí, sabemos que has venido de Dios",
    streakDays: 5, readToday: true,
    last7: [true, false, true, true, true, true, true], totalDays: 64,
    calYear: 2026, calMonth: 12,
    monthDays: [1, 2, 3, 5, 6, 7, 9, 10, 12, 13, 14, 15, 16, 17, 19, 20, 21, 22, 23],
    plan: WidgetSharedState.PlanProgress(title: "Los Evangelios en 30 días", dayCurrent: 24, dayTotal: 30,
                                         completed: 23, todayReference: "Juan 2–4", todayDone: false),
    updatedAt: today)

func state(_ change: (inout WidgetSharedState) -> Void) -> WidgetSharedState {
    var s = sample
    change(&s)
    return s
}
func reading(_ s: WidgetSharedState, _ date: Date = today) -> ReadingEntry { ReadingEntry(date: date, state: s) }

// Estados límite.
let unread = reading(state { $0.streakDays = 4; $0.readToday = false; $0.last7[6] = false
                             $0.monthDays.removeLast() })
let noStreak = reading(state { $0.streakDays = 0; $0.readToday = false; $0.last7 = Array(repeating: false, count: 7)
                               $0.totalDays = 0; $0.monthDays = [] })
let oneDay = reading(state { $0.streakDays = 1; $0.totalDays = 1; $0.last7 = [false, false, false, false, false, false, true]
                             $0.monthDays = [23] })
let noPlan = reading(state { $0.plan = nil })
// Mayo de 2027 empieza en sábado: 6 filas.
let sixWeeks = reading(state { $0.calYear = 2027; $0.calMonth = 5; $0.streakDays = 8
                               $0.monthDays = [1, 2, 3, 8, 9, 14, 15, 16, 17, 24, 25, 26, 27, 28, 29, 30, 31] },
                       day(2027, 5, 31))
let psalm = reading(state { $0.lastChapter = 119; $0.lastReference = "Salmos 119"; $0.streakDays = 365; $0.totalDays = 1234 })
let corinthians = reading(state { $0.lastChapter = 13; $0.lastReference = "1 Corintios 13" })
let songs = reading(state { $0.lastChapter = 2; $0.lastReference = "Cantar de los Cantares 2" })
let longPlan = reading(state {
    $0.plan = WidgetSharedState.PlanProgress(title: "Toda la Biblia en orden cronológico en 90 días",
                                             dayCurrent: 62, dayTotal: 90, completed: 61,
                                             todayReference: "2 Crónicas 29–32", todayDone: true)
})

var written = 0

@MainActor
func render<V: View>(_ name: String, _ family: WidgetFamily, mono: Bool = false,
                     @ViewBuilder _ view: (WidgetFamily) -> V) {
    let (suffix, size) = sizes[family]!
    for (scheme, sname) in [(ColorScheme.light, "light"), (ColorScheme.dark, "dark")] {
        let content = view(family)
        let wrapped = ZStack {
            CodiceBackground(palette: Codice.current(scheme))
            content
        }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .environment(\.colorScheme, scheme)

        let renderer = ImageRenderer(content: wrapped)
        renderer.scale = 2.0
        let file = "\(name)-\(suffix)-\(sname).png"
        guard let img = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
        else { fail("no se pudo renderizar \(file)") }
        do { try png.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(file)) }
        catch { fail("no se pudo escribir \(file): \(error)") }
        written += 1
    }
}

@MainActor
func run() {
    for f in [WidgetFamily.systemSmall, .systemMedium, .systemLarge] {
        render("verse", f) { VerseOfDayView(entry: VerseEntry(date: today, verse: verse), forcedFamily: $0) }
        render("verse-largo", f) { VerseOfDayView(entry: VerseEntry(date: today, verse: longVerse), forcedFamily: $0) }
        for (name, entry) in [("calendar", reading(sample)), ("calendar-6semanas", sixWeeks), ("calendar-vacio", noStreak)] {
            render(name, f) { StreakCalendarView(entry: entry, forcedFamily: $0) }
        }
    }
    for f in [WidgetFamily.systemSmall, .systemMedium] {
        for (name, entry) in [("continue", reading(sample)), ("continue-salmos119", psalm),
                              ("continue-1corintios13", corinthians), ("continue-cantares", songs)] {
            render(name, f) { ContinueReadingView(entry: entry, forcedFamily: $0) }
        }
        for (name, entry) in [("streak", reading(sample)), ("streak-sinleer", unread), ("streak-sinracha", noStreak),
                              ("streak-undia", oneDay), ("streak-cifras", psalm)] {
            render(name, f) { StreakView(entry: entry, forcedFamily: $0) }
        }
        for (name, entry) in [("plan", reading(sample)), ("plan-sinplan", noPlan), ("plan-90dias", longPlan)] {
            render(name, f) { PlanProgressView(entry: entry, forcedFamily: $0) }
        }
        render("actions", f) { QuickActionsView(entry: reading(sample), forcedFamily: $0, renderLinks: false) }
    }
    print("\(written) capturas en \(outDir)")
}

MainActor.assumeIsolated { run() }
