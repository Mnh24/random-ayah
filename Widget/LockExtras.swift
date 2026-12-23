import AppIntents
import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry {
    let date: Date
    let now: PrayerNow
    let today: Today
    let hijriOffset: Int
}

/// A new picture at each prayer time and at midnight.
struct DayProvider: TimelineProvider {
    private func entry(_ date: Date, _ s: AppSettings) -> DayEntry {
        DayEntry(date: date, now: PrayerNow(date: date, place: s.place ?? .erbil, offsets: s.offsets, hijriOffset: s.hijriOffset), today: (s.today ?? Today()).on(date), hijriOffset: s.hijriOffset)
    }
    func placeholder(in context: Context) -> DayEntry { entry(.now, Courier.settings()) }
    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) { completion(entry(.now, Courier.settings())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let s = Courier.settings(), now = Date(), place = s.place ?? .erbil
        let times = [0, 86_400].flatMap { PrayerTimes.times(on: now.addingTimeInterval($0), at: place, offsets: s.offsets) }
        let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86_400))
        let dates = [now] + (times + [midnight]).filter { $0 > now }.sorted().prefix(10)
        completion(Timeline(entries: dates.map { entry($0, s) }, policy: .atEnd))
    }
}

private func link(_ part: String) -> URL? { URL(string: "quranapp://go/\(part)") }

struct LockTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.times", provider: DayProvider()) { entry in
            LockTimes(now: entry.now).containerBackground(.clear, for: .widget).widgetURL(link("daily"))
        }
        .configurationDisplayName("هەر ٥ بانگەکە · Prayer times")
        .description("کاتی هەموو بانگەکان · The times of all prayers")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct LockPrayersWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.prayers", provider: DayProvider()) { entry in
            LockRing(icon: "checkmark", value: entry.today.prayers, total: 5).containerBackground(.clear, for: .widget).widgetURL(link("tracker"))
        }
        .configurationDisplayName("نوێژەکانم · My prayers")
        .description("ژمارەی نوێژەکانی ئەمڕۆ · Prayers of today")
        .supportedFamilies([.accessoryCircular])
    }
}

struct LockReadingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.reading", provider: DayProvider()) { entry in
            LockRing(icon: "book.fill", value: entry.today.read, total: entry.today.goal).containerBackground(.clear, for: .widget).widgetURL(link("read"))
        }
        .configurationDisplayName("لاپەڕەکانی ئەمڕۆ · Pages today")
        .description("ئامانجی ڕۆژانەی خوێندنەوە · Your daily reading goal")
        .supportedFamilies([.accessoryCircular])
    }
}

private struct NameWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry
    var body: some View {
        let name = HolyName.of(entry.date) ?? HolyName(id: 1, name: "ٱللَّهُ", ku: "", ar: "", en: "")
        Group {
            switch family {
            case .accessoryInline: Text("\(name.name) · \(name.meaning)")
            case .accessoryRectangular: LockLines(icon: nil, title: name.name, detail: name.meaning, quran: true)
            default: NameCard(name: name)
            }
        }
        .containerBackground(for: .widget) { if family == .systemSmall { NameBackground() } else { Color.clear } }
        .widgetURL(link("names"))
    }
}

struct NameWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.name", provider: DayProvider()) { NameWidgetView(entry: $0) }
            .configurationDisplayName("ناوی خوا · Name of Allah")
            .description("هەر ڕۆژێک ناوێک و واتاکەی · Each day a name and its meaning")
            .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall])
            .contentMarginsDisabled()
    }
}

private struct ZikrWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry
    var body: some View {
        let zikr = HourZikr(entry.now)
        Group {
            if family == .accessoryCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    Image(systemName: zikr.icon).font(.system(size: 24, weight: .semibold))
                }
            } else {
                LockLines(icon: zikr.icon, title: tr(zikr.title), detail: tr("tapToOpen"))
            }
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(link(zikr.link))
    }
}

struct LockZikrWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.zikr", provider: DayProvider()) { ZikrWidgetView(entry: $0) }
            .configurationDisplayName("زیکری ئەم کاتە · Adhkar now")
            .description("بەیانیان، ئێواران، خەوتن · Morning, evening, sleep")
            .supportedFamilies([.accessoryRectangular, .accessoryCircular])
    }
}

private struct HijriWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry
    var body: some View {
        let text = Hijri.text(for: entry.date, offset: entry.hijriOffset), rest = Hijri.ramadanText(entry.date, offset: entry.hijriOffset)
        Group {
            if family == .accessoryInline { Text("\(text) · \(rest)") } else { LockLines(icon: "moon.stars.fill", title: text, detail: rest) }
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(link("daily"))
    }
}

struct LockHijriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.lock.hijri", provider: DayProvider()) { HijriWidgetView(entry: $0) }
            .configurationDisplayName("کۆچی و ڕەمەزان · Hijri and Ramadan")
            .description("بەرواری کۆچی و ڕۆژەکان تا ڕەمەزان · Hijri date and days until Ramadan")
            .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct HomePrayersWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.home.prayers", provider: DayProvider()) { entry in
            PrayersCard(today: entry.today)
                .containerBackground(for: .widget) { LinearGradient(colors: [rgb(0x142A5C), rgb(0x2B4A86)], startPoint: .top, endPoint: .bottom) }
                .widgetURL(link("tracker"))
        }
        .configurationDisplayName("نوێژەکانم · My prayers")
        .description("ژمارەی نوێژەکانی ئەمڕۆ · Prayers of today")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

// MARK: - Buttons for the bottom of the Lock Screen and the Control Center

@available(iOS 18.0, *)
struct ReadControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "quran.control.read") {
            ControlWidgetButton(action: OpenPart("read")) { Label("القرآن الكريم", systemImage: "book.fill") }
        }
        .displayName("قورئان · Quran")
    }
}
@available(iOS 18.0, *)
struct QiblaControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "quran.control.qibla") {
            ControlWidgetButton(action: OpenPart("qibla")) { Label("القبلة", systemImage: "location.north.circle.fill") }
        }
        .displayName("قیبلە · Qibla")
    }
}
@available(iOS 18.0, *)
struct TasbihControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "quran.control.tasbih") {
            ControlWidgetButton(action: OpenPart("tasbih")) { Label("تسبيح", systemImage: "circle.dotted") }
        }
        .displayName("تەسبیح · Tasbih")
    }
}

struct DayWidgets: WidgetBundle {
    var body: some Widget {
        LockTimesWidget()
        LockPrayersWidget()
        LockReadingWidget()
        LockZikrWidget()
        LockHijriWidget()
        NameWidget()
        HomePrayersWidget()
        PrayerLive()
        if #available(iOS 18.0, *) {
            ReadControl()
            QiblaControl()
            TasbihControl()
        }
    }
}
