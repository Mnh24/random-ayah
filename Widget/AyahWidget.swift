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
    case app, moon, dome, arch, andalus, tile, lantern, glass, emerald, night, paper, gold, simple
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static let caseDisplayRepresentations: [HomeStyleChoice: DisplayRepresentation] = [
        .app: "Same as the app", .moon: "هیلال · Crescent", .dome: "گومەز · Dome", .arch: "میحراب · Mihrab",
        .andalus: "ئەندەلوس · Andalus", .tile: "کاشی · Tiles", .lantern: "فانۆس · Lantern", .glass: "شووشە · Glass",
        .emerald: "زمرود · Emerald", .night: "شەو · Night", .paper: "موسحەف · Mushaf", .gold: "زێڕین · Gold", .simple: "سادە · Simple"
    ]
}

enum LockStyleChoice: String, AppEnum {
    case app, classic, moon, dome, arch, large, boxed, line, date
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static let caseDisplayRepresentations: [LockStyleChoice: DisplayRepresentation] = [
        .app: "Same as the app", .classic: "ئایەت و سوورەت · Ayah and surah", .moon: "هیلال · Crescent", .dome: "گومەز · Dome",
        .arch: "میحراب · Mihrab", .large: "تەنها ئایەت · Ayah only", .boxed: "چوارچێوە · Box", .line: "هێڵ · Side line",
        .date: "بەرواری کۆچی · Hijri date"
    ]
}

struct HomeConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Style and timer"
    @Parameter(title: "Style", default: .app) var style: HomeStyleChoice
    @Parameter(title: "Change every", default: .app) var interval: IntervalChoice
}

struct LockConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Style and timer"
    @Parameter(title: "Style", default: .app) var style: LockStyleChoice
    @Parameter(title: "Change every", default: .app) var interval: IntervalChoice
}

// MARK: - Timelines

struct Shown<Item>: TimelineEntry {
    let date: Date
    let item: Item
    let settings: AppSettings
}

private func makeEntries<Item>(_ list: [Item], _ settings: AppSettings, all: Bool) -> [Shown<Item>] {
    let now = Date()
    let first = Quran.slot(at: now, minutes: settings.minutes)
    // Up to 12 hours ahead, 72 pictures at most, and always a few of them
    let count = all ? min(72, max(3, 720 / settings.minutes)) : 1
    return (0..<count).map { step in
        Shown(date: step == 0 ? now : Quran.start(of: first + step, minutes: settings.minutes),
              item: Quran.pick(list, slot: first + step + settings.skip), settings: settings)
    }
}

private func homeSettings(_ configuration: HomeConfiguration?) -> AppSettings {
    var settings = AppSettings.load()
    if let style = configuration.flatMap({ HomeStyle(rawValue: $0.style.rawValue) }) { settings.homeStyle = style }
    if let minutes = configuration?.interval.minutes { settings.minutes = minutes }
    return settings
}

private func lockSettings(_ configuration: LockConfiguration?) -> AppSettings {
    var settings = AppSettings.load()
    if let style = configuration.flatMap({ LockStyle(rawValue: $0.style.rawValue) }) { settings.lockStyle = style }
    if let minutes = configuration?.interval.minutes { settings.minutes = minutes }
    return settings
}

extension CardSize {
    init(_ family: WidgetFamily) {
        self = family == .systemSmall ? .small : family == .systemMedium ? .medium : .large
    }
}

struct HomeAyahProvider: AppIntentTimelineProvider {
    private func entries(_ configuration: HomeConfiguration?, _ family: WidgetFamily, all: Bool) -> [Shown<Ayah>] {
        let settings = homeSettings(configuration)
        return makeEntries(Quran.shuffled(limit: settings.homeStyle.limit(CardSize(family))), settings, all: all)
    }
    func placeholder(in context: Context) -> Shown<Ayah> { entries(nil, context.family, all: false)[0] }
    func snapshot(for configuration: HomeConfiguration, in context: Context) async -> Shown<Ayah> {
        entries(configuration, context.family, all: false)[0]
    }
    func timeline(for configuration: HomeConfiguration, in context: Context) async -> Timeline<Shown<Ayah>> {
        Timeline(entries: entries(configuration, context.family, all: true), policy: .atEnd)
    }
}

struct HomeWordProvider: AppIntentTimelineProvider {
    private func entries(_ configuration: HomeConfiguration?, _ family: WidgetFamily, all: Bool) -> [Shown<QuranWord>] {
        makeEntries(Quran.shuffledWords(limit: family == .systemSmall ? 32 : .max), homeSettings(configuration), all: all)
    }
    func placeholder(in context: Context) -> Shown<QuranWord> { entries(nil, context.family, all: false)[0] }
    func snapshot(for configuration: HomeConfiguration, in context: Context) async -> Shown<QuranWord> {
        entries(configuration, context.family, all: false)[0]
    }
    func timeline(for configuration: HomeConfiguration, in context: Context) async -> Timeline<Shown<QuranWord>> {
        Timeline(entries: entries(configuration, context.family, all: true), policy: .atEnd)
    }
}

struct LockAyahProvider: AppIntentTimelineProvider {
    private func entries(_ configuration: LockConfiguration?, all: Bool) -> [Shown<Ayah>] {
        let settings = lockSettings(configuration)
        return makeEntries(Quran.shuffled(limit: settings.lockStyle.limit), settings, all: all)
    }
    func placeholder(in context: Context) -> Shown<Ayah> { entries(nil, all: false)[0] }
    func snapshot(for configuration: LockConfiguration, in context: Context) async -> Shown<Ayah> { entries(configuration, all: false)[0] }
    func timeline(for configuration: LockConfiguration, in context: Context) async -> Timeline<Shown<Ayah>> {
        Timeline(entries: entries(configuration, all: true), policy: .atEnd)
    }
}

struct LockWordProvider: AppIntentTimelineProvider {
    private func entries(_ configuration: LockConfiguration?, all: Bool) -> [Shown<QuranWord>] {
        makeEntries(Quran.shuffledWords(limit: 34), lockSettings(configuration), all: all)
    }
    func placeholder(in context: Context) -> Shown<QuranWord> { entries(nil, all: false)[0] }
    func snapshot(for configuration: LockConfiguration, in context: Context) async -> Shown<QuranWord> { entries(configuration, all: false)[0] }
    func timeline(for configuration: LockConfiguration, in context: Context) async -> Timeline<Shown<QuranWord>> {
        Timeline(entries: entries(configuration, all: true), policy: .atEnd)
    }
}

// MARK: - Views

struct HomeAyahView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Shown<Ayah>
    var body: some View {
        let s = entry.settings
        HomeCard(ayah: entry.item, style: s.homeStyle, size: CardSize(family), font: s.font, textSize: s.textSize,
                 hijri: s.showHijri ? Hijri.text(for: entry.date, offset: s.hijriOffset) : nil)
            .containerBackground(for: .widget) { HomeBackground(style: s.homeStyle, size: CardSize(family)) }
            .widgetURL(URL(string: "quranapp://ayah/\(entry.item.id)"))
    }
}

struct HomeWordView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Shown<QuranWord>
    var body: some View {
        let style = entry.settings.homeStyle
        WordCard(word: entry.item, style: style, size: CardSize(family))
            .containerBackground(for: .widget) { HomeBackground(style: style, size: CardSize(family)) }
            .widgetURL(URL(string: "quranapp://root/\(entry.item.root)"))
    }
}

struct LockAyahView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Shown<Ayah>
    private func hijri(_ format: String = "d MMMM y") -> String {
        Hijri.text(for: entry.date, offset: entry.settings.hijriOffset, format: format)
    }
    var body: some View {
        let dated = entry.settings.lockStyle == .date
        Group {
            switch family {
            case .accessoryInline:
                Text(dated ? hijri() : entry.item.reference)
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(dated ? hijri("d") : arabicDigits(entry.item.number)).font(.system(size: 20, weight: .bold))
                        Text(dated ? hijri("MMMM") : Quran.surahNames[entry.item.surah - 1]).font(.system(size: 11, weight: .medium))
                    }
                    .lineLimit(1).minimumScaleFactor(0.5).padding(6)
                }
            default:
                LockCard(ayah: entry.item, style: entry.settings.lockStyle, hijri: hijri())
            }
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "quranapp://ayah/\(entry.item.id)"))
    }
}

struct LockWordView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Shown<QuranWord>
    var body: some View {
        Group {
            if family == .accessoryInline {
                Text("\(entry.item.text): \(entry.item.meaning)")
            } else {
                LockWordCard(word: entry.item, icon: entry.settings.lockStyle.icon)
            }
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "quranapp://root/\(entry.item.root)"))
    }
}

// MARK: - Widgets

struct HomeAyahWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "AyahHomeWidget", intent: HomeConfiguration.self, provider: HomeAyahProvider()) { HomeAyahView(entry: $0) }
            .configurationDisplayName("ئایەت · Ayah")
            .description("ئایەتێکی قورئان · An ayah of the Quran")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

struct HomeWordWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "WordHomeWidget", intent: HomeConfiguration.self, provider: HomeWordProvider()) { HomeWordView(entry: $0) }
            .configurationDisplayName("وشە · Word")
            .description("وشەیەک و واتاکەی · A word and its meaning")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

struct LockAyahWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "AyahWidget", intent: LockConfiguration.self, provider: LockAyahProvider()) { LockAyahView(entry: $0) }
            .configurationDisplayName("ئایەت · Ayah")
            .description("ئایەتێکی قورئان · An ayah of the Quran")
            .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct LockWordWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "WordLockWidget", intent: LockConfiguration.self, provider: LockWordProvider()) { LockWordView(entry: $0) }
            .configurationDisplayName("وشە · Word")
            .description("وشەیەک و واتاکەی · A word and its meaning")
            .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

@main
struct QuranWidgets: WidgetBundle {
    var body: some Widget {
        HomeAyahWidget()
        HomeWordWidget()
        LockAyahWidget()
        LockWordWidget()
    }
}
