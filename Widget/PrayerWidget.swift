import SwiftUI
import WidgetKit

struct PrayerEntry: TimelineEntry {
    let date: Date
    let now: PrayerNow
}

struct PrayerProvider: TimelineProvider {
    private func entry(_ date: Date, _ s: AppSettings) -> PrayerEntry {
        PrayerEntry(date: date, now: PrayerNow(date: date, place: s.place ?? .erbil, offsets: s.offsets, hijriOffset: s.hijriOffset))
    }
    func placeholder(in context: Context) -> PrayerEntry { entry(.now, Courier.settings()) }
    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) { completion(entry(.now, Courier.settings())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let s = Courier.settings(), now = Date(), place = s.place ?? .erbil
        // A new picture at each time of today and tomorrow
        let times = [0, 86_400].flatMap { PrayerTimes.times(on: now.addingTimeInterval($0), at: place, offsets: s.offsets) }
        let dates = [now] + times.filter { $0 > now }.sorted().prefix(9)
        completion(Timeline(entries: dates.map { entry($0, s) }, policy: .atEnd))
    }
}

struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry
    var body: some View {
        let now = entry.now, name = tr(now.next.key)
        Group {
            switch family {
            case .accessoryInline:
                Text("\(name) \(now.nextClock) · \(now.place.name)")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(name).font(.system(size: 11, weight: .medium))
                        Text(now.nextClock).font(.system(size: 18, weight: .bold))
                    }
                    .lineLimit(1).minimumScaleFactor(0.5).padding(5)
                }
            case .accessoryRectangular:
                LockPrayer(now: now)
            default:
                PrayerCard(now: now, wide: family == .systemMedium)
            }
        }
        .containerBackground(for: .widget) {
            if family == .systemSmall || family == .systemMedium { SkyView(now: now, showsArc: false) } else { Color.clear }
        }
        .widgetURL(URL(string: "quranapp://daily/0"))
    }
}

struct PrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "quran.prayer", provider: PrayerProvider()) { PrayerWidgetView(entry: $0) }
            .configurationDisplayName("کاتی بانگ · Prayer times")
            .description("بانگی داهاتوو و کاتی ماوە · The next prayer and the time left")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
            .contentMarginsDisabled()
    }
}
