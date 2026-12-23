import SwiftUI

/// Which prayers were prayed, and what is still owed. It stays on this iPhone.
final class WorshipStore: ObservableObject {
    /// 0 not marked, 1 prayed, 2 moved to the missed ones, 3 excused.
    @Published private(set) var days: [String: [Int]] { didSet { store.set(days, forKey: "tracker") } }
    /// Fajr, Dhuhr, Asr, Maghrib, Isha and days of fasting.
    @Published private(set) var owed: [Int] { didSet { store.set(owed, forKey: "owed") } }
    @Published private(set) var made: Int { didSet { store.set(made, forKey: "owedMade") } }
    private let store = UserDefaults.standard

    init() {
        days = store.dictionary(forKey: "tracker") as? [String: [Int]] ?? [:]
        let list = store.array(forKey: "owed") as? [Int] ?? []
        owed = list.count == 6 ? list : Array(repeating: 0, count: 6)
        made = store.integer(forKey: "owedMade")
    }
    func reload() {
        let fresh = WorshipStore()
        days = fresh.days
        owed = fresh.owed
        made = fresh.made
    }

    static func key(_ date: Date) -> String {
        let p = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", locale: Locale(identifier: "en_US_POSIX"), p.year ?? 0, p.month ?? 0, p.day ?? 0)
    }
    func marks(_ date: Date) -> [Int] {
        let list = days[Self.key(date)] ?? []
        return list.count == 5 ? list : Array(repeating: 0, count: 5)
    }
    func toggle(_ prayer: Int, on date: Date) {
        var list = marks(date)
        if list[prayer] == 2 { change(prayer, by: -1) }
        list[prayer] = list[prayer] == 1 ? 0 : 1
        days[Self.key(date)] = list
    }
    func excused(_ date: Date) -> Bool { marks(date).contains(3) }
    func setExcused(_ on: Bool, _ date: Date) {
        days[Self.key(date)] = marks(date).map { on ? ($0 == 0 ? 3 : $0) : ($0 == 3 ? 0 : $0) }
    }

    /// Past prayers that were not marked, since the first day of use and for 30 days at most.
    private var open: [(Date, Int)] {
        guard let first = days.keys.min() else { return [] }
        let calendar = Calendar.current, today = calendar.startOfDay(for: .now)
        return (1...30).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }.filter { Self.key($0) >= first }
            .flatMap { day in marks(day).enumerated().filter { $0.element == 0 }.map { (day, $0.offset) } }
    }
    var unmarked: Int { open.count }
    func moveUnmarked() {
        var next = days, counts = owed
        for (day, prayer) in open {
            var list = next[Self.key(day)] ?? []
            if list.count != 5 { list = Array(repeating: 0, count: 5) }
            list[prayer] = 2
            next[Self.key(day)] = list
            counts[prayer] += 1
        }
        days = next
        owed = counts
    }

    func change(_ index: Int, by step: Int) { owed[index] = max(0, owed[index] + step) }
    func set(_ index: Int, _ value: Int) { owed[index] = min(max(0, value), 99_999) }
    /// One of them was made up.
    func makeUp(_ index: Int) {
        guard owed[index] > 0 else { return }
        owed[index] -= 1
        made += 1
    }
}

struct TrackerView: View {
    @EnvironmentObject private var store: WorshipStore
    @State private var day = Calendar.current.startOfDay(for: .now)
    private let calendar = Calendar.current

    /// Saturday to Friday, the week that holds the chosen day.
    private var week: [Date] {
        let shift = calendar.component(.weekday, from: day) % 7
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0 - shift, to: day) }
    }

    var body: some View {
        let marks = store.marks(day), today = calendar.isDateInToday(day)
        ScrollView {
            VStack(spacing: 14) {
                card {
                    HStack {
                        Text(today ? tr("today") : title(day)).font(.headline)
                        Spacer()
                        Text(say("\(num(marks.filter { $0 == 1 }.count)) \(tr("of")) \(num(5))")).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                    }
                    HStack(spacing: 0) {
                        ForEach(Array(Prayer.prayers.enumerated()), id: \.offset) { index, prayer in
                            let state = marks[index]
                            Button { withAnimation(.snappy) { store.toggle(index, on: day) } } label: {
                                VStack(spacing: 8) {
                                    ZStack {
                                        Circle().fill(state == 1 ? Color.mintAccent : .white.opacity(0.08))
                                        if state != 1 { Circle().stroke(.white.opacity(0.35), lineWidth: 2) }
                                        if state == 1 { Image(systemName: "checkmark").font(.title3.bold()).foregroundStyle(Color.deepInk) }
                                        if state == 2 { Image(systemName: "arrow.uturn.forward").foregroundStyle(rgb(0xFFB3B6)) }
                                        if state == 3 { Image(systemName: "minus").foregroundStyle(.white.opacity(0.7)) }
                                    }
                                    .frame(width: 50, height: 50)
                                    Text(tr(prayer.key)).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(tr(prayer.key)).accessibilityAddTraits(state == 1 ? .isSelected : [])
                        }
                    }
                    line
                    Toggle(isOn: Binding(get: { store.excused(day) }, set: { store.setExcused($0, day) })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("excused")).font(.subheadline.weight(.semibold))
                            Text(tr("excusedHint")).font(.caption).foregroundStyle(.white.opacity(0.7))
                        }
                    }
                }
                .sensoryFeedback(.success, trigger: marks) { old, new in new.filter { $0 == 1 }.count > old.filter { $0 == 1 }.count }
                card {
                    HStack {
                        arrow("chevron.backward", -7, true)
                        Spacer()
                        Text(week.contains { calendar.isDateInToday($0) } ? tr("thisWeek") : "\(title(week[0])) – \(title(week[6]))").font(.headline)
                        Spacer()
                        arrow("chevron.forward", 7, !week.contains { calendar.isDateInToday($0) })
                    }
                    HStack(spacing: 7) { ForEach(week, id: \.self) { column($0) } }
                }
                if store.unmarked > 0 {
                    card {
                        HStack(spacing: 12) {
                            Tile(icon: "arrow.uturn.forward", color: 0xDD6F73)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(say("\(num(store.unmarked)) \(tr("unmarked"))")).font(.headline)
                                Text(tr("unmarkedHint")).font(.caption).foregroundStyle(.white.opacity(0.75))
                            }
                            Spacer(minLength: 4)
                            Button(tr("toMissed")) { withAnimation { store.moveUnmarked() } }.font(.subheadline.bold())
                        }
                    }
                }
                Text(tr("staysHere")).font(.footnote).foregroundStyle(.white.opacity(0.7))
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("myPrayers")).navigationBarTitleDisplayMode(.inline)
    }

    private func title(_ date: Date) -> String {
        let p = calendar.dateComponents([.day, .month], from: date)
        return "\u{2066}\(num(p.day ?? 1))/\(num(p.month ?? 1))\u{2069}"
    }
    private func arrow(_ icon: String, _ step: Int, _ on: Bool) -> some View {
        Button {
            let next = calendar.date(byAdding: .day, value: step, to: day) ?? day
            withAnimation { day = min(next, calendar.startOfDay(for: .now)) }
        } label: { Image(systemName: icon).font(.headline).frame(width: 40, height: 34).contentShape(Rectangle()) }
            .buttonStyle(.plain).opacity(on ? 1 : 0.25).disabled(!on)
    }
    private func column(_ date: Date) -> some View {
        let marks = store.marks(date), future = date > .now, chosen = calendar.isDate(date, inSameDayAs: day)
        let letters = Language.current == .ku ? ["ی", "د", "س", "چ", "پ", "ه", "ش"] : Language.current == .ar ? ["ح", "ن", "ث", "ر", "خ", "ج", "س"] : ["S", "M", "T", "W", "T", "F", "S"]
        return Button { withAnimation { day = date } } label: {
            VStack(spacing: 5) {
                ForEach(0..<5, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(marks[i] == 1 ? Color.mintAccent : marks[i] == 2 ? rgb(0xDD6F73).opacity(0.7) : .white.opacity(marks[i] == 3 ? 0.3 : 0.11))
                        .frame(height: 20)
                }
                Text(letters[calendar.component(.weekday, from: date) - 1]).font(.caption.weight(.bold))
                    .foregroundStyle(chosen ? Color.deepInk : .white).frame(width: 26, height: 26)
                    .background(chosen ? Color.mintAccent : .clear, in: Circle())
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(future).opacity(future ? 0.45 : 1)
        .accessibilityLabel(title(date))
    }
}

struct MissedView: View {
    @EnvironmentObject private var store: WorshipStore
    @State private var editing: Int?
    @State private var text = ""
    private let names = ["fajr", "dhuhr", "asr", "maghrib", "isha", "ramadanFast"]

    var body: some View {
        let prayers = store.owed.prefix(5).reduce(0, +), fasts = store.owed[5], left = prayers + fasts
        ScrollView {
            VStack(spacing: 14) {
                card {
                    Text(tr("missedHint")).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                    ForEach(0..<5, id: \.self) { i in
                        line
                        item(i)
                    }
                }
                card { item(5) }
                if left + store.made > 0 {
                    card {
                        HStack {
                            Text(tr("left2")).font(.headline)
                            Spacer()
                            Text(say("\(num(prayers)) \(tr("prayersWord"))\(fasts > 0 ? " · \(num(fasts)) \(tr("fastsWord"))" : "")")).font(.subheadline.bold()).foregroundStyle(Color.mintAccent)
                        }
                        ProgressView(value: Double(store.made), total: Double(left + store.made)).tint(Color.mintAccent)
                        if prayers > 0 {
                            Text(say("\(tr("ifFive")) \(num((prayers + 4) / 5)) \(tr("daysWord"))")).font(.footnote).foregroundStyle(.white.opacity(0.75))
                        }
                    }
                }
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("missed")).navigationBarTitleDisplayMode(.inline)
        .alert(editing.map { tr(names[$0]) } ?? "", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            TextField(num(0), text: $text).keyboardType(.numberPad)
            Button(tr("save")) {
                if let editing { store.set(editing, Int(text.compactMap(\.wholeNumberValue).prefix(5).map(String.init).joined()) ?? 0) }
            }
            Button(tr("close"), role: .cancel) {}
        }
    }

    private func item(_ i: Int) -> some View {
        HStack(spacing: 10) {
            Text(tr(names[i])).font(.headline)
            Spacer(minLength: 4)
            Button {
                text = ""
                editing = i
            } label: {
                Text(num(store.owed[i])).font(.title3.bold().monospacedDigit()).frame(minWidth: 52, minHeight: 38)
                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            }
            .accessibilityHint(tr("edit"))
            Button { withAnimation(.snappy) { store.change(i, by: 1) } } label: { Image(systemName: "plus").font(.subheadline.bold()).frame(width: 38, height: 38).background(.white.opacity(0.12), in: Circle()) }
            Button { withAnimation(.snappy) { store.makeUp(i) } } label: {
                Image(systemName: "checkmark").font(.subheadline.bold()).foregroundStyle(Color.deepInk).frame(width: 48, height: 38).background(Color.mintAccent, in: Capsule())
            }
            .disabled(store.owed[i] == 0).opacity(store.owed[i] == 0 ? 0.5 : 1)
            .accessibilityLabel(tr("madeOne"))
        }
        .buttonStyle(.plain)
    }
}
