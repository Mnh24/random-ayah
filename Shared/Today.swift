import SwiftUI
import WidgetKit

/// The name of a day, the same in all languages.
func dayKey(_ date: Date) -> String {
    let p = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
    func two(_ n: Int?) -> String { (n ?? 0) < 10 ? "0\(n ?? 0)" : "\(n ?? 0)" }
    return "\(p.year ?? 0)-\(two(p.month))-\(two(p.day))"
}

/// What was done today, for the rings of the widgets.
struct Today: Codable, Equatable {
    var day = dayKey(.now)
    var prayers = 0
    var read = 0
    var goal = 5

    static func load() -> Today {
        let kept = SharedStore.defaults.data(forKey: Key.today).flatMap { try? JSONDecoder().decode(Today.self, from: $0) } ?? Today()
        return kept.on(.now)
    }
    /// On a new day all starts at nothing, only the goal stays.
    func on(_ date: Date) -> Today {
        let key = dayKey(date)
        return key == day ? self : Today(day: key, prayers: 0, read: 0, goal: goal)
    }
    static func change(_ edit: (inout Today) -> Void) {
        var next = load()
        let old = next
        edit(&next)
        guard next != old || SharedStore.defaults.data(forKey: Key.today) == nil else { return }
        SharedStore.defaults.set(try? JSONEncoder().encode(next), forKey: Key.today)
        Courier.send()
        for kind in ["quran.lock.prayers", "quran.lock.reading", "quran.home.prayers"] { WidgetCenter.shared.reloadTimelines(ofKind: kind) }
    }
}

/// The 99 names, with their meaning.
struct HolyName: Identifiable {
    let id: Int
    let name: String, ku: String, ar: String, en: String
    var meaning: String { Language.current == .ku ? ku : Language.current == .ar ? ar : en }

    static let all: [HolyName] = {
        guard let url = Bundle.main.url(forResource: "names", withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").enumerated().compactMap { index, line in
            let p = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            return p.count == 4 ? HolyName(id: index + 1, name: p[0], ku: p[1], ar: p[2], en: p[3]) : nil
        }
    }()
    static func of(_ date: Date) -> HolyName? {
        guard !all.isEmpty else { return nil }
        let day = Calendar.current.dateComponents([.day], from: Date(timeIntervalSince1970: 0), to: Calendar.current.startOfDay(for: date).addingTimeInterval(43_200)).day ?? 0
        return all[day % all.count]
    }
}

/// The adhkar that belong to this hour.
struct HourZikr {
    let title: String, icon: String, link: String
    init(_ now: PrayerNow) {
        let t = now.times, d = now.date
        if d >= t[0] && d < t[2] { (title, icon, link) = ("morning", "sun.horizon.fill", "zikrMorning") }
        else if d >= t[2] && d < t[3] { (title, icon, link) = ("afterPrayer", "checkmark.seal.fill", "zikrPrayer") }
        else if d >= t[3] && d < t[5] { (title, icon, link) = ("evening", "sunset.fill", "zikrEvening") }
        else { (title, icon, link) = ("sleepZikr", "moon.zzz.fill", "zikrSleep") }
    }
}

extension Hijri {
    /// Days until the first of Ramadan, or 0 within it.
    static func daysToRamadan(_ date: Date, offset: Int) -> Int {
        let calendar = Calendar(identifier: .islamicUmmAlQura), start = Calendar.current.startOfDay(for: date).addingTimeInterval(43_200 + Double(offset) * 86_400)
        return (0..<390).first { calendar.component(.month, from: start.addingTimeInterval(Double($0) * 86_400)) == 9 } ?? 0
    }
    static func ramadanText(_ date: Date, offset: Int) -> String {
        let days = daysToRamadan(date, offset: offset)
        return days == 0 ? tr("ramadanNow") : say("\(num(days)) \(tr("daysToRamadan"))")
    }
}

// MARK: - Pictures for the Lock Screen, also shown in the app

/// The five prayers side by side.
struct LockTimes: View {
    let now: PrayerNow
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Text(tr(now.next.key)).font(.system(size: 13, weight: .bold))
                Text(timerInterval: now.date...max(now.nextTime, now.date.addingTimeInterval(1)), countsDown: true)
                    .font(.system(size: 13, weight: .semibold)).monospacedDigit().multilineTextAlignment(.leading)
                    .environment(\.locale, Digits.locale)
            }
            HStack(spacing: 2) {
                ForEach(Prayer.prayers) { prayer in
                    VStack(spacing: 1) {
                        Text(tr(prayer.key)).font(.system(size: 9, weight: .medium))
                        Text(now.time(prayer)).font(.system(size: 12, weight: .bold))
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.vertical, 4).padding(.horizontal, 1)
                    .frame(maxWidth: .infinity)
                    .background(.white.opacity(prayer == now.next ? 0.28 : 0), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
        .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
    }
}

struct LockRing: View {
    let icon: String
    let value: Int, total: Int
    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: 5)
            Circle().trim(from: 0, to: min(1, Double(value) / Double(max(total, 1)))).stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
            VStack(spacing: 1) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                Text("\u{2066}\(num(value))/\(num(total))\u{2069}").font(.system(size: 13, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .padding(8)
        }
        .padding(3)
    }
}

struct LockLines: View {
    let icon: String?
    let title: String, detail: String
    var quran = false
    var body: some View {
        HStack(spacing: 10) {
            if let icon { Image(systemName: icon).font(.system(size: 24, weight: .semibold)).frame(width: 34) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(quran ? AyahFont.quran.font(size: 25) : .system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                Text(detail).font(.system(size: 13, weight: .medium)).lineLimit(quran ? 1 : 2).minimumScaleFactor(0.7).opacity(0.85)
            }
            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
    }
}

/// The name of the day, for the Home Screen.
struct NameCard: View {
    let name: HolyName
    var body: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 30)
            Text(name.name).font(AyahFont.quran.font(size: 32)).lineLimit(1).minimumScaleFactor(0.6)
            Text(name.meaning).font(.system(size: 13, weight: .medium)).foregroundStyle(rgb(0xF1CD83)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white).padding(12).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
struct NameBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [rgb(0x0A3F38), rgb(0x0F6A58)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                context.stroke(SkyView.rose(CGPoint(x: size.width / 2, y: 0), size.width * 0.62), with: .color(rgb(0xF1CD83).opacity(0.4)), lineWidth: 1)
            }
            // No lines behind the Name
            .mask { RadialGradient(colors: [.clear, .clear, .white], center: .init(x: 0.5, y: 0.62), startRadius: 0, endRadius: 170) }
        }
    }
}

struct PrayersCard: View {
    let today: Today
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(tr("myPrayers")).font(.system(size: 15, weight: .bold))
            Spacer()
            Text(say("\(num(today.prayers)) \(tr("of")) \(num(5))")).font(.system(size: 34, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            Spacer()
            HStack(spacing: 6) { ForEach(0..<5, id: \.self) { Capsule().fill(.white.opacity($0 < today.prayers ? 1 : 0.2)).frame(height: 11) } }
        }
        .foregroundStyle(.white).padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
    }
}
