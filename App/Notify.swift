import AVFoundation
import BackgroundTasks
import UserNotifications
import WidgetKit

/// The small texts that show at the top of the screen for some seconds.
enum ShortZikr {
    static let adhkar = [
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
        "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
        "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
        "سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ",
        "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
        "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
        "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ",
        "يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ",
        "الْحَمْدُ لِلَّهِ"
    ]
    /// Short whole ayat: surah and number.
    static let ayat = [(94, 5), (94, 6), (93, 3), (93, 5), (2, 152), (33, 41), (13, 28), (3, 139), (3, 8), (14, 40)]
}

/// Plans the notifications. iOS keeps 64 at most, so they are planned anew each time the app opens or runs in the background.
final class Notify: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notify()
    static let refill = "com.randomayah.app.refill"
    var onOpen: ((_ ayah: Int?) -> Void)?
    private static var running: Task<Void, Never>?

    enum Kind: Int { case adhan, silent, off }
    static let store = UserDefaults.standard
    static func kind(_ prayer: Prayer) -> Kind { Kind(rawValue: store.integer(forKey: "adhan-\(prayer.key)")) ?? .adhan }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func plan() {
        let before = running
        before?.cancel()
        running = Task.detached(priority: .utility) {
            await before?.value
            if !Task.isCancelled { await planNow() }
        }
    }

    static func planNow() async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("prayer") || $0.hasPrefix("zikr") || $0.hasPrefix("day-") }
        center.removePendingNotificationRequests(withIdentifiers: old)
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        var free = 61
        for request in Reminders.requests() {
            if Task.isCancelled { return }
            try? await center.add(request)
            free -= 1
        }
        if store.bool(forKey: "popupOn") {
            for request in popups() where free > 0 {
                if Task.isCancelled { return }
                try? await center.add(request)
                free -= 1
            }
        }
        if store.bool(forKey: "adhanOn") {
            for request in prayers(free) {
                if Task.isCancelled { return }
                try? await center.add(request)
            }
        }
        let next = BGAppRefreshTaskRequest(identifier: refill)
        next.earliestBeginDate = Date(timeIntervalSinceNow: 12 * 3600)
        try? BGTaskScheduler.shared.submit(next)
    }

    /// At the same minutes each day, with other texts after each planning.
    private static func popups() -> [UNNotificationRequest] {
        let every = [30, 60, 120, 180, 240].contains(store.integer(forKey: "popupEvery")) ? store.integer(forKey: "popupEvery") : 60
        let kind = store.string(forKey: "popupKind") ?? "both"
        var zikr = ShortZikr.adhkar.shuffled(), ayat = ShortZikr.ayat.compactMap { Quran.ayah(surah: $0.0, number: $0.1) }.shuffled()
        return stride(from: 8 * 60, through: 22 * 60, by: every).enumerated().map { index, minute in
            let content = UNMutableNotificationContent()
            if kind == "ayah" || (kind == "both" && index % 2 == 1) {
                let ayah = ayat.removeFirst()
                ayat.append(ayah)
                content.title = ayah.reference
                content.body = ayah.text
                content.userInfo = ["ayah": ayah.id]
            } else {
                let text = zikr.removeFirst()
                zikr.append(text)
                content.title = tr("zikr")
                content.body = text
            }
            content.threadIdentifier = "zikr"
            return UNNotificationRequest(identifier: "zikr\(index)", content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: minute / 60, minute: minute % 60), repeats: true))
        }
    }

    /// One of them after two seconds, to see how it looks.
    static func sample() async {
        guard let content = popups().randomElement()?.content else { return }
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "sample", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
    }

    private static func prayers(_ free: Int) -> [UNNotificationRequest] {
        let settings = AppSettings.load()
        guard let place = settings.place else { return [] }
        let early = store.integer(forKey: "adhanBefore"), now = Date()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone
        var events: [(Date, UNMutableNotificationContent)] = []
        for day in 0..<14 {
            let times = PrayerTimes.times(on: now.addingTimeInterval(Double(day) * 86_400), at: place, offsets: settings.offsets)
            for prayer in Prayer.prayers where kind(prayer) != .off {
                let time = times[prayer.rawValue], name = tr(prayer.key)
                let content = UNMutableNotificationContent()
                content.title = "\(name) · \(clock(time, place.timeZone)) · \(place.name)"
                content.body = say("\(tr("prayerTimeOf")) \(name)")
                content.threadIdentifier = "prayer"
                if kind(prayer) == .adhan {
                    content.sound = UNNotificationSound(named: UNNotificationSoundName("adhan-short.caf"))
                    content.userInfo = ["adhan": prayer.rawValue]
                }
                events.append((time, content))
                if early > 0 {
                    let note = UNMutableNotificationContent()
                    note.title = "\(name) · \(clock(time, place.timeZone))"
                    note.body = say("\(num(early)) \(tr("minute1")) \(tr("toAdhanOf")) \(name)")
                    note.threadIdentifier = "prayer"
                    if kind(prayer) == .adhan { note.sound = .default }
                    events.append((time.addingTimeInterval(Double(-early) * 60), note))
                }
            }
        }
        events = events.filter { $0.0 > now }.sorted { $0.0 < $1.0 }
        guard !events.isEmpty else { return [] }
        let kept = Array(events.prefix(max(free - 1, 0)))
        var list = kept
        if let last = kept.last?.0 {
            let end = UNMutableNotificationContent()
            end.title = tr("adhan")
            end.body = tr("openToGoOn")
            list.append((last.addingTimeInterval(1800), end))
        }
        return list.enumerated().map { index, event in
            var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: event.0)
            parts.timeZone = place.timeZone
            return UNNotificationRequest(identifier: "prayer\(index)", content: event.1, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        }
    }

    // While the app is open
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let recent = Date().timeIntervalSince(response.notification.date) < 900
        await MainActor.run {
            if let prayer = content.userInfo["adhan"] as? Int, recent {
                // The recording has no "prayer is better than sleep", so at Fajr only its beginning is played
                Adhan.shared.play(whole: prayer != Prayer.fajr.rawValue)
            }
            onOpen?(content.userInfo["ayah"] as? Int)
        }
    }
}

final class Adhan: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = Adhan()
    @Published private(set) var playing = false
    private var player: AVAudioPlayer?

    func play(whole: Bool = true) {
        guard let url = Bundle.main.url(forResource: whole ? "adhan" : "adhan-short", withExtension: whole ? "m4a" : "caf") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        playing = player?.play() ?? false
    }
    func stop() {
        player?.stop()
        player = nil
        playing = false
    }
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.stop() }
    }
}
