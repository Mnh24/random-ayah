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
    // iOS stops a widget that needs over 30 MB, so only a few pictures are made at a time
    let count = all ? min(16, max(3, 720 / settings.minutes)) : 1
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
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<Ayah>] {
        let settings = AppSettings.load()
        return makeEntries(settings, all: all, item: Quran.light(limit: settings.homeStyle.limit(CardSize(family))))
    }
    func placeholder(in context: Context) -> Shown<Ayah> { entries(context.family, all: false)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Shown<Ayah>) -> Void) { completion(entries(context.family, all: false)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Shown<Ayah>>) -> Void) {
        completion(Timeline(entries: entries(context.family, all: true), policy: .atEnd))
    }
}

struct HomeWordProvider: TimelineProvider {
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<QuranWord>] {
        let settings = AppSettings.load()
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
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<Ayah>] {
        let settings = AppSettings.load()
        return makeEntries(settings, all: all, item: Quran.light(limit: settings.lockStyle.limit))
    }
    func placeholder(in context: Context) -> Shown<Ayah> { entries(context.family, all: false)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Shown<Ayah>) -> Void) { completion(entries(context.family, all: false)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Shown<Ayah>>) -> Void) {
        completion(Timeline(entries: entries(context.family, all: true), policy: .atEnd))
    }
}

struct LockWordProvider: TimelineProvider {
    private func entries(_ family: WidgetFamily, all: Bool) -> [Shown<QuranWord>] {
        let settings = AppSettings.load()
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
        StaticConfiguration(kind: "quran.home.ayah", provider: HomeAyahProvider()) { HomeAyahView(entry: $0) }
            .configurationDisplayName("ئایەت · Ayah")
            .description("ئایەتێکی قورئان · An ayah of the Quran")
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

struct LockAyahWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.ayah", provider: LockAyahProvider()) { LockAyahView(entry: $0) }
            .configurationDisplayName("ئایەت · Ayah")
            .description("ئایەتێکی قورئان · An ayah of the Quran")
            .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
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
        HomeAyahWidget()
        HomeWordWidget()
        LockAyahWidget()
        LockWordWidget()
    }
}
