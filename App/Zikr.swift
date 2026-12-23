import SwiftUI

struct Zikr {
    let count: Int
    let text: String
    let source: String
}

enum ZikrSet: String, CaseIterable, Identifiable, Hashable {
    case morning, evening, prayer, sleep
    var id: String { rawValue }
    var title: String { ["morning": "morning", "evening": "evening", "prayer": "afterPrayer", "sleep": "sleepZikr"][rawValue] ?? rawValue }
    /// For the small icons of the Daily tab.
    var short: String { ["morning": "morningShort", "evening": "eveningShort", "prayer": "afterPrayerShort"][rawValue] ?? "sleepShort" }
    var icon: String { ["morning": "sun.horizon.fill", "evening": "sunset.fill", "prayer": "checkmark.seal.fill"][rawValue] ?? "moon.zzz.fill" }
    var color: UInt32 { ["morning": 0xE39A45, "evening": 0xDD6F73, "prayer": 0x3A86D8][rawValue] ?? 0x5B6FD6 }
    var items: [Zikr] { Self.all[self] ?? [] }

    private static let all: [ZikrSet: [Zikr]] = {
        guard let url = Bundle.main.url(forResource: "adhkar", withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var sets: [ZikrSet: [Zikr]] = [:]
        for line in text.split(separator: "\n") {
            let p = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard p.count == 4, let set = ZikrSet(rawValue: p[0]), let count = Int(p[1]) else { continue }
            sets[set, default: []].append(Zikr(count: count, text: p[2].replacingOccurrences(of: "\\n", with: "\n"), source: p[3]))
        }
        return sets
    }()
}

/// How often each zikr was said. It starts anew each day, after a prayer already after two hours.
final class ZikrStore: ObservableObject {
    private struct State: Codable { var time: Date, counts: [Int] }
    @Published private var states: [String: State] = [:] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(states), forKey: "zikr") }
    }
    init() {
        states = UserDefaults.standard.data(forKey: "zikr").flatMap { try? JSONDecoder().decode([String: State].self, from: $0) } ?? [:]
        freshen()
    }
    func reload() {
        states = UserDefaults.standard.data(forKey: "zikr").flatMap { try? JSONDecoder().decode([String: State].self, from: $0) } ?? [:]
        freshen()
    }
    func freshen() {
        // The day of the adhkar ends at four in the morning
        func day(_ date: Date) -> Date { Calendar.current.startOfDay(for: date.addingTimeInterval(-4 * 3600)) }
        let kept = states.filter { key, state in
            let same = state.counts.count == ZikrSet(rawValue: key)?.items.count
            return same && (key == "prayer" ? Date().timeIntervalSince(state.time) < 7200 : day(state.time) == day(.now))
        }
        if kept.count != states.count { states = kept }
    }
    func counts(_ set: ZikrSet) -> [Int] { states[set.rawValue]?.counts ?? Array(repeating: 0, count: set.items.count) }
    func count(_ set: ZikrSet, _ index: Int) {
        var list = counts(set)
        guard list.indices.contains(index), list[index] < set.items[index].count else { return }
        list[index] += 1
        states[set.rawValue] = State(time: .now, counts: list)
    }
    func reset(_ set: ZikrSet) { states[set.rawValue] = nil }
    func finished(_ set: ZikrSet) -> Int { zip(counts(set), set.items).filter { $0 >= $1.count }.count }
    func state(_ set: ZikrSet) -> String {
        let done = finished(set), all = set.items.count
        return done == 0 ? tr("begin") : done == all ? tr("done") : say("\(num(done)) \(tr("of")) \(num(all))")
    }
}

struct ZikrView: View {
    let set: ZikrSet
    @EnvironmentObject private var store: ZikrStore
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var taps = 0

    var body: some View {
        let items = set.items, counts = store.counts(set)
        VStack(spacing: 18) {
            GeometryReader { geo in
                Capsule().fill(.white.opacity(0.15))
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color.mintAccent).frame(width: geo.size.width * Double(store.finished(set)) / Double(max(items.count, 1)))
                    }
            }
            .frame(height: 6)
            if index < items.count {
                let zikr = items[index]
                ViewThatFits(in: .vertical) {
                    text(zikr)
                    ScrollView { text(zikr) }
                }
                .frame(maxHeight: .infinity)
                .id(index)
                .transition(.opacity)
                HStack {
                    arrow("chevron.backward", "backOne", index > 0) { index -= 1 }
                    Spacer()
                    Button(action: count) { ring(counts[index], zikr.count) }.buttonStyle(.plain)
                    Spacer()
                    arrow("chevron.forward", "nextOne", true) { index += 1 }
                }
                Text(tr("tapToCount")).font(.footnote).foregroundStyle(.white.opacity(0.7))
            } else {
                Spacer()
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 64)).foregroundStyle(Color.mintAccent)
                    Text(tr(store.finished(set) == items.count ? "accepted" : set.title)).font(.title2.bold())
                    Text(store.state(set)).foregroundStyle(.white.opacity(0.8))
                }
                .frame(maxWidth: .infinity).padding(30).plate(32)
                Spacer()
                MainButton(title: tr("close")) { dismiss() }
                Button(tr("again")) {
                    store.reset(set)
                    withAnimation { index = 0 }
                }
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background { Backdrop() }
        .navigationTitle(tr(set.title)).navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.impact, trigger: taps)
        .onAppear {
            store.freshen()
            // Go on where it was left
            let counts = store.counts(set)
            index = items.indices.first { counts[$0] < items[$0].count } ?? items.count
        }
    }

    private func count() {
        store.count(set, index)
        taps += 1
        guard store.counts(set)[index] >= set.items[index].count else { return }
        let done = index
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            if index == done { withAnimation(.easeInOut(duration: 0.25)) { index += 1 } }
        }
    }

    private func text(_ zikr: Zikr) -> some View {
        VStack(spacing: 14) {
            Text(zikr.text).font(AyahFont.quran.font(size: zikr.text.count > 260 ? 24 : 29))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            if !zikr.source.isEmpty { Text(zikr.source).font(.footnote.weight(.semibold)).foregroundStyle(Color.mintAccent).multilineTextAlignment(.center) }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(20).padding(.top, 14).plate(28)
        .contentShape(Rectangle())
        .onTapGesture(perform: count)
        .overlay(alignment: .topTrailing) { CopyButton(zikr.source.isEmpty ? zikr.text : "\(zikr.text)\n(\(zikr.source))").padding(10) }
    }
    private func ring(_ value: Int, _ of: Int) -> some View {
        ZStack {
            Circle().stroke(.white.opacity(0.18), lineWidth: 13)
            Circle().trim(from: 0, to: Double(value) / Double(max(of, 1))).stroke(Color.mintAccent, style: StrokeStyle(lineWidth: 13, lineCap: .round))
                .rotationEffect(.degrees(-90)).animation(.snappy, value: value)
            VStack(spacing: 0) {
                Text(num(value)).font(.system(size: 42, weight: .bold)).contentTransition(.numericText())
                Text(say("\(tr("of")) \(num(of))")).font(.subheadline).foregroundStyle(.white.opacity(0.75))
            }
        }
        .frame(width: 140, height: 140).padding(7)
        .contentShape(Circle())
    }
    private func arrow(_ icon: String, _ label: String, _ on: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.easeInOut(duration: 0.2)) { action() } } label: {
            Image(systemName: icon).font(.headline).frame(width: 50, height: 50).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .modifier(Glass(shape: Circle()))
        .opacity(on ? 1 : 0).disabled(!on)
        .accessibilityLabel(tr(label))
    }
}

// MARK: - The meaning of an ayah

/// Translations from QuranEnc.com, unchanged: Kurdish by Bamoki, the Arabic Muyassar and English by the Rowwad Translation Center.
enum Meanings {
    private static var loaded: (Language, [Substring])?
    private static let lock = NSLock()

    static var source: String {
        switch Language.current {
        case .ku: return "محەمەد ساڵح باموکی · QuranEnc.com v1.1.1"
        case .ar: return "نخبة من العلماء · QuranEnc.com"
        case .en: return "Rowwad Translation Center · QuranEnc.com v1.0.22"
        }
    }
    /// Letters that are written in different ways in Kurdish and Arabic become the same.
    static func plain(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        for s in text.lowercased().unicodeScalars {
            switch s.value {
            case 0x64A, 0x649, 0x6CC, 0x6CE, 0x626: out.append("ی")
            case 0x643, 0x6A9: out.append("ک")
            case 0x647, 0x6BE, 0x6D5, 0x629, 0x6C0: out.append("ه")
            case 0x622, 0x623, 0x625, 0x671: out.append("ا")
            case 0x6C6, 0x6C7, 0x624: out.append("و")
            case 0x695: out.append("ر")
            case 0x6B5: out.append("ل")
            case 0x200B...0x200F, 0x640, 0x64B...0x65F, 0x670: break
            default: out.append(s)
            }
        }
        return String(out)
    }
    /// The ayat whose meaning has all these words. Not on the main thread.
    static func search(_ query: String) -> [Int] {
        let words = plain(query).split(separator: " ").map(String.init)
        guard words.joined().count > 1, of(1) != nil else { return [] }
        lock.lock()
        let rows = loaded?.1 ?? []
        if plainRows?.0 != Language.current { plainRows = (Language.current, rows.map { plain(String($0.split(separator: "\u{1F}", maxSplits: 1).first ?? "")) }) }
        let list = plainRows?.1 ?? []
        lock.unlock()
        return list.indices.filter { i in words.allSatisfy { list[i].contains($0) } }.map { $0 + 1 }
    }
    private static var plainRows: (Language, [String])?

    /// The meaning and its footnotes. Reads a file, so not on the main thread.
    static func of(_ ayah: Int) -> (text: String, notes: String)? {
        lock.lock()
        defer { lock.unlock() }
        let language = Language.current
        if loaded?.0 != language {
            guard let url = Bundle.main.url(forResource: "meaning-\(language.rawValue)", withExtension: "z"), let packed = try? Data(contentsOf: url),
                  let data = try? (packed as NSData).decompressed(using: .zlib) else { return nil }
            loaded = (language, String(decoding: data as Data, as: UTF8.self).split(separator: "\u{1E}", omittingEmptySubsequences: false))
        }
        guard let rows = loaded?.1, rows.indices.contains(ayah - 1) else { return nil }
        let parts = rows[ayah - 1].split(separator: "\u{1F}", maxSplits: 1).map(String.init)
        return (parts.first ?? "", parts.count > 1 ? parts[1] : "")
    }
}

struct MeaningCard: View {
    let ayah: Int
    @State private var meaning: (text: String, notes: String)?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(tr("meaning")).font(.caption.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Spacer()
                CopyButton("\(Quran.all[ayah - 1].shareText)\n\n\(meaning?.text ?? "")\n(\(Meanings.source))")
            }
            Text(meaning?.text ?? " ").font(.body).lineSpacing(5)
            if let notes = meaning?.notes, !notes.isEmpty { Text(notes).font(.footnote).foregroundStyle(.white.opacity(0.75)) }
            Text(Meanings.source).font(.caption2).foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .textSelection(.enabled)
        .task(id: ayah) {
            let id = ayah
            meaning = await Task.detached { Meanings.of(id) }.value
        }
    }
}
