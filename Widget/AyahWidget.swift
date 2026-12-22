import AppIntents
import SwiftUI
import WidgetKit

struct AyahEntry: TimelineEntry {
    let date: Date
    let ayah: Ayah
}

private let skipKey = "skip"

struct NextAyahIntent: AppIntent {
    static let title: LocalizedStringResource = "Another ayah"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        let store = UserDefaults.standard
        store.set(store.integer(forKey: skipKey) + 1, forKey: skipKey)
        return .result()
    }
}

struct AyahProvider: TimelineProvider {
    /// The longest ayah, in letters, that each size can show whole.
    private func limit(for family: WidgetFamily) -> Int {
        switch family {
        case .systemSmall: return 45
        case .systemMedium: return 90
        case .systemLarge: return 220
        default: return 34
        }
    }

    private func entries(for family: WidgetFamily, count: Int) -> [AyahEntry] {
        let list = Quran.shuffled(limit: limit(for: family))
        let skip = UserDefaults.standard.integer(forKey: skipKey)
        let now = Date()
        let first = Quran.slot(at: now)
        return (0..<count).map { step in
            let slot = first + step
            let date = step == 0 ? now : Date(timeIntervalSince1970: Double(slot) * Quran.interval)
            return AyahEntry(date: date, ayah: Quran.ayah(in: list, slot: slot + skip))
        }
    }

    func placeholder(in context: Context) -> AyahEntry { entries(for: context.family, count: 1)[0] }

    func getSnapshot(in context: Context, completion: @escaping (AyahEntry) -> Void) {
        completion(entries(for: context.family, count: 1)[0])
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AyahEntry>) -> Void) {
        completion(Timeline(entries: entries(for: context.family, count: 72), policy: .atEnd))   // 12 hours ahead
    }
}

struct AyahWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AyahEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline: Text(entry.ayah.reference)
            case .accessoryRectangular: lockScreen
            default: homeScreen
            }
        }
        .containerBackground(for: .widget) {
            // iOS swaps this for its own glass when the Home Screen is set to Clear
            LinearGradient(colors: [Color(red: 0.27, green: 0.29, blue: 0.32), Color(red: 0.13, green: 0.14, blue: 0.16)],
                           startPoint: .top, endPoint: .bottom)
        }
    }

    private var lockScreen: some View {
        VStack(spacing: 1) {
            Text(entry.ayah.text)
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .frame(maxHeight: .infinity)
            Text(entry.ayah.reference)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var ayahSize: CGFloat {
        switch family {
        case .systemSmall: return 18
        case .systemMedium: return 22
        default: return 30
        }
    }

    private var homeScreen: some View {
        VStack(spacing: 8) {
            Text(entry.ayah.text)
                .font(.system(size: ayahSize, weight: .semibold))
                .lineSpacing(family == .systemLarge ? 10 : 4)
                .minimumScaleFactor(0.5)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .widgetAccentable()
            HStack(spacing: 6) {
                Text(entry.ayah.reference)
                    .font(.system(size: family == .systemSmall ? 12 : 15, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                Button(intent: NextAyahIntent()) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .background(.white.opacity(0.18), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Another ayah")
            }
        }
        .foregroundStyle(.white)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

@main
struct AyahWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AyahWidget", provider: AyahProvider()) { entry in
            AyahWidgetView(entry: entry)
        }
        .configurationDisplayName("Random Ayah")
        .description("A random ayah every 10 minutes.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall, .systemMedium, .systemLarge])
    }
}
