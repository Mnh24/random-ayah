import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Choices in "Edit Widget"

enum IntervalChoice: String, AppEnum {
    case app, m5, m10, m15, m30, m60, m180, m360, m720, m1440

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Change every"
    static let caseDisplayRepresentations: [IntervalChoice: DisplayRepresentation] = [
        .app: "Same as the app", .m5: "5 minutes", .m10: "10 minutes", .m15: "15 minutes", .m30: "30 minutes",
        .m60: "1 hour", .m180: "3 hours", .m360: "6 hours", .m720: "12 hours", .m1440: "Every day"
    ]
    var minutes: Int? { Int(rawValue.dropFirst()) }
}

enum HomeStyleChoice: String, AppEnum {
    case app, glass, emerald, night, paper, gold, simple

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static let caseDisplayRepresentations: [HomeStyleChoice: DisplayRepresentation] = [
        .app: "Same as the app", .glass: "Glass", .emerald: "Emerald", .night: "Night",
        .paper: "Mushaf page", .gold: "Gold", .simple: "Simple"
    ]
}

enum LockStyleChoice: String, AppEnum {
    case app, classic, large, boxed, line, date

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static let caseDisplayRepresentations: [LockStyleChoice: DisplayRepresentation] = [
        .app: "Same as the app", .classic: "Ayah and surah", .large: "Ayah only",
        .boxed: "Glass box", .line: "Side line", .date: "Hijri date"
    ]
}

struct HomeConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Ayah"
    static let description = IntentDescription("Choose the style and how often the ayah changes.")

    @Parameter(title: "Style", default: .app) var style: HomeStyleChoice
    @Parameter(title: "Change every", default: .app) var interval: IntervalChoice
}

struct LockConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Ayah"
    static let description = IntentDescription("Choose the style and how often the ayah changes.")

    @Parameter(title: "Style", default: .app) var style: LockStyleChoice
    @Parameter(title: "Change every", default: .app) var interval: IntervalChoice
}

// MARK: - Timelines

struct AyahEntry: TimelineEntry {
    let date: Date
    let ayah: Ayah
    let settings: AppSettings
}

private func makeEntries(_ settings: AppSettings, limit: Int, all: Bool) -> [AyahEntry] {
    let list = Quran.shuffled(limit: limit)
    let now = Date()
    let first = Quran.slot(at: now, minutes: settings.minutes)
    // Up to 12 hours ahead, 72 pictures at most, and always a few of them
    let count = all ? min(72, max(3, 720 / settings.minutes)) : 1
    return (0..<count).map { step in
        AyahEntry(date: step == 0 ? now : Quran.start(of: first + step, minutes: settings.minutes),
                  ayah: Quran.ayah(in: list, slot: first + step + settings.skip),
                  settings: settings)
    }
}

struct HomeProvider: AppIntentTimelineProvider {
    private func entries(_ configuration: HomeConfiguration?, _ family: WidgetFamily, all: Bool) -> [AyahEntry] {
        var settings = AppSettings.load()
        if let style = configuration.flatMap({ HomeStyle(rawValue: $0.style.rawValue) }) { settings.homeStyle = style }
        if let minutes = configuration?.interval.minutes { settings.minutes = minutes }
        return makeEntries(settings, limit: CardSize(family).limit, all: all)
    }
    func placeholder(in context: Context) -> AyahEntry { entries(nil, context.family, all: false)[0] }
    func snapshot(for configuration: HomeConfiguration, in context: Context) async -> AyahEntry {
        entries(configuration, context.family, all: false)[0]
    }
    func timeline(for configuration: HomeConfiguration, in context: Context) async -> Timeline<AyahEntry> {
        Timeline(entries: entries(configuration, context.family, all: true), policy: .atEnd)
    }
}

struct LockProvider: AppIntentTimelineProvider {
    private func entries(_ configuration: LockConfiguration?, all: Bool) -> [AyahEntry] {
        var settings = AppSettings.load()
        if let style = configuration.flatMap({ LockStyle(rawValue: $0.style.rawValue) }) { settings.lockStyle = style }
        if let minutes = configuration?.interval.minutes { settings.minutes = minutes }
        return makeEntries(settings, limit: settings.lockStyle.limit, all: all)
    }
    func placeholder(in context: Context) -> AyahEntry { entries(nil, all: false)[0] }
    func snapshot(for configuration: LockConfiguration, in context: Context) async -> AyahEntry {
        entries(configuration, all: false)[0]
    }
    func timeline(for configuration: LockConfiguration, in context: Context) async -> Timeline<AyahEntry> {
        Timeline(entries: entries(configuration, all: true), policy: .atEnd)
    }
}

extension CardSize {
    init(_ family: WidgetFamily) {
        switch family {
        case .systemSmall: self = .small
        case .systemMedium: self = .medium
        default: self = .large
        }
    }
}

// MARK: - Widgets

struct HomeEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AyahEntry
    var body: some View {
        let settings = entry.settings
        HomeCard(ayah: entry.ayah, style: settings.homeStyle, size: CardSize(family), font: settings.font,
                 textSize: settings.textSize,
                 hijri: settings.showHijri ? Hijri.text(for: entry.date, offset: settings.hijriOffset) : nil)
            .containerBackground(for: .widget) { HomeBackground(style: settings.homeStyle) }
    }
}

struct LockEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AyahEntry
    private func hijri(_ format: String = "d MMMM y") -> String {
        Hijri.text(for: entry.date, offset: entry.settings.hijriOffset, format: format)
    }
    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(entry.settings.lockStyle == .date ? hijri() : entry.ayah.reference)
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(entry.settings.lockStyle == .date ? hijri("d") : entry.ayah.numberInArabic)
                            .font(.system(size: 20, weight: .bold))
                        Text(entry.settings.lockStyle == .date ? hijri("MMMM") : Quran.surahNames[entry.ayah.surah - 1])
                            .font(.system(size: 11, weight: .medium))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(6)
                }
            default:
                LockCard(ayah: entry.ayah, style: entry.settings.lockStyle, hijri: hijri())
            }
        }
        .containerBackground(.clear, for: .widget)
    }
}

struct AyahHomeWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "AyahHomeWidget", intent: HomeConfiguration.self, provider: HomeProvider()) {
            HomeEntryView(entry: $0)
        }
        .configurationDisplayName("Random Ayah")
        .description("Touch and hold the widget to choose its style and timer.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct AyahLockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "AyahWidget", intent: LockConfiguration.self, provider: LockProvider()) {
            LockEntryView(entry: $0)
        }
        .configurationDisplayName("Random Ayah")
        .description("Tap the widget while customizing to choose its style and timer.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

@main
struct AyahWidgets: WidgetBundle {
    var body: some Widget {
        AyahHomeWidget()
        AyahLockWidget()
    }
}
