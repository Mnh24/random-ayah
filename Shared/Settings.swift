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

    /// False when the app was signed without the group: then each widget is set by itself.
    static var reachesWidgets: Bool { groupID != nil }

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

enum Key {
    static let minutes = "minutes", homeStyle = "homeStyle", lockStyle = "lockStyle", font = "font"
    static let language = "language", pageStyle = "pageStyle", hiddenBooks = "hiddenBooks", welcomed = "welcomed"
    static let textSize = "textSize", showHijri = "showHijri", hijriOffset = "hijriOffset", skip = "skip"
    static let look = "look", turning = "turning", readerScale = "readerScale"
}

enum Interval {
    static let choices = [5, 10, 15, 30, 60, 180, 360, 720, 1440]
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
    var homeStyle = HomeStyle.moon
    var lockStyle = LockStyle.classic
    var font = AyahFont.quran
    var textSize = 1.0
    var showHijri = false
    var hijriOffset = 0
    var skip = 0

    static func load(from store: UserDefaults = SharedStore.defaults) -> AppSettings {
        var settings = AppSettings()
        let minutes = store.integer(forKey: Key.minutes)
        if Interval.choices.contains(minutes) { settings.minutes = minutes }
        settings.homeStyle = store.string(forKey: Key.homeStyle).flatMap(HomeStyle.init) ?? .moon
        settings.lockStyle = store.string(forKey: Key.lockStyle).flatMap(LockStyle.init) ?? .classic
        settings.font = store.string(forKey: Key.font).flatMap(AyahFont.init) ?? .quran
        let size = store.double(forKey: Key.textSize)
        if size > 0 { settings.textSize = size }
        settings.showHijri = store.bool(forKey: Key.showHijri)
        settings.hijriOffset = store.integer(forKey: Key.hijriOffset)
        settings.skip = store.integer(forKey: Key.skip)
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
        return formatter.string(from: date.addingTimeInterval(Double(offset) * 86_400))
    }
}
