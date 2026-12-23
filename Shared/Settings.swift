import Security
import SwiftUI

/// Settings that the app writes and the widgets read, through an App Group.
/// Signing tools can rename the group, so its real name is read from the installed profile.
enum SharedStore {
    static let groupID: String? = {
        let declared = "group.com.randomayah.app"
        let candidates = [declared] + groupsInProfile().sorted()
            + (Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? [])
        return candidates.first {
            $0.contains("randomayah")
                && FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        }
    }()

    static let defaults: UserDefaults = groupID.flatMap { UserDefaults(suiteName: $0) } ?? .standard

    /// False when the app was signed without the group and the widgets never answered through the keychain.
    static var reachesWidgets: Bool { groupID != nil || Courier.read("answer") != nil }

    private static func groupsInProfile() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(
                from: Data(data[start.lowerBound..<end.upperBound]), format: nil) as? [String: Any],
              let rights = plist["Entitlements"] as? [String: Any]
        else { return [] }
        return rights["com.apple.security.application-groups"] as? [String] ?? []
    }
}

/// Carries the settings to the widgets when there is no App Group. Many signing tools give the app and its widgets
/// the same keychain group; where they don't, reading finds nothing and the widgets use their own standard.
enum Courier {
    private static func query(_ name: String) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.randomayah.courier", kSecAttrAccount: name]
    }
    static func write(_ name: String, _ data: Data) {
        let status = SecItemUpdate(query(name) as CFDictionary, [kSecValueData: data] as CFDictionary)
        guard status == errSecItemNotFound else { return }
        var item = query(name)
        item[kSecValueData] = data
        // The Lock Screen needs it while the iPhone is locked
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }
    static func read(_ name: String) -> Data? {
        var search = query(name), result: CFTypeRef?
        search[kSecReturnData] = true
        return SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess ? result as? Data : nil
    }

    private struct Parcel: Codable {
        var minutes: Int, textSize: Double, showHijri: Bool, hijriOffset: Int
        var language: String?, place: Place?, offsets: [Int]?, digits: String?, today: Today?
    }

    /// In the app, after each change.
    static func send() {
        guard SharedStore.groupID == nil else { return }
        let s = AppSettings.load()
        if let data = try? JSONEncoder().encode(Parcel(minutes: s.minutes, textSize: s.textSize, showHijri: s.showHijri, hijriOffset: s.hijriOffset,
                                                         language: Language.current.rawValue, place: s.place, offsets: s.offsets,
                                                         digits: SharedStore.defaults.string(forKey: Key.digits), today: s.today)) {
            write("settings", data)
        }
    }
    /// In the widgets.
    static func settings() -> AppSettings {
        var s = AppSettings.load()
        guard SharedStore.groupID == nil else { return s }
        guard let data = read("settings"), let parcel = try? JSONDecoder().decode(Parcel.self, from: data) else {
            s.minutes = Interval.alone
            return s
        }
        if read("answer") == nil { write("answer", Data([1])) }
        if Interval.choices.contains(parcel.minutes) { s.minutes = parcel.minutes }
        s.textSize = parcel.textSize
        s.showHijri = parcel.showHijri
        s.hijriOffset = parcel.hijriOffset
        s.place = parcel.place
        s.offsets = parcel.offsets ?? []
        s.today = parcel.today
        if let digits = parcel.digits { SharedStore.defaults.set(digits, forKey: Key.digits) }
        // The words of the widgets follow the language of the app
        if let language = parcel.language, language != Language.current.rawValue { SharedStore.defaults.set(language, forKey: Key.language) }
        return s
    }
}

enum Key {
    static let tajweed = "tajweed"
    static let minutes = "minutes", homeStyle = "homeStyle", lockStyle = "lockStyle", font = "font"
    static let language = "language", pageStyle = "pageStyle", hiddenBooks = "hiddenBooks", welcomed = "welcomed"
    static let textSize = "textSize", showHijri = "showHijri", hijriOffset = "hijriOffset", skip = "skip"
    static let look = "look", turning = "turning", readerScale = "readerScale"
    static let place = "place", offsets = "prayerOffsets", digits = "digits", today = "today"
}

enum Interval {
    /// For widgets that the app can't reach.
    static let alone = 1
    static let choices = [1, 2, 5, 10, 15, 30, 60, 180, 360, 720, 1440]
    static func title(_ minutes: Int) -> String {
        if minutes < 60 { return "\(num(minutes)) \(tr("minutes"))" }
        return minutes == 1440 ? tr("everyDay") : "\(num(minutes / 60)) \(tr("hours"))"
    }
}

enum AyahFont: String, CaseIterable, Identifiable {
    case system, quran
    var id: String { rawValue }
    var title: String { tr(self == .system ? "fontSimple" : "fontQuran") }

    /// The Quran font has tall lines, so it starts a little smaller.
    func font(size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        self == .system ? .system(size: size, weight: weight) : .custom("AmiriQuran-Regular", fixedSize: size * 0.95)
    }
    func lineSpacing(_ value: CGFloat) -> CGFloat { self == .system ? value : 0 }
}

struct AppSettings {
    var minutes = 10
    var homeStyle = HomeStyle.noor
    var lockStyle = LockStyle.classic
    var font = AyahFont.quran
    var textSize = 1.0
    var showHijri = false
    var hijriOffset = 0
    var skip = 0
    /// The city of the prayer times. Nil until one is chosen.
    var place: Place?
    var offsets: [Int] = []
    var today: Today?

    static func load(from store: UserDefaults = SharedStore.defaults) -> AppSettings {
        var settings = AppSettings()
        let minutes = store.integer(forKey: Key.minutes)
        if Interval.choices.contains(minutes) { settings.minutes = minutes }
        settings.font = store.string(forKey: Key.font).flatMap(AyahFont.init) ?? .quran
        let size = store.double(forKey: Key.textSize)
        if size > 0 { settings.textSize = size }
        settings.showHijri = store.bool(forKey: Key.showHijri)
        settings.hijriOffset = store.integer(forKey: Key.hijriOffset)
        settings.skip = store.integer(forKey: Key.skip)
        settings.place = store.data(forKey: Key.place).flatMap { try? JSONDecoder().decode(Place.self, from: $0) }
        settings.offsets = store.array(forKey: Key.offsets) as? [Int] ?? []
        settings.today = store.data(forKey: Key.today).flatMap { try? JSONDecoder().decode(Today.self, from: $0) }
        return settings
    }
}

enum Hijri {
    static func text(for date: Date, offset: Int, format: String = "d MMMM y") -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.timeZone = .current
        formatter.dateFormat = format
        return Digits.fit(formatter.string(from: date.addingTimeInterval(Double(offset) * 86_400)))
    }
}
