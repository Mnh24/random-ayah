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
                HStack(spacing: 10) {
                    Image("lock-dome").resizable().renderingMode(.template).scaledToFit().frame(width: 36)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(name) \(now.nextClock)").font(.system(size: 19, weight: .bold))
                        countdown(now)
                        Text(now.place.name).font(.system(size: 11, weight: .medium)).opacity(0.8)
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                }
                .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
            default:
                PrayerCard(now: now, wide: family == .systemMedium)
            }
        }
        .containerBackground(for: .widget) {
            if family == .systemSmall || family == .systemMedium { SkyView(now: now, showsArc: false) } else { Color.clear }
        }
        .widgetURL(URL(string: "quranapp://daily/0"))
    }
    private func countdown(_ now: PrayerNow) -> some View {
        Text(timerInterval: now.date...max(now.nextTime, now.date.addingTimeInterval(1)), countsDown: true)
            .font(.system(size: 14, weight: .semibold)).monospacedDigit().multilineTextAlignment(.leading)
            .environment(\.locale, Locale(identifier: Language.current == .en ? "en_US" : "ar_IQ@numbers=arab"))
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
