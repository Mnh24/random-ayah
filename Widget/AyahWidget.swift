import SwiftUI
import WidgetKit

// MARK: - Timelines

struct Shown<Item>: TimelineEntry {
    let date: Date
    let item: Item
    let settings: AppSettings
}

private func makeEntries<Item>(_ settings: AppSettings, all: Bool, item: (Int) -> Item) -> [Shown<Item>] {
    let now = Date()
    let first = Quran.slot(at: now, minutes: settings.minutes)
    // iOS stops a widget that needs over 30 MB and allows about 40 loads a day,
    // so the quick timers get about an hour at a time and the slow ones few pictures
    let count = !all ? 1 : settings.minutes <= 2 ? 90 / (settings.minutes + 1) + 10 : settings.minutes <= 5 ? 24 : min(16, max(3, 720 / settings.minutes))
    return (0..<count).map { step in
        Shown(date: step == 0 ? now : Quran.start(of: first + step, minutes: settings.minutes),
              item: item(first + step + settings.skip), settings: settings)
    }
}

extension CardSize {
    init(_ family: WidgetFamily) {
        self = family == .systemSmall ? .small : family == .systemMedium ? .medium : .large
    }
}

struct HomeAyahProvider: TimelineProvider {
    let style: HomeStyle
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<Ayah>] {
        var settings = Courier.settings()
        settings.homeStyle = style
        return makeEntries(settings, all: all, item: Quran.light(limit: style.limit(CardSize(family))))
    }
    func placeholder(in context: Context) -> Shown<Ayah> { entries(context.family, all: false)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Shown<Ayah>) -> Void) { completion(entries(context.family, all: false)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Shown<Ayah>>) -> Void) {
        completion(Timeline(entries: entries(context.family, all: true), policy: .atEnd))
    }
}

struct HomeWordProvider: TimelineProvider {
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<QuranWord>] {
        let settings = Courier.settings()
        let words = Quran.shuffledWords(limit: family == .systemSmall ? 32 : .max)
        return makeEntries(settings, all: all) { Quran.pick(words, slot: $0) }
    }
    func placeholder(in context: Context) -> Shown<QuranWord> { entries(context.family, all: false)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Shown<QuranWord>) -> Void) { completion(entries(context.family, all: false)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Shown<QuranWord>>) -> Void) {
        completion(Timeline(entries: entries(context.family, all: true), policy: .atEnd))
    }
}

struct LockAyahProvider: TimelineProvider {
    let style: LockStyle
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<Ayah>] {
        var settings = Courier.settings()
        settings.lockStyle = style
        return makeEntries(settings, all: all, item: Quran.light(limit: style.limit))
    }
    func placeholder(in context: Context) -> Shown<Ayah> { entries(context.family, all: false)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Shown<Ayah>) -> Void) { completion(entries(context.family, all: false)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Shown<Ayah>>) -> Void) {
        completion(Timeline(entries: entries(context.family, all: true), policy: .atEnd))
    }
}

struct LockWordProvider: TimelineProvider {
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<QuranWord>] {
        let settings = Courier.settings()
        let words = Quran.shuffledWords(limit: 34)
        return makeEntries(settings, all: all) { Quran.pick(words, slot: $0) }
    }
    func placeholder(in context: Context) -> Shown<QuranWord> { entries(context.family, all: false)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Shown<QuranWord>) -> Void) { completion(entries(context.family, all: false)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Shown<QuranWord>>) -> Void) {
        completion(Timeline(entries: entries(context.family, all: true), policy: .atEnd))
    }
}

// MARK: - Views

struct HomeAyahView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Shown<Ayah>
    var body: some View {
        let s = entry.settings
        HomeCard(ayah: entry.item, style: s.homeStyle, size: CardSize(family), textSize: s.textSize,
                 hijri: s.showHijri ? Hijri.text(for: entry.date, offset: s.hijriOffset) : nil)
            .containerBackground(for: .widget) { HomeBackground(style: s.homeStyle, size: CardSize(family)) }
            .widgetURL(URL(string: "quranapp://ayah/\(entry.item.id)"))
    }
}

struct HomeWordView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Shown<QuranWord>
    var body: some View {
        let style = HomeStyle.qubba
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
                        Text(dated ? hijri("d") : num(entry.item.number)).font(.system(size: 20, weight: .bold))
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
                LockWordCard(word: entry.item, icon: "lock-star")
            }
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "quranapp://root/\(entry.item.root)"))
    }
}

// MARK: - Widgets

/// A widget type of its own for each style, because iOS only shows types in its list.
protocol HomeTag { static var style: HomeStyle { get } }
enum Noor: HomeTag { static let style = HomeStyle.noor }
enum Hilal: HomeTag { static let style = HomeStyle.hilal }
enum Mihrab: HomeTag { static let style = HomeStyle.mihrab }
enum Qubba: HomeTag { static let style = HomeStyle.qubba }
enum Sada: HomeTag { static let style = HomeStyle.sada }
enum GlassTag: HomeTag { static let style = HomeStyle.glass }

struct HomeAyahWidget<Tag: HomeTag>: Widget {
    var body: some WidgetConfiguration {
        // The first style keeps the name of the only widget of version 2.1, so that one stays on the Home Screen
        let kind = Tag.style == .noor ? "quran.home.ayah" : "quran.home.\(Tag.style.rawValue)"
        return StaticConfiguration(kind: kind, provider: HomeAyahProvider(style: Tag.style)) { HomeAyahView(entry: $0) }
            .configurationDisplayName(Tag.style.name)
            .description("ئایەت · Ayah")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

struct HomeWordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.home.word", provider: HomeWordProvider()) { HomeWordView(entry: $0) }
            .configurationDisplayName("وشە · Word")
            .description("وشەیەک و واتاکەی · A word and its meaning")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

protocol LockTag { static var style: LockStyle { get } }
enum LockClassic: LockTag { static let style = LockStyle.classic }
enum LockHilal: LockTag { static let style = LockStyle.hilal }
enum LockMihrab: LockTag { static let style = LockStyle.mihrab }
enum LockDome: LockTag { static let style = LockStyle.dome }
enum LockStar: LockTag { static let style = LockStyle.star }
enum LockLamp: LockTag { static let style = LockStyle.lamp }
enum LockBox: LockTag { static let style = LockStyle.box }
enum LockDate: LockTag { static let style = LockStyle.date }

struct LockAyahWidget<Tag: LockTag>: Widget {
    var body: some WidgetConfiguration {
        let kind = Tag.style == .classic ? "quran.lock.ayah" : "quran.lock.\(Tag.style.rawValue)"
        let small = Tag.style == .classic || Tag.style == .date
        return StaticConfiguration(kind: kind, provider: LockAyahProvider(style: Tag.style)) { LockAyahView(entry: $0) }
            .configurationDisplayName(Tag.style.name)
            .description("ئایەت · Ayah")
            .supportedFamilies(small ? [.accessoryRectangular, .accessoryCircular, .accessoryInline] : [.accessoryRectangular])
    }
}

struct LockWordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.word", provider: LockWordProvider()) { LockWordView(entry: $0) }
            .configurationDisplayName("وشە · Word")
            .description("وشەیەک و واتاکەی · A word and its meaning")
            .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

@main
struct QuranWidgets: WidgetBundle {
    var body: some Widget {
        HomeWidgets().body
        LockWidgets().body
        MoreLockWidgets().body
        DayWidgets().body
    }
}
struct HomeWidgets: WidgetBundle {
    var body: some Widget {
        PrayerWidget()
        HomeAyahWidget<Noor>()
        HomeAyahWidget<Hilal>()
        HomeAyahWidget<Mihrab>()
        HomeAyahWidget<Qubba>()
        HomeAyahWidget<Sada>()
        HomeAyahWidget<GlassTag>()
        HomeWordWidget()
    }
}
struct LockWidgets: WidgetBundle {
    var body: some Widget {
        LockAyahWidget<LockClassic>()
        LockAyahWidget<LockHilal>()
        LockAyahWidget<LockMihrab>()
        LockAyahWidget<LockDome>()
        LockAyahWidget<LockStar>()
    }
}
struct MoreLockWidgets: WidgetBundle {
    var body: some Widget {
        LockAyahWidget<LockLamp>()
        LockAyahWidget<LockBox>()
        LockAyahWidget<LockDate>()
        LockWordWidget()
    }
}
