import SwiftUI

// MARK: - Hadith

struct Hadith: Identifiable {
    let id: Int, number: String, title: String, text: String, source: String, explanation: String, hints: [String]
    /// The words of the hadith in Arabic, also when the rest is in another language.
    let arabic: String
    let arabicSource: String

    /// From HadeethEnc.com, unchanged. The files have pieces of 40 hadiths.
    static func load(_ id: Int) -> Hadith? {
        guard let own = row(id, Language.current.rawValue), let ar = row(id, "ar"), own.count == 6, ar.count == 6 else { return nil }
        return Hadith(id: id, number: own[0], title: own[1], text: own[2], source: own[3], explanation: own[4],
                      hints: own[5].split(separator: "\u{1D}").map(String.init), arabic: ar[2], arabicSource: ar[3])
    }
    private static let cache = NSCache<NSString, NSArray>()
    private static func row(_ id: Int, _ language: String) -> [String]? {
        guard let url = Bundle.main.url(forResource: "hadith-\(language)", withExtension: "pieces"), let file = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? file.close() }
        func number(at offset: Int) -> Int {
            guard (try? file.seek(toOffset: UInt64(offset))) != nil, let data = try? file.read(upToCount: 4), data.count == 4 else { return 0 }
            return data.enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
        }
        let count = number(at: 0), per = number(at: 4)
        guard per > 0, (0..<count).contains(id) else { return nil }
        let piece = id / per, key = "\(language)-\(piece)" as NSString
        if let rows = cache.object(forKey: key) as? [String] { return fields(rows, id % per) }
        let from = number(at: 8 + piece * 4), to = number(at: 12 + piece * 4)
        guard to > from, (try? file.seek(toOffset: UInt64(from))) != nil, let packed = try? file.read(upToCount: to - from),
              let data = try? (packed as NSData).decompressed(using: .lzma) else { return nil }
        let rows = String(decoding: data as Data, as: UTF8.self).components(separatedBy: "\u{1E}")
        cache.setObject(rows as NSArray, forKey: key)
        return fields(rows, id % per)
    }
    private static func fields(_ rows: [String], _ index: Int) -> [String]? { rows.indices.contains(index) ? rows[index].components(separatedBy: "\u{1F}") : nil }

    private static var known: (Language, [String], [String])?
    /// The titles, and the same without vowel signs for searching.
    static var titles: (shown: [String], plain: [String]) {
        if let known, known.0 == Language.current { return (known.1, known.2) }
        let rows = Similar.file("hadith-\(Language.current.rawValue)").map(String.init)
        known = (Language.current, rows, rows.map(Meanings.plain))
        return (known!.1, known!.2)
    }
    static let forty: [Int] = Similar.file("forty").compactMap { Int($0) }
    private static let short: [Int] = Similar.file("daily").compactMap { Int($0) }
    /// A short authentic one for each day.
    static func ofDay(_ date: Date) -> Int {
        guard !short.isEmpty else { return 0 }
        let day = Int(Calendar.current.startOfDay(for: date).timeIntervalSince1970 / 86_400 + 0.5)
        return short[(day * 379) % short.count]
    }
    var shareText: String {
        "\(arabic)\n(\(arabicSource))" + (Language.current == .ar ? "" : "\n\n\(text)\n(\(source))") + "\nHadeethEnc.com"
    }
}

struct HadithList: View {
    @State private var part = "all"
    @State private var query = ""
    @State private var titles: [String] = []
    @State private var found: [Int]?
    @AppStorage("savedHadith") private var saved = ""
    private var savedIDs: [Int] { saved.split(separator: ",").compactMap { Int($0) } }
    var body: some View {
        let list = found ?? (part == "forty" ? Hadith.forty : part == "saved" ? savedIDs.reversed() : Array(titles.indices))
        ScrollView {
            LazyVStack(spacing: 10) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField(tr("searchHadith"), text: $query).autocorrectionDisabled()
                }
                .padding(.horizontal, 16).frame(height: 48).plate(24)
                if query.isEmpty {
                    Segments(items: [("all", tr("allHadith")), ("forty", tr("forty")), ("saved", tr("saved"))], chosen: $part)
                    if part == "all" { HadithOfDay().padding(.vertical, 4) }
                }
                if titles.isEmpty { ProgressView().padding(40) } else if list.isEmpty {
                    Text(tr(found == nil ? "noSavedHadith" : "noResults")).foregroundStyle(.white.opacity(0.7)).padding(.top, 30)
                }
                ForEach(Array(list.enumerated()), id: \.element) { index, id in
                    if titles.indices.contains(id) {
                        NavigationLink { HadithPager(list: list, index: index) } label: {
                            HStack(spacing: 14) {
                                Text(num(index + 1)).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6).frame(width: 38, height: 38).background(.white.opacity(0.15), in: Circle())
                                Text(Highlight.text(titles[id], query)).font(.subheadline.weight(.semibold)).lineSpacing(3).lineLimit(found == nil ? 3 : nil).multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
                            }
                            .padding(12).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous)).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .studyScreen(tr("hadith"))
        .task { titles = await Task.detached { Hadith.titles.shown }.value }
        .task(id: query) {
            guard !query.isEmpty else { return found = nil }
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            let words = Meanings.plain(query).split(separator: " ").map(String.init)
            found = await Task.detached { let all = Hadith.titles.plain; return all.indices.filter { i in words.allSatisfy { all[i].contains($0) } } }.value
        }
    }
}

struct HadithOfDay: View {
    @State private var hadith: Hadith?
    @AppStorage("hadithOn") private var on = false
    @State private var refused = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(tr("hadithOfDay")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Spacer()
                if let hadith { CopyButton(hadith.shareText) }
            }
            if let hadith {
                NavigationLink { HadithPager(list: [hadith.id], index: 0) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(hadith.text).font(.body).lineSpacing(5).lineLimit(7).multilineTextAlignment(.leading)
                        Text(hadith.source).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Rectangle().fill(.white.opacity(0.14)).frame(height: 1)
            Toggle(isOn: $on) { Text(tr("hadithEveryDay")).font(.subheadline.weight(.semibold)) }
            if refused { Text(tr("notAllowed")).font(.caption).foregroundStyle(.white.opacity(0.8)) }
        }
        .padding(16).plate(24)
        .task { hadith = await Task.detached { Hadith.load(Hadith.ofDay(.now)) }.value }
        .onChange(of: on) { _, new in Reminders.changed(new) { refused = true; on = false } }
    }
}

/// One hadith after the other, by swiping.
struct HadithPager: View {
    let list: [Int]
    @State var index: Int
    @AppStorage("savedHadith") private var saved = ""
    var body: some View {
        let id = list[min(index, list.count - 1)], ids = saved.split(separator: ",").compactMap { Int($0) }
        VStack(spacing: 0) {
            HadithPage(id: id).id(id)
            if list.count > 1 {
                HStack {
                    step("chevron.backward", index > 0) { index -= 1 }
                    Spacer()
                    Text(say("\(num(index + 1)) \(tr("of")) \(num(list.count))")).font(.subheadline.weight(.semibold))
                    Spacer()
                    step("chevron.forward", index < list.count - 1) { index += 1 }
                }
                .padding(.horizontal, 18).padding(.vertical, 8)
            }
        }
        .studyScreen(tr("hadith"))
        .toolbar {
            Button { saved = (ids.contains(id) ? ids.filter { $0 != id } : ids + [id]).map(String.init).joined(separator: ",") } label: {
                Image(systemName: ids.contains(id) ? "bookmark.fill" : "bookmark")
            }
            .accessibilityLabel(tr("save"))
        }
    }
    private func step(_ icon: String, _ on: Bool, _ run: @escaping () -> Void) -> some View {
        Button { withAnimation { run() } } label: {
            Image(systemName: icon).font(.headline).frame(width: 46, height: 46).background(.white.opacity(0.14), in: Circle())
        }
        .buttonStyle(.plain).disabled(!on).opacity(on ? 1 : 0.35)
    }
}

private struct HadithPage: View {
    let id: Int
    @State private var hadith: Hadith?
    var body: some View {
        ScrollView {
            if let hadith {
                VStack(spacing: 14) {
                    part(tr("hadith"), hadith.arabic, source: hadith.arabicSource, size: 20, copy: "\(hadith.arabic)\n(\(hadith.arabicSource))\nHadeethEnc.com").environment(\.layoutDirection, .rightToLeft)
                    if Language.current != .ar { part(tr("meaningShort"), hadith.text, source: hadith.source, size: 17, copy: "\(hadith.text)\n(\(hadith.source))\nHadeethEnc.com") }
                    if !hadith.explanation.isEmpty { part(tr("explanation"), hadith.explanation, source: "", size: 17, copy: "\(hadith.title)\n\n\(hadith.explanation)\n(HadeethEnc.com)") }
                    if !hadith.hints.isEmpty { part(tr("benefits"), hadith.hints.map { "• \($0)" }.joined(separator: "\n"), source: "", size: 16, copy: hadith.hints.joined(separator: "\n") + "\n(HadeethEnc.com)") }
                    Text(say("HadeethEnc.com · \(num(Int(hadith.number) ?? 0))")).font(.caption).foregroundStyle(.white.opacity(0.6))
                }
                .padding(16)
            } else { ProgressView().padding(60) }
        }
        .task { let id = id; hadith = await Task.detached { Hadith.load(id) }.value }
    }
    private func part(_ title: String, _ text: String, source: String, size: CGFloat, copy: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Spacer()
                CopyButton(copy)
            }
            Text(text).font(.system(size: size)).lineSpacing(size * 0.42).multilineTextAlignment(.leading).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            if !source.isEmpty { Text(source).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.75)) }
        }
        .padding(16).plate(24)
    }
}

// MARK: - Duas by situation

struct Dua: Identifiable { let id: Int, arabic: String, meaning: String, count: Int, source: String }

struct DuaSituation: Identifiable {
    let id: Int, group: String, title: String, duas: [Dua]
    /// Hisn al-Muslim. Kurdish by imanikurd, English by hisnmuslim.com.
    static func load() -> [DuaSituation] {
        Similar.file("duas").compactMap { line in
            let rows = line.split(separator: "\u{1E}").map { $0.split(separator: "\u{1F}", omittingEmptySubsequences: false).map(String.init) }
            guard let head = rows.first, head.count == 5, let id = Int(head[1]) else { return nil }
            let language = Language.current
            return DuaSituation(id: id, group: head[0], title: language == .ku ? head[2] : language == .ar ? head[3] : head[4], duas: rows.dropFirst().enumerated().compactMap { index, f in
                guard f.count == 5 else { return nil }
                return Dua(id: index, arabic: f[0], meaning: language == .ku ? f[1] : language == .en ? f[2] : "", count: Int(f[3]) ?? 1, source: f[4])
            })
        }
    }
    static let groups: [(String, String, UInt32)] = [
        ("duaTravel", "airplane", 0x3A86D8), ("duaSick", "cross.case.fill", 0xE0676F), ("duaFood", "fork.knife", 0xE39A45), ("duaRain", "cloud.rain.fill", 0x2AA7B8),
        ("duaSad", "heart.fill", 0x5B6FD6), ("duaMosque", "building.columns.fill", 0x1FAE86), ("duaDay", "sun.max.fill", 0xE39A45), ("duaPrayer", "person.fill.checkmark", 0x1FAE86),
        ("duaFamily", "figure.2.and.child.holdinghands", 0xC25FA0), ("duaDeath", "leaf.fill", 0x7C8796), ("duaHajj", "cube.fill", 0x8A6D3B), ("duaOther", "ellipsis.circle.fill", 0x5B6FD6)
    ]
}

struct DuasView: View {
    @State private var all: [DuaSituation] = []
    @State private var query = ""
    var body: some View {
        let text = Meanings.plain(query)
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField(tr("searchShort"), text: $query).autocorrectionDisabled()
                }
                .padding(.horizontal, 16).frame(height: 48).plate(24)
                if text.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(DuaSituation.groups, id: \.0) { key, icon, color in
                            let list = all.filter { $0.group == key }
                            NavigationLink { DuaGroup(title: tr(key), list: list) } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    Tile(icon: icon, color: color, size: 42)
                                    Text(tr(key)).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                                    Text(say("\(num(list.reduce(0) { $0 + $1.duas.count })) \(tr("dua"))")).font(.caption).foregroundStyle(.white.opacity(0.75))
                                }
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading).plate(24)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    let found = all.filter { one in Meanings.plain(one.title).contains(text) || one.duas.contains { Meanings.plain($0.arabic).contains(text) || Meanings.plain($0.meaning).contains(text) } }
                    if found.isEmpty { Text(tr("noResults")).foregroundStyle(.white.opacity(0.7)).padding(.top, 20) }
                    SituationRows(list: found, query: query)
                }
                Text(tr("duaSource")).font(.caption).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .studyScreen(tr("duas"))
        .task { all = await Task.detached { DuaSituation.load() }.value }
    }
}

private struct DuaGroup: View {
    let title: String, list: [DuaSituation]
    var body: some View {
        ScrollView { SituationRows(list: list).padding(16) }.studyScreen(title)
    }
}

private struct SituationRows: View {
    let list: [DuaSituation]
    var query = ""
    var body: some View {
        LazyVStack(spacing: 8) {
            ForEach(list) { one in
                NavigationLink { SituationPage(one: one, query: query) } label: {
                    HStack {
                        Text(Highlight.text(one.title, query)).font(.headline).multilineTextAlignment(.leading)
                        Spacer()
                        Text(num(one.duas.count)).font(.subheadline).foregroundStyle(Color.mintAccent)
                        Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous)).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct SituationPage: View {
    let one: DuaSituation
    var query = ""
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                Text(one.title).font(.title3.bold()).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                ForEach(one.duas) { DuaCard(dua: $0, query: query) }
            }
            .padding(16)
        }
        .studyScreen(tr("duas"))
    }
}

struct DuaCard: View {
    let dua: Dua
    /// What was searched for, to show it in green.
    var query = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if dua.count > 1 { Text(say("\(num(dua.count)) \(tr("timesWord"))")).font(.caption.weight(.bold)).padding(.horizontal, 10).frame(height: 26).background(Color.mintAccent, in: Capsule()).foregroundStyle(Color.deepInk) }
                Spacer()
                CopyButton([dua.arabic, dua.meaning, dua.source.isEmpty ? "" : "(\(dua.source))"].filter { !$0.isEmpty }.joined(separator: "\n\n"))
            }
            Text(Highlight.text(dua.arabic, query)).font(.system(size: 21, weight: .medium)).lineSpacing(11).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).environment(\.layoutDirection, .rightToLeft)
            if !dua.meaning.isEmpty { Text(Highlight.text(dua.meaning, query)).font(.body).lineSpacing(4).foregroundStyle(.white.opacity(0.85)).multilineTextAlignment(.leading) }
            if !dua.source.isEmpty { Text(dua.source).font(.caption).foregroundStyle(Color.mintAccent).environment(\.layoutDirection, .rightToLeft) }
        }
        .textSelection(.enabled)
        .padding(16).plate(24)
    }
}
