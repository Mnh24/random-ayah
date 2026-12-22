import SwiftUI

@main
struct QuranApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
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
    @Published var khatm: Khatm? { didSet { store.set(try? JSONEncoder().encode(khatm), forKey: "khatm") } }
    @Published var finished: [Date] { didSet { store.set(finished, forKey: "finished") } }

    init() {
        saved = store.array(forKey: "saved") as? [Int] ?? []
        lastPage = store.integer(forKey: "lastPage")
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

    func open(ayah: Int) { reader = ReaderTarget(page: Quran.page(of: ayah), ayah: ayah) }
    func open(url: URL) {
        guard let value = Int(url.lastPathComponent) else { return }
        if url.host() == "ayah", (1...Quran.all.count).contains(value) {
            open(ayah: value)
        } else if url.host() == "root", Dictionary9.roots.indices.contains(value) {
            reader = nil
            tab = 2
            root = value
        }
    }
}

struct RootView: View {
    @StateObject private var library = Library()
    @StateObject private var router = Router()
    @AppStorage(Key.language, store: SharedStore.defaults) private var language = Language.ku
    @AppStorage(Key.welcomed) private var welcomed = false
    /// Only for taking pictures of the app in tests: "tab2", "page293", "welcome1" or "root524".
    private let shot = UserDefaults.standard.string(forKey: "shot") ?? ""

    var body: some View {
        Group {
            if (welcomed || !shot.isEmpty) && !shot.hasPrefix("welcome") {
                tabs
            } else {
                WelcomeView(step: Int(shot.dropFirst(7)) ?? 0) { welcomed = true }
            }
        }
        .id(language)
        .environmentObject(library)
        .environmentObject(router)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .tint(Color.mintAccent)
        .onOpenURL { router.open(url: $0) }
        .onAppear(perform: prepareShot)
    }

    private var tabs: some View {
        TabView(selection: $router.tab) {
            IndexView().tabItem { Label(tr("quran"), systemImage: "book") }.tag(0)
            KhatmView().tabItem { Label(tr("khatm"), systemImage: "checkmark.circle") }.tag(1)
            DictionaryView().tabItem { Label(tr("dictionary"), systemImage: "character.book.closed") }.tag(2)
            AyahView().tabItem { Label(tr("ayah"), systemImage: "sparkle") }.tag(3)
            MoreView().tabItem { Label(tr("more"), systemImage: "gearshape") }.tag(4)
        }
        .fullScreenCover(item: $router.reader) { target in
            ReaderView(target: target)
                .environmentObject(library)
                .environmentObject(router)
                .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        }
    }

    private func prepareShot() {
        let number = Int(shot.filter(\.isNumber)) ?? 0
        if shot.hasPrefix("tab") {
            router.tab = number
            if number == 1 {
                library.khatm = Khatm(start: Calendar.current.date(byAdding: .day, value: -10, to: .now) ?? .now, days: 30, page: 212)
            }
        } else if shot.hasPrefix("page") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { router.reader = ReaderTarget(page: number) }
        } else if shot.hasPrefix("root") {
            router.tab = 2
            router.root = number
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
    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.12, blue: 0.13)
            Circle().fill(Color(red: 0.05, green: 0.50, blue: 0.42))
                .frame(width: 360).blur(radius: 90).offset(x: -120, y: -240)
            Circle().fill(Color(red: 0.10, green: 0.32, blue: 0.58))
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
    var size: CGFloat = 23
    var center = false
    var body: some View {
        Text(text)
            .font(AyahFont.quran.font(size: size))
            .multilineTextAlignment(center ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: center ? .center : .leading)
            .environment(\.layoutDirection, .rightToLeft)
    }
}
