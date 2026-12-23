import SwiftUI

// MARK: - Notes and colors

struct AyahNote: Codable, Equatable { var color: Int?; var text: String }

final class NoteStore: ObservableObject {
    static let colors: [UInt32] = [0xFFD98A, 0x9FE3C7, 0xA9CDF5, 0xF3B3BD]
    @Published private(set) var notes: [Int: AyahNote] { didSet { UserDefaults.standard.set(try? JSONEncoder().encode(notes), forKey: "notes") } }
    init() { notes = Self.read() }
    private static func read() -> [Int: AyahNote] { UserDefaults.standard.data(forKey: "notes").flatMap { try? JSONDecoder().decode([Int: AyahNote].self, from: $0) } ?? [:] }
    func reload() { notes = Self.read() }
    func set(_ ayah: Int, _ note: AyahNote) {
        let empty = note.color == nil && note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        notes[ayah] = empty ? nil : note
    }
    /// The colors of the ayat, for the pages.
    var marks: [Int: Int] { notes.compactMapValues(\.color) }
}

struct NoteSheet: View {
    let ayah: Int
    @EnvironmentObject private var store: NoteStore
    @Environment(\.dismiss) private var dismiss
    @State private var color: Int?
    @State private var text = ""
    @FocusState private var writing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(tr("noteAndColor")).font(.title3.bold())
                Spacer()
                Text(Quran.all[ayah - 1].reference).font(.footnote).foregroundStyle(.white.opacity(0.75))
            }
            HStack(spacing: 14) {
                ForEach(NoteStore.colors.indices, id: \.self) { i in
                    Button { color = i } label: { dot(rgb(NoteStore.colors[i]), on: color == i) }.accessibilityLabel("\(tr("noteColor")) \(num(i + 1))")
                }
                Button { color = nil } label: { dot(.white.opacity(0.18), on: color == nil, icon: "xmark") }.accessibilityLabel(tr("none"))
            }
            .buttonStyle(.plain)
            TextField(tr("writeNote"), text: $text, axis: .vertical)
                .lineLimit(4...10).focused($writing).padding(14)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(alignment: .bottomTrailing) { if !text.isEmpty { CopyButton("\(Quran.all[ayah - 1].shareText)\n\n\(text)").padding(8) } }
            MainButton(title: tr("save")) {
                store.set(ayah, AyahNote(color: color, text: text))
                dismiss()
            }
            Spacer(minLength: 0)
        }
        .padding(20).padding(.top, 6)
        .foregroundStyle(.white)
        .onAppear {
            color = store.notes[ayah]?.color
            text = store.notes[ayah]?.text ?? ""
        }
    }
    private func dot(_ fill: Color, on: Bool, icon: String? = nil) -> some View {
        ZStack {
            Circle().fill(fill)
            if let icon { Image(systemName: icon).font(.footnote.bold()) }
        }
        .frame(width: 42, height: 42)
        .overlay(Circle().stroke(.white, lineWidth: on ? 3 : 0))
        .contentShape(Circle())
    }
}

// MARK: - Reading goal

final class ReadingStore: ObservableObject {
    /// The pages that were read on each day.
    @Published private(set) var days: [String: [Int]] { didSet { UserDefaults.standard.set(days, forKey: "readDays") } }
    @Published var goal: Int { didSet { UserDefaults.standard.set(goal, forKey: "readGoal"); send() } }
    init() {
        days = UserDefaults.standard.dictionary(forKey: "readDays") as? [String: [Int]] ?? [:]
        goal = max(1, UserDefaults.standard.object(forKey: "readGoal") as? Int ?? 5)
    }
    func reload() {
        let fresh = ReadingStore()
        days = fresh.days
        goal = fresh.goal
    }
    func read(_ page: Int) {
        var pages = days[dayKey(.now)] ?? []
        guard !pages.contains(page) else { return }
        pages.append(page)
        days[dayKey(.now)] = pages
        send()
    }
    func count(_ date: Date) -> Int { days[dayKey(date)]?.count ?? 0 }
    var today: Int { count(.now) }
    private func send() { Today.change { $0.read = today; $0.goal = goal } }

    private func before(_ date: Date) -> Date { Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date }
    /// Days in a row on which something was read. Today does not break it yet.
    var streak: Int {
        var day = Date(), n = 0
        if count(day) == 0 { day = before(day) }
        while count(day) > 0 { n += 1; day = before(day) }
        return n
    }
    var best: Int {
        var best = 0, run = 0, last: Date?
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        for day in days.filter({ !$0.value.isEmpty }).keys.sorted().compactMap(format.date) {
            run = last.map { Calendar.current.dateComponents([.day], from: $0, to: day).day == 1 } == true ? run + 1 : 1
            best = max(best, run)
            last = day
        }
        return best
    }
}

struct GoalCard: View {
    @EnvironmentObject private var store: ReadingStore
    var body: some View {
        let today = store.today, calendar = Calendar.current
        let shift = calendar.component(.weekday, from: .now) % 7
        let week = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0 - shift, to: .now) }
        let letters = Language.current == .ku ? ["ی", "د", "س", "چ", "پ", "ه", "ش"] : Language.current == .ar ? ["ح", "ن", "ث", "ر", "خ", "ج", "س"] : ["S", "M", "T", "W", "T", "F", "S"]
        card {
            HStack(spacing: 18) {
                ZStack {
                    Circle().stroke(.white.opacity(0.16), lineWidth: 10)
                    Circle().trim(from: 0, to: min(1, Double(today) / Double(store.goal))).stroke(Color.mintAccent, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text(say("\(num(today)) \(tr("of")) \(num(store.goal))")).font(.headline).lineLimit(1).minimumScaleFactor(0.6)
                        Text(tr("pages")).font(.caption2).foregroundStyle(.white.opacity(0.75))
                    }
                    .padding(12)
                }
                .frame(width: 92, height: 92)
                VStack(alignment: .leading, spacing: 6) {
                    Text(tr("todayPages")).font(.headline)
                    Text(say("\(num(store.streak)) \(tr("daysInRow"))")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                    Text(say("\(tr("bestRow")): \(num(max(store.best, store.streak)))")).font(.caption).foregroundStyle(.white.opacity(0.75))
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                ForEach(week, id: \.self) { day in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(store.count(day) >= store.goal ? Color.mintAccent : store.count(day) > 0 ? Color.mintAccent.opacity(0.4) : .white.opacity(0.11)).frame(height: 32)
                        Text(letters[calendar.component(.weekday, from: day) - 1]).font(.caption.weight(.semibold)).foregroundStyle(calendar.isDateInToday(day) ? Color.mintAccent : .white.opacity(0.75))
                    }
                }
            }
            line
            HStack {
                Text(tr("dailyGoal")).font(.headline)
                Spacer()
                Counter(value: $store.goal, range: 1...60, label: tr("dailyGoal"))
            }
        }
        .foregroundStyle(.white)
    }
}

// MARK: - Memorizing

/// What is known by heart, and when to repeat it: after 1, 3, 7, 16, 35 and 90 days.
final class MemoryStore: ObservableObject {
    struct Item: Codable, Equatable { var level: Int; var due: String }
    private static let steps = [1, 3, 7, 16, 35, 90]
    @Published private(set) var items: [Int: Item] { didSet { UserDefaults.standard.set(try? JSONEncoder().encode(items), forKey: "memory") } }
    init() { items = Self.read() }
    private static func read() -> [Int: Item] { UserDefaults.standard.data(forKey: "memory").flatMap { try? JSONDecoder().decode([Int: Item].self, from: $0) } ?? [:] }
    func reload() { items = Self.read() }

    private func date(_ days: Int) -> String { dayKey(Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now) }
    func learned(_ ayat: ClosedRange<Int>) {
        var next = items
        for id in ayat {
            let level = min((next[id]?.level ?? -1) + 1, Self.steps.count - 1)
            next[id] = Item(level: level, due: date(Self.steps[level]))
        }
        items = next
    }
    func again(_ ayat: ClosedRange<Int>) {
        var next = items
        for id in ayat { next[id] = Item(level: 0, due: date(1)) }
        items = next
    }
    func forget(_ ayat: ClosedRange<Int>) { items = items.filter { !ayat.contains($0.key) } }
    /// Passages to repeat today, joined when they follow each other in a surah.
    var due: [ClosedRange<Int>] {
        let today = dayKey(.now)
        var out: [ClosedRange<Int>] = []
        for id in items.filter({ $0.value.due <= today }).keys.sorted() {
            if let last = out.last, last.upperBound == id - 1, Quran.all[last.upperBound - 1].surah == Quran.all[id - 1].surah, last.count < 10 {
                out[out.count - 1] = last.lowerBound...id
            } else { out.append(id...id) }
        }
        return out
    }
}

func passageTitle(_ ayat: ClosedRange<Int>) -> String {
    let a = Quran.all[ayat.lowerBound - 1], b = Quran.all[ayat.upperBound - 1]
    return ayat.count == 1 ? a.reference : "\(a.reference) – \(num(b.number))"
}

struct MemorizeView: View {
    var start: Int?
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var memory: MemoryStore
    @EnvironmentObject private var library: Library
    @State private var surah = 1
    @State private var from = 1
    @State private var to = 5
    @State private var hides = "none"
    @State private var seen: Set<String> = []
    @AppStorage("memTimes") private var times = 5
    @AppStorage("memRest") private var rest = 3
    @State private var ready = false

    private var info: SurahInfo { Quran.surahs[surah - 1] }
    /// Within the surah, also in the moment when another one was chosen.
    private var first: Int { min(max(from, 1), info.count) }
    private var last: Int { min(max(first, to), info.count) }
    private var ayat: ClosedRange<Int> { (info.firstAyah + first - 1)...(info.firstAyah + last - 1) }
    private var running: Bool { player.passage == ayat && player.isPlaying }

    var body: some View {
        let due = memory.due
        ScrollView {
            VStack(spacing: 14) {
                if !due.isEmpty {
                    card {
                        Text(say("\(tr("repeatToday")) (\(num(due.count)))")).font(.headline)
                        ForEach(due, id: \.lowerBound) { part in
                            line
                            Button { choose(part) } label: {
                                HStack {
                                    Text(passageTitle(part)).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Image(systemName: "chevron.forward").font(.footnote.bold()).opacity(0.5)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                VStack(spacing: 6) {
                    ForEach(Array(ayat), id: \.self) { id in words(id) }
                    if hides != "none" { Text(tr("tapHidden")).font(.footnote).foregroundStyle(.white.opacity(0.7)).padding(.top, 6) }
                }
                .padding(16).frame(maxWidth: .infinity).plate(28)
                Segments(items: [("none", tr("showAll")), ("some", tr("hideSome")), ("all", tr("hideAll"))], chosen: $hides)
                Button { running ? player.pause() : player.playPassage(ayat, times: times, rest: Double(rest)) } label: {
                    Label(tr(running ? "stop" : "listenRepeat"), systemImage: running ? "pause.fill" : "play.fill").font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52).background(Color.mintAccent, in: Capsule()).foregroundStyle(Color.deepInk)
                }
                .buttonStyle(.plain)
                card {
                    HStack {
                        Text(tr("surah")).font(.headline)
                        Spacer()
                        Picker("", selection: $surah) { ForEach(1...114, id: \.self) { Text(say("\(num($0)). \(Language.current == .en ? Quran.surahs[$0 - 1].latin : Quran.surahNames[$0 - 1])")).tag($0) } }.labelsHidden()
                    }
                    line
                    HStack {
                        Text(tr("fromAyah")).font(.headline)
                        Spacer()
                        Counter(value: $from, range: 1...info.count, label: tr("fromAyah"))
                    }
                    HStack {
                        Text(tr("toAyah")).font(.headline)
                        Spacer()
                        Counter(value: $to, range: first...min(info.count, first + 19), label: tr("toAyah"))
                    }
                    line
                    HStack {
                        Text(tr("eachAyah")).font(.headline)
                        Spacer()
                        Counter(value: $times, range: 1...30, label: tr("eachAyah"))
                    }
                    HStack {
                        Text(tr("restBetween")).font(.headline)
                        Spacer()
                        Picker("", selection: $rest) { ForEach([0, 3, 5, 10, 20], id: \.self) { Text(say("\(num($0)) \(tr("seconds"))")).tag($0) } }.labelsHidden()
                    }
                }
                card {
                    let known = ayat.allSatisfy { memory.items[$0] != nil }
                    HStack(spacing: 10) {
                        big(known ? "repeatedWell" : "knowIt", "checkmark", true) { memory.learned(ayat) }
                        if known { big("repeatAgain", "arrow.counterclockwise", false) { memory.again(ayat) } }
                    }
                    Text(say("\(tr("memorized")): \(num(memory.items.count)) \(tr("ayat"))")).font(.footnote).foregroundStyle(.white.opacity(0.75))
                    if known { Button(tr("removeFromList"), role: .destructive) { memory.forget(ayat) }.font(.footnote) }
                }
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("memorize")).navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !ready else { return }
            ready = true
            let first = start ?? Quran.pageStarts[max(library.lastPage, 1) - 1]
            let ofSurah = Quran.surahs[Quran.all[first - 1].surah - 1]
            choose(first...(start == nil ? min(first + 2, ofSurah.firstAyah + ofSurah.count - 1) : first))
        }
        .onChange(of: surah) { _, _ in
            if from > info.count { from = 1 }
            to = min(max(to, from), info.count)
        }
        .onChange(of: from) { to = min(max(to, from), from + 19, info.count) }
        .onChange(of: hides) { seen = [] }
        .onChange(of: ayat) {
            seen = []
            if player.passage != nil && player.passage != ayat { player.close() }
        }
        .onDisappear { if player.passage != nil { player.close() } }
    }

    private func choose(_ part: ClosedRange<Int>) {
        let first = Quran.all[part.lowerBound - 1]
        surah = first.surah
        DispatchQueue.main.async {
            from = first.number
            DispatchQueue.main.async { to = first.number + part.count - 1 }
        }
    }
    private func big(_ title: String, _ icon: String, _ main: Bool, _ run: @escaping () -> Void) -> some View {
        Button { withAnimation { run() } } label: {
            Label(tr(title), systemImage: icon).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 44)
                .background(main ? AnyShapeStyle(Color.mintAccent) : AnyShapeStyle(.white.opacity(0.14)), in: Capsule())
                .foregroundStyle(main ? Color.deepInk : .white)
        }
        .buttonStyle(.plain)
    }

    private func hidden(_ ayah: Int, _ index: Int) -> Bool {
        !seen.contains("\(ayah)-\(index)") && (hides == "all" || (hides == "some" && (index * 7 + ayah * 3) % 5 < 2))
    }
    private func words(_ id: Int) -> some View {
        let ayah = Quran.all[id - 1]
        return Flow {
            ForEach(Array(ayah.text.split(separator: " ").enumerated()), id: \.offset) { index, token in
                let covered = isWord(token) && hidden(id, index)
                Text(token).font(AyahFont.quran.font(size: 27))
                    .foregroundStyle(player.ayah == id && player.passage != nil ? Color.mintAccent : .white)
                    .opacity(covered ? 0 : 1)
                    .background { if covered { RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(0.22)).padding(.vertical, 12) } }
                    .contentShape(Rectangle())
                    .onTapGesture { if covered { withAnimation(.easeOut(duration: 0.15)) { _ = seen.insert("\(id)-\(index)") } } }
                    .accessibilityLabel(covered ? tr("hiddenWord") : String(token))
            }
            Text("(\(num(ayah.number)))").font(.footnote.weight(.semibold)).foregroundStyle(Color.mintAccent)
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(maxWidth: .infinity)
    }
}

/// Words from right to left in centred lines.
struct Flow: Layout {
    var gap: CGFloat = 7
    private func rows(_ width: CGFloat, _ views: Subviews) -> [(range: Range<Int>, width: CGFloat, height: CGFloat)] {
        var out: [(Range<Int>, CGFloat, CGFloat)] = [], first = 0, w: CGFloat = 0, h: CGFloat = 0
        for i in views.indices {
            let size = views[i].sizeThatFits(.unspecified)
            if i > first && w + gap + size.width > width {
                out.append((first..<i, w, h))
                first = i
                w = 0
                h = 0
            }
            w += (i == first ? 0 : gap) + size.width
            h = max(h, size.height)
        }
        if first < views.count { out.append((first..<views.count, w, h)) }
        return out.map { (range: $0.0, width: $0.1, height: $0.2) }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        return CGSize(width: width, height: rows(width, subviews).reduce(0) { $0 + $1.height })
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(bounds.width, subviews) {
            var x = bounds.midX + row.width / 2
            for i in row.range {
                let size = subviews[i].sizeThatFits(.unspecified)
                // By hand from the right, so the view around it has to be left to right
                subviews[i].place(at: CGPoint(x: x - size.width, y: y + (row.height - size.height) / 2), anchor: .topLeading, proposal: .unspecified)
                x -= size.width + gap
            }
            y += row.height
        }
    }
}
