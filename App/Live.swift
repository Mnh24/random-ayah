import ActivityKit
import SwiftUI

/// Shows the time until the next prayer in the Dynamic Island. iOS lets it start only while the app is open, and ends it after some hours.
enum LiveTimer {
    static var allowed: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }
    @MainActor static func update() {
        let running = Activity<PrayerActivity>.activities
        let settings = AppSettings.load()
        guard UserDefaults.standard.bool(forKey: "liveOn"), allowed, let place = settings.place else {
            for one in running { Task { await one.end(nil, dismissalPolicy: .immediate) } }
            return
        }
        let next = PrayerTimes.next(after: .now, at: place, offsets: settings.offsets)
        let icons = ["fajr": "sun.horizon.fill", "sunrise": "sunrise.fill", "dhuhr": "sun.max.fill", "asr": "sun.min.fill", "maghrib": "sunset.fill", "isha": "moon.stars.fill"]
        let state = PrayerActivity.ContentState(icon: icons[next.prayer.key] ?? "bell.fill", name: tr(next.prayer.key), clock: clock(next.time, place.timeZone), place: place.name, note: tr("timeNow"),
                                                from: min(next.previous, .now), to: next.time, rightToLeft: Language.current.isRTL)
        let content = ActivityContent(state: state, staleDate: next.time)
        if let one = running.first {
            Task { await one.update(content) }
            for old in running.dropFirst() { Task { await old.end(nil, dismissalPolicy: .immediate) } }
        } else {
            _ = try? Activity.request(attributes: PrayerActivity(), content: content)
        }
    }
}

struct LiveCard: View {
    @AppStorage("liveOn") private var on = false
    @State private var refused = false
    var body: some View {
        card {
            Toggle(isOn: $on) { head("timer", 0x5B6FD6, "live") }
            Text(tr(refused ? "liveRefused" : "liveHint")).font(.footnote).foregroundStyle(.white.opacity(0.7))
        }
        .onChange(of: on) { _, new in
            if new && !LiveTimer.allowed { refused = true; on = false; return }
            LiveTimer.update()
        }
    }
}
