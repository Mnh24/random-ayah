import SwiftUI
import UserNotifications
import WidgetKit

@main
struct QuranApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = Notify.shared
        // Version 2.1 brings the Uthmani page as the standard, once also for those who had chosen another
        let key = "uthmaniIsStandard"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        SharedStore.defaults.set(PageStyle.uthmani.rawValue, forKey: Key.pageStyle)
    }

    /// Read once in the background, so that the first tap on a word is quick.
    static let ready: Void = {
        Task.detached(priority: .utility) { _ = (Quran.all.count, Dictionary9.wordRoots.count, Dictionary9.roots.count, Uthmani.lines(of: 1).count) }
    }()
    var body: some Scene {
        WindowGroup { RootView().background { KeyboardCloser() }.scrollDismissesKeyboard(.immediately) }
            .backgroundTask(.appRefresh(Notify.refill)) { await Notify.planNow() }
    }
}

struct Khatm: Codable, Equatable {
    var start: Date
    var days: Int
    /// The last page that was read. 0 at the start.
    var page = 0

    var dayNumber: Int {
        let calendar = Calendar.current
        let passed = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: .now)).day ?? 0
        return min(max(passed + 1, 1), days)
    }
    private func goal(_ day: Int) -> Int { Int((Double(Quran.pageCount * day) / Double(days)).rounded(.up)) }
    var todayFirst: Int { min(goal(dayNumber - 1) + 1, Quran.pageCount) }
    var todayLast: Int { goal(dayNumber) }
    var leftToday: Int { max(0, todayLast - page) }
    var share: Double { Double(page) / Double(Quran.pageCount) }
}

/// What the reader keeps: khatms, saved ayat and the last page.
final class Library: ObservableObject {
    private let store = UserDefaults.standard
    @Published var saved: [Int] { didSet { store.set(saved, forKey: "saved") } }
    @Published var lastPage: Int { didSet { store.set(lastPage, forKey: "lastPage") } }
    /// The page with the ribbon. 0 when there is none.
    @Published var ribbon: Int { didSet { store.set(ribbon, forKey: "ribbon") } }
    @Published var khatm: Khatm? { didSet { store.set(try? JSONEncoder().encode(khatm), forKey: "khatm") } }
    @Published var finished: [Date] { didSet { store.set(finished, forKey: "finished") } }

    func reload() {
        let fresh = Library()
        saved = fresh.saved
        lastPage = fresh.lastPage
        ribbon = fresh.ribbon
        khatm = fresh.khatm
        finished = fresh.finished
    }
    init() {
        saved = store.array(forKey: "saved") as? [Int] ?? []
        lastPage = store.integer(forKey: "lastPage")
        ribbon = store.integer(forKey: "ribbon")
        khatm = store.data(forKey: "khatm").flatMap { try? JSONDecoder().decode(Khatm?.self, from: $0) } ?? nil
        finished = store.array(forKey: "finished") as? [Date] ?? []
    }
    func toggle(_ ayah: Int) {
        if let index = saved.firstIndex(of: ayah) { saved.remove(at: index) } else { saved.insert(ayah, at: 0) }
    }
    func finishKhatm() {
        finished.insert(.now, at: 0)
        khatm = nil
    }
}

/// Light or dark, by the choice in the app or by the iPhone.
final class Theme: ObservableObject {
    @Published private(set) var dark = false
    static func reads(_ look: String) -> Bool {
        look == "dark" || (look != "light" && UIScreen.main.traitCollection.userInterfaceStyle == .dark)
    }
    init() { update() }
    func update() {
        let now = Theme.reads(SharedStore.defaults.string(forKey: Key.look) ?? "auto")
        if now != dark { dark = now }
    }
}

struct ReaderTarget: Identifiable {
    let id = UUID()
    var page: Int
    var ayah: Int?
    var isKhatm = false
}

final class Router: ObservableObject {
    @Published var tab = 0
    @Published var reader: ReaderTarget?
    @Published var root: Int?
    /// The pages that are open in the Daily tab.
    @Published var daily: [DailyPage] = []

    func open(ayah: Int) { reader = ReaderTarget(page: Quran.page(of: ayah), ayah: ayah) }
    static let parts: [String: DailyPage] = ["tracker": .tracker, "qibla": .qibla, "tasbih": .tasbih, "names": .names, "zikrMorning": .zikr(.morning), "zikrEvening": .zikr(.evening),
                                             "zikrPrayer": .zikr(.prayer), "zikrSleep": .zikr(.sleep)]
    /// Opens a part by its name, from a widget or a button.
    func go(_ part: String, page: Int) {
        if part == "read" {
            if reader == nil { reader = ReaderTarget(page: max(page, 1)) }
            return
        }
        reader = nil
        tab = 2
        daily = Self.parts[part].map { [$0] } ?? []
    }
    func open(url: URL, page: Int = 1) {
        if url.host() == "go" { return go(url.lastPathComponent, page: page) }
        guard let value = Int(url.lastPathComponent) else { return }
        if url.host() == "ayah", (1...Quran.all.count).contains(value) {
            open(ayah: value)
        } else if url.host() == "root", Dictionary9.roots.indices.contains(value) {
            reader = nil
            tab = 3
            root = value
        } else if url.host() == "daily" {
            reader = nil
            tab = 2
        }
    }
}

struct RootView: View {
    @StateObject private var library = Library()
    @StateObject private var router = Router()
    @StateObject private var theme = Theme()
    @StateObject private var player = Player()
    @StateObject private var downloads = Downloads()
    @StateObject private var prayer = PrayerStore()
    @StateObject private var zikr = ZikrStore()
    @StateObject private var worship = WorshipStore()
    @StateObject private var notes = NoteStore()
    @StateObject private var memory = MemoryStore()
    @StateObject private var reading = ReadingStore()
    @AppStorage(Key.digits, store: SharedStore.defaults) private var digits = "auto"
    @StateObject private var miras = MirasModel()
    @Environment(\.scenePhase) private var phase
    @AppStorage(Key.look, store: SharedStore.defaults) private var look = "auto"
    @AppStorage(Key.language, store: SharedStore.defaults) private var language = Language.ku
    @AppStorage(Key.welcomed) private var welcomed = false
    /// Only for taking pictures of the app in tests: "tab3", "page293", "welcome1", "root524" or "dailyqibla".
    private let shot = UserDefaults.standard.string(forKey: "shot") ?? ""

    var body: some View {
        Group {
            if (welcomed || !shot.isEmpty) && !shot.hasPrefix("welcome") {
                tabs
            } else {
                WelcomeView(step: Int(shot.dropFirst(7)) ?? 0) { welcomed = true }
            }
        }
        .id(language.rawValue + digits)
        .environmentObject(library)
        .environmentObject(router)
        .environmentObject(theme)
        .environmentObject(player)
        .environmentObject(downloads)
        .environmentObject(prayer)
        .environmentObject(zikr)
        .environmentObject(worship)
        .environmentObject(notes)
        .environmentObject(memory)
        .environmentObject(reading)
        .environmentObject(miras)
        .onChange(of: phase) {
            theme.update()
            if phase == .active {
                Notify.plan()
                LiveTimer.update()
                goOn()
            }
        }
        .onChange(of: language) {
            Courier.send()
            Notify.plan()
        }
        .onChange(of: look) { theme.update() }
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .tint(Color.mintAccent)
        .onOpenURL { router.open(url: $0, page: library.lastPage) }
        .onReceive(NotificationCenter.default.publisher(for: .goTo)) { _ in goOn() }
        .onAppear {
            QuranApp.ready
            Courier.send()
            Notify.shared.onOpen = { ayah in
                if let ayah { router.open(ayah: ayah) } else {
                    router.reader = nil
                    router.tab = 2
                }
            }
            prepareShot()
        }
    }

    /// Does what a button of the Lock Screen asked for.
    private func goOn() {
        guard let part = UserDefaults.standard.string(forKey: "goTo") else { return }
        UserDefaults.standard.removeObject(forKey: "goTo")
        router.go(part, page: library.lastPage)
    }

    private var tabs: some View {
        TabView(selection: $router.tab) {
            IndexView().tabItem { Label(tr("quran"), systemImage: "book") }.tag(0)
            KhatmView().tabItem { Label(tr("khatm"), systemImage: "checkmark.circle") }.tag(1)
            DailyView().tabItem { Label(tr("daily"), systemImage: "moon.stars") }.tag(2)
            DictionaryView().tabItem { Label(tr("dictionary"), systemImage: "text.book.closed") }.tag(3)
            MoreView().tabItem { Label(tr("more"), systemImage: "gearshape") }.tag(4)
        }
        .fullScreenCover(item: $router.reader) { target in
            ReaderView(target: target)
                .environmentObject(library)
                .environmentObject(router)
                .environmentObject(theme)
                .environmentObject(player)
                .environmentObject(downloads)
                .environmentObject(notes)
                .environmentObject(memory)
                .environmentObject(reading)
                .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        }
    }

    private func prepareShot() {
        let number = Int(shot.filter(\.isNumber)) ?? 0
        if !shot.isEmpty && !shot.hasSuffix("new") && prayer.place == nil { prayer.place = .erbil }
        if shot.hasSuffix("minute") {
            SharedStore.defaults.set(1, forKey: Key.minutes)
            WidgetCenter.shared.reloadAllTimelines()
        }
        if shot.hasPrefix("tab") {
            router.tab = number
            if number == 1 {
                library.khatm = Khatm(start: Calendar.current.date(byAdding: .day, value: -10, to: .now) ?? .now, days: 30, page: 212)
            }
        } else if shot.hasPrefix("page") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                router.reader = ReaderTarget(page: number, ayah: shot.hasSuffix("play") ? Quran.pageStarts[number - 1] + 2 : nil)
                if shot.hasSuffix("play") { player.play(from: Quran.pageStarts[number - 1] + 2) }
            }
        } else if shot.hasPrefix("root") {
            router.tab = 3
            router.root = number
        } else if shot.hasPrefix("daily") {
            router.tab = 2
            let pages: [String: DailyPage] = ["names": .names, "night": .night, "hijri": .hijri, "fasting": .fasting, "duas": .duas, "hadith": .hadith, "zakat": .zakat, "learn": .learn, "pilgrim": .pilgrim, "janazah": .janazah, "mosques": .mosques, "kids": .kids, "zikr": .zikr(.morning), "sleep": .zikr(.sleep), "qibla": .qibla, "tasbih": .tasbih, "reminders": .reminders, "cities": .cities, "minutes": .minutes, "tracker": .tracker, "missed": .missed, "miras": .miras, "heirs": .heirs, "shares": .shares]
            if shot.hasPrefix("dailymiras") || shot.hasPrefix("dailyheirs") || shot.hasPrefix("dailyshares") {
                miras.estate = 60_000_000
                miras.funeral = 1_000_000
                miras.debts = 3_000_000
                miras.people = [.wife: 1, .son: 2, .daughter: 1, .fullBrother: 1]
            }
            if let page = pages[String(shot.dropFirst(5))] { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { router.daily = [page] } }
        }
    }
}

// MARK: - Parts that all screens use

extension Color {
    static let mintAccent = Color(red: 0.49, green: 0.94, blue: 0.78)
    static let deepInk = Color(red: 0.02, green: 0.22, blue: 0.17)
}

/// Liquid Glass on iOS 26 and later, a frosted plate before that.
struct Glass<S: Shape>: ViewModifier {
    let shape: S
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.25), lineWidth: 1))
        }
    }
}

extension View {
    func plate(_ radius: CGFloat = 22) -> some View {
        modifier(Glass(shape: RoundedRectangle(cornerRadius: radius, style: .continuous)))
    }
}

struct Backdrop: View {
    @EnvironmentObject private var theme: Theme
    var body: some View {
        let dark = theme.dark
        ZStack {
            dark ? Color(red: 0.01, green: 0.02, blue: 0.02) : Color(red: 0.03, green: 0.12, blue: 0.13)
            Circle().fill(dark ? Color(red: 0.04, green: 0.20, blue: 0.16) : Color(red: 0.05, green: 0.50, blue: 0.42))
                .frame(width: 360).blur(radius: 90).offset(x: -120, y: -240)
            Circle().fill(dark ? Color(red: 0.02, green: 0.05, blue: 0.09) : Color(red: 0.10, green: 0.32, blue: 0.58))
                .frame(width: 380).blur(radius: 100).offset(x: 140, y: 260)
        }
        .ignoresSafeArea()
    }
}

struct MainButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.mintAccent, in: Capsule())
                .foregroundStyle(Color.deepInk)
        }
        .buttonStyle(.plain)
    }
}

/// An ayah in the Quran font, always from right to left.
struct AyahText: View {
    let text: String
    /// The same text with some words in green.
    var marked: AttributedString?
    var size: CGFloat = 23
    var center = false
    var body: some View {
        Text(marked ?? AttributedString(text))
            .font(AyahFont.quran.font(size: size))
            .multilineTextAlignment(center ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: center ? .center : .leading)
            .environment(\.layoutDirection, .rightToLeft)
    }
}
