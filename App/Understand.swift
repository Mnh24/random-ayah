import SwiftUI

// MARK: - The books

/// A file with a piece for each surah: 115 offsets, then packed blocks "ayat, text".
enum Pack {
    struct Block { let ayat: [Int], text: String }
    private static let cache = NSCache<NSString, Box>()
    private final class Box { let blocks: [Block]; init(_ blocks: [Block]) { self.blocks = blocks } }

    /// Reads a file, so not on the main thread.
    static func blocks(_ name: String, surah: Int) -> [Block] {
        let key = "\(name)-\(surah)" as NSString
        if let box = cache.object(forKey: key) { return box.blocks }
        guard let url = Bundle.main.url(forResource: name, withExtension: "pack"), let file = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? file.close() }
        guard let head = try? file.read(upToCount: 460), head.count == 460 else { return [] }
        let bytes = [UInt8](head)
        func offset(_ i: Int) -> Int { (0..<4).reduce(0) { $0 | Int(bytes[i * 4 + $1]) << (8 * $1) } }
        let from = offset(surah - 1), to = offset(surah)
        guard to > from, (try? file.seek(toOffset: UInt64(from))) != nil, let packed = try? file.read(upToCount: to - from),
              let data = try? (packed as NSData).decompressed(using: .lzma) else { return [] }
        let blocks = String(decoding: data as Data, as: UTF8.self).split(separator: "\u{1E}").compactMap { row -> Block? in
            let p = row.split(separator: "\u{1F}", maxSplits: 1)
            return p.count == 2 ? Block(ayat: p[0].split(separator: ",").compactMap { Int($0) }, text: String(p[1])) : nil
        }
        cache.setObject(Box(blocks), forKey: key, cost: data.count)
        return blocks
    }
    static func block(_ name: String, ayah id: Int) -> Block? {
        let ayah = Quran.all[id - 1]
        return blocks(name, surah: ayah.surah).first { $0.ayat.contains(ayah.number) }
    }
}

struct StudyBook: Identifiable, Hashable {
    let id: String, title: String, author: String
    static let tafsir = [
        StudyBook(id: "muyassar", title: "التفسير الميسر", author: "نخبة من العلماء"),
        StudyBook(id: "bahr", title: "البحر المحيط", author: "أبو حيان الأندلسي"),
        StudyBook(id: "nahr", title: "النهر الماد", author: "أبو حيان الأندلسي"),
        StudyBook(id: "durr", title: "الدر المصون", author: "السمين الحلبي"),
        StudyBook(id: "kashshaf", title: "الكشاف", author: "الزمخشري")
    ]
    static let grammar = [
        StudyBook(id: "irab-jadwal", title: "الجدول في إعراب القرآن", author: "محمود صافي"),
        StudyBook(id: "irab-tibyan", title: "التبيان في إعراب القرآن", author: "أبو البقاء العكبري"),
        StudyBook(id: "irab-nahhas", title: "إعراب القرآن", author: "أبو جعفر النحاس")
    ]
    static let reasons = StudyBook(id: "asbab-wahidi", title: "أسباب نزول القرآن", author: "الواحدي")
    static let abrogation = StudyBook(id: "naskh", title: "الإيضاح لناسخ القرآن ومنسوخه", author: "مكي بن أبي طالب")
    var note: String? {
        switch id {
        case "kashshaf": return tr("kashshafNote")
        case "asbab-wahidi": return tr("asbabNote")
        case "naskh": return tr("naskhNote")
        default: return nil
        }
    }
}

/// What a book says of an ayah, in paragraphs that are not too long.
struct Passage {
    var paragraphs: [AttributedString] = []
    var plain = ""
    /// The ayat that are explained together.
    var ayat: [Int] = []
    /// The paragraph where this ayah begins.
    var start = 0

    static func load(_ book: StudyBook, ayah id: Int) -> Passage {
        if book.id == "muyassar" {
            let text = Meanings.arabic(id)
            return Passage(paragraphs: [AttributedString(text)], plain: text, ayat: [Quran.all[id - 1].number])
        }
        guard let block = Pack.block(book.id, ayah: id) else { return Passage() }
        var out = Passage(ayat: block.ayat), quote = false, strong = false
        var plains: [String] = []
        for part in pieces(block.text) {
            var line = AttributedString(), run = "", clean = ""
            func close() {
                guard !run.isEmpty else { return }
                var piece = AttributedString(run)
                if quote { piece.foregroundColor = .mintAccent }
                if strong { piece.inlinePresentationIntent = .stronglyEmphasized }
                line += piece
                clean += run
                run = ""
            }
            for c in part.unicodeScalars {
                switch c.value {
                case 2: close(); quote = true
                case 3: close(); quote = false
                case 4: close(); strong = true
                case 5: close(); strong = false
                default: run.unicodeScalars.append(c)
                }
            }
            close()
            if !clean.trimmingCharacters(in: .whitespaces).isEmpty { out.paragraphs.append(line); plains.append(clean) }
        }
        out.plain = plains.joined(separator: "\n")
        out.start = place(of: id, in: plains, alone: block.ayat.count == 1)
        return out
    }
    /// Lines, and long lines at the end of a sentence.
    private static func pieces(_ text: String) -> [String] {
        text.split(separator: "\n").flatMap { line -> [String] in
            guard line.count > 1200 else { return [String(line)] }
            var out: [String] = [], now = ""
            for part in line.split(separator: ".", omittingEmptySubsequences: false) {
                now += (now.isEmpty ? "" : ".") + part
                if now.count > 700 { out.append(now + "."); now = "" }
            }
            if !now.isEmpty { out.append(now) } else if let last = out.indices.last, !line.hasSuffix(".") { out[last].removeLast() }
            return out
        }
    }
    /// The first words of the ayah stand once in the text of the whole passage, and again where they are explained.
    private static func place(of id: Int, in plains: [String], alone: Bool) -> Int {
        // Many books have a heading such as [سورة البقرة (٢) : الآيات ٣١ الى ٣٣]
        let number = Quran.all[id - 1].number
        if let heading = plains.firstIndex(where: { line in
            guard line.contains("[سورة"), let colon = line.firstIndex(of: ":") else { return false }
            let end = line[colon...].firstIndex(of: "]") ?? line.endIndex
            let numbers = line[colon..<end].split { !$0.isNumber }.compactMap { part in Int(part.compactMap(\.wholeNumberValue).map(String.init).joined()) }
            guard let from = numbers.first, let to = numbers.last else { return false }
            return from <= number && number <= to
        }) { return heading }
        let starts = [false, true].map { Search.plain(Quran.all[id - 1].text, longAlef: $0).split(separator: " ").prefix(2).joined(separator: " ") }.filter { $0.count > 3 }
        let hits = plains.indices.filter { i in
            let line = Search.plain(plains[i])
            return starts.contains { line.contains($0) }
        }
        return (hits.count > 1 && !alone ? hits[1] : hits.first) ?? 0
    }
}

extension Meanings {
    private static var muyassar: [Substring] = {
        guard let url = Bundle.main.url(forResource: "meaning-ar", withExtension: "z"), let packed = try? Data(contentsOf: url),
              let data = try? (packed as NSData).decompressed(using: .zlib) else { return [] }
        return String(decoding: data as Data, as: UTF8.self).split(separator: "\u{1E}", omittingEmptySubsequences: false)
    }()
    static func arabic(_ ayah: Int) -> String {
        muyassar.indices.contains(ayah - 1) ? muyassar[ayah - 1].split(separator: "\u{1F}", maxSplits: 1).first.map(String.init) ?? "" : ""
    }
}

// MARK: - Meaning, tafsir, grammar and more of one ayah

struct UnderstandView: View {
    let ayah: Int
    var word: Int?
    let onOpen: (Int) -> Void
    @State private var part = "meaning"
    var body: some View {
        VStack(spacing: 12) {
            Segments(items: [("meaning", tr("meaningShort")), ("tafsir", tr("tafsir")), ("irab", tr("irab")), ("more", tr("more"))], chosen: $part)
            switch part {
            case "tafsir": BookShelf(ayah: ayah, books: StudyBook.tafsir, key: "tafsirBook")
            case "irab":
                WordGrammar(ayah: ayah, word: word)
                BookShelf(ayah: ayah, books: StudyBook.grammar, key: "irabBook")
            case "more": MoreAbout(ayah: ayah, onOpen: onOpen)
            default: MeaningCard(ayah: ayah)
            }
        }
    }
}

/// Chips for the books, and the beginning of what the chosen one says.
private struct BookShelf: View {
    let ayah: Int
    let books: [StudyBook]
    @AppStorage private var chosen: String
    init(ayah: Int, books: [StudyBook], key: String) {
        self.ayah = ayah
        self.books = books
        _chosen = AppStorage(wrappedValue: books[0].id, key)
    }
    var body: some View {
        let book = books.first { $0.id == chosen } ?? books[0]
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(books) { one in
                    Button { chosen = one.id } label: {
                        Text(one.title).font(.footnote.weight(.semibold)).padding(.horizontal, 13).frame(height: 34)
                            .background(one == book ? AnyShapeStyle(Color.mintAccent) : AnyShapeStyle(.white.opacity(0.14)), in: Capsule())
                            .foregroundStyle(one == book ? Color.deepInk : .white)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        BookCard(ayah: ayah, book: book)
    }
}

struct BookCard: View {
    let ayah: Int
    let book: StudyBook
    @State private var passage: Passage?
    /// So many paragraphs that the card stays short.
    private var shown: Int {
        guard let passage else { return 0 }
        var sum = 0, n = 0
        for p in passage.paragraphs[passage.start...] {
            if n > 0 && sum + p.characters.count > 900 { break }
            sum += p.characters.count
            n += 1
        }
        return n
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            BookHead(ayah: ayah, book: book, passage: passage)
            if let passage {
                if passage.paragraphs.isEmpty {
                    Text(tr("bookSilent")).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                } else {
                    Paragraphs(list: Array(passage.paragraphs[passage.start..<(passage.start + shown)]))
                    if shown < passage.paragraphs.count {
                        NavigationLink { BookPage(ayah: ayah, book: book) } label: {
                            Text(tr("readMore")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent).frame(minHeight: 40).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else { ProgressView().frame(maxWidth: .infinity, minHeight: 80) }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .task(id: "\(ayah)-\(book.id)") {
            passage = nil
            let (ayah, book) = (ayah, book)
            passage = await Task.detached { Passage.load(book, ayah: ayah) }.value
        }
    }
}

private struct BookHead: View {
    let ayah: Int, book: StudyBook, passage: Passage?
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(book.title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Text(book.author).font(.caption).foregroundStyle(.white.opacity(0.7))
                if let list = passage?.ayat, list.count > 1, let a = list.first, let b = list.last {
                    Text(say("\(tr("ayat")) \(num(a)) – \(num(b))")).font(.caption).foregroundStyle(.white.opacity(0.7))
                }
            }
            Spacer()
            if let passage, !passage.plain.isEmpty { CopyButton("\(Quran.all[ayah - 1].shareText)\n\n\(passage.plain)\n(\(book.title) · \(book.author))") }
        }
        if let note = book.note { Text(note).font(.caption).foregroundStyle(.white.opacity(0.75)) }
    }
}

private struct Paragraphs: View {
    let list: [AttributedString]
    var body: some View {
        ForEach(list.indices, id: \.self) { i in
            Text(list[i]).font(.system(size: 17)).lineSpacing(8).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled).id(i)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

/// All that a book says of an ayah.
struct BookPage: View {
    let ayah: Int
    let book: StudyBook
    @State private var passage: Passage?
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        AyahText(text: Quran.all[ayah - 1].text, size: 21)
                        Text(Quran.all[ayah - 1].reference).font(.caption.weight(.semibold)).foregroundStyle(Color.mintAccent)
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading).plate(22)
                    BookHead(ayah: ayah, book: book, passage: passage)
                    if let passage { Paragraphs(list: passage.paragraphs) } else { ProgressView().frame(maxWidth: .infinity) }
                }
                .padding(18)
            }
            .task {
                let (ayah, book) = (ayah, book)
                let loaded = await Task.detached { Passage.load(book, ayah: ayah) }.value
                passage = loaded
                if loaded.start > 0 {
                    try? await Task.sleep(for: .milliseconds(250))
                    withAnimation { proxy.scrollTo(loaded.start, anchor: .top) }
                }
            }
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(book.title).navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

// MARK: - Grammar word by word

struct GrammarWord: Identifiable {
    let id: Int, text: String, parts: [String]
    static func of(_ ayah: Int) -> [GrammarWord] {
        guard let block = Pack.block("words", ayah: ayah) else { return [] }
        return block.text.split(separator: "\n").enumerated().map { index, row in
            let f = row.split(separator: "\t").map(String.init)
            let tokens = f.dropFirst().compactMap { part -> (String, String)? in
                let p = part.split(separator: "~", omittingEmptySubsequences: false).map(String.init)
                guard p.count >= 3, p[1] != "أل التعريف" else { return nil }
                // These only say which particle belongs to the word, and the particle has its own line
                let joins = ["نفي", "تحقيق", "حصر", "نهي", "استقبال", "استفهام", "شرط", "توكيد", "كاف", "إضراب", "استدراك"].contains(p[2])
                return (p[0], p[1] == p[2] || p[2].isEmpty || joins ? p[1] : "\(p[1])، \(p[2])")
            }
            return GrammarWord(id: index, text: f.first ?? "", parts: tokens.count == 1 ? tokens.map(\.1) : tokens.map { "\($0.0): \($0.1)" })
        }
    }
}

private struct WordGrammar: View {
    let ayah: Int
    let word: Int?
    @State private var words: [GrammarWord] = []
    @State private var all = false
    var body: some View {
        let first = word.map { max(0, min($0 - 1, words.count - 4)) } ?? 0
        let list = all || words.count <= 8 ? words : Array(words[first..<min(words.count, first + 6)])
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(tr("wordByWord")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Spacer()
                CopyButton("\(Quran.all[ayah - 1].shareText)\n\n\(words.map { "\($0.text): \($0.parts.joined(separator: " + "))" }.joined(separator: "\n"))\n(The Quranic Treebank · Quranic Arabic Corpus)")
            }
            ForEach(list) { one in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(one.text).font(AyahFont.quran.font(size: 23)).foregroundStyle(Color.mintAccent).lineLimit(1).minimumScaleFactor(0.6)
                        .frame(width: 104, alignment: .leading)
                    VStack(alignment: .leading, spacing: 4) { ForEach(one.parts, id: \.self) { Text($0).font(.subheadline) } }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).padding(.vertical, 3)
                .background(one.id == word ? Color.mintAccent.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if one.id != list.last?.id { Rectangle().fill(.white.opacity(0.12)).frame(height: 1) }
            }
            .environment(\.layoutDirection, .rightToLeft)
            if list.count < words.count {
                Button(tr("allWords")) { withAnimation { all = true } }.font(.subheadline.weight(.semibold)).frame(minHeight: 40)
            }
            Text("The Quranic Treebank · Quranic Arabic Corpus").font(.caption2).foregroundStyle(.white.opacity(0.6)).padding(.top, 8)
        }
        .padding(16)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .task(id: ayah) {
            let id = ayah
            words = await Task.detached { GrammarWord.of(id) }.value
        }
    }
}

// MARK: - More

/// The ayat that are like another one.
enum Similar {
    private static let rows: [Substring] = file("similar")
    static func of(_ ayah: Int) -> [Int] { rows.indices.contains(ayah - 1) ? rows[ayah - 1].split(separator: ",").compactMap { Int($0) } : [] }
    static func file(_ name: String) -> [Substring] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        var rows = text.split(separator: "\n", omittingEmptySubsequences: false)
        if rows.last?.isEmpty == true { rows.removeLast() }
        return rows
    }
    /// The words of the second text that the first does not have in this order.
    static func differences(_ base: String, _ other: String) -> AttributedString {
        let a = base.split(separator: " ").filter(isWord).map { Search.plain(String($0)) }
        let tokens = other.split(separator: " "), at = tokens.indices.filter { isWord(tokens[$0]) }, b = at.map { Search.plain(String(tokens[$0])) }
        var table = [[Int]](repeating: [Int](repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in a.indices.reversed() { for j in b.indices.reversed() { table[i][j] = a[i] == b[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1]) } }
        var same = Set<Int>(), i = 0, j = 0
        while i < a.count && j < b.count {
            if a[i] == b[j] { same.insert(at[j]); i += 1; j += 1 } else if table[i + 1][j] >= table[i][j + 1] { i += 1 } else { j += 1 }
        }
        var out = AttributedString()
        for index in tokens.indices {
            var piece = AttributedString(String(tokens[index]))
            if isWord(tokens[index]) && !same.contains(index) { piece.foregroundColor = .mintAccent }
            out += piece + AttributedString(" ")
        }
        return out
    }
}

private struct MoreAbout: View {
    let ayah: Int
    let onOpen: (Int) -> Void
    @State private var has: Set<String> = []
    var body: some View {
        let surah = Quran.all[ayah - 1].surah
        card {
            if has.contains("asbab") { row("clock.arrow.circlepath", 0x3A86D8, tr("asbab")) { BookPage(ayah: ayah, book: .reasons) }; line }
            if has.contains("similar") { row("equal.circle.fill", 0x1FAE86, tr("similar"), num(Similar.of(ayah).count)) { SimilarView(ayah: ayah, onOpen: onOpen) }; line }
            if has.contains("qiraat") { row("waveform", 0xE39A45, tr("qiraat")) { ReadingsView(ayah: ayah) }; line }
            if has.contains("naskh") { row("arrow.triangle.2.circlepath", 0xE0676F, tr("naskh")) { BookPage(ayah: ayah, book: .abrogation) }; line }
            if has.contains("topics") { row("tag.fill", 0x5B6FD6, tr("topics")) { AyahTopics(ayah: ayah, onOpen: onOpen) }; line }
            row("info.circle.fill", 0x2AA7B8, tr("aboutSurah"), Quran.surahNames[surah - 1]) { SurahPage(surah: surah) }
        }
        .task(id: ayah) {
            let id = ayah
            has = await Task.detached {
                var out: Set<String> = []
                if Pack.block("asbab-wahidi", ayah: id) != nil { out.insert("asbab") }
                if Pack.block("naskh", ayah: id) != nil { out.insert("naskh") }
                if Pack.block("qiraat", ayah: id) != nil { out.insert("qiraat") }
                if !Similar.of(id).isEmpty { out.insert("similar") }
                if !Topics.of(ayah: id).isEmpty { out.insert("topics") }
                return out
            }.value
        }
    }
}

struct SimilarView: View {
    let ayah: Int
    let onOpen: (Int) -> Void
    var body: some View {
        let base = Quran.all[ayah - 1]
        ScrollView {
            LazyVStack(spacing: 12) {
                AyahCard(id: ayah, onOpen: onOpen)
                Text(tr("similarHint")).font(.footnote).foregroundStyle(.white.opacity(0.75)).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(Similar.of(ayah), id: \.self) { id in AyahCard(id: id, colored: Similar.differences(base.text, Quran.all[id - 1].text), onOpen: onOpen) }
            }
            .padding(16)
        }
        .studyScreen(tr("similar"))
    }
}

/// An ayah that opens its page with a tap.
struct AyahCard: View {
    let id: Int
    var colored: AttributedString?
    let onOpen: (Int) -> Void
    var body: some View {
        let ayah = Quran.all[id - 1]
        VStack(alignment: .leading, spacing: 4) {
            Button { onOpen(id) } label: {
                Group {
                    if let colored { Text(colored).font(AyahFont.quran.font(size: 21)).multilineTextAlignment(.leading) } else { AyahText(text: ayah.text, size: 21) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            HStack {
                Text(ayah.reference).font(.caption.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Spacer()
                CopyButton(ayah.shareText)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(14).plate(20)
    }
}

struct ReadingsView: View {
    let ayah: Int
    @State private var words: [(word: String, readings: [(String, String)])] = []
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                AyahCard(id: ayah) { _ in }
                ForEach(words.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(words[i].word).font(AyahFont.quran.font(size: 25)).foregroundStyle(Color.mintAccent)
                            Spacer()
                            CopyButton("\(Quran.all[ayah - 1].reference)\n\(words[i].word)\n" + words[i].readings.map { "\($0.0): \($0.1)" }.joined(separator: "\n"))
                        }
                        ForEach(words[i].readings.indices, id: \.self) { j in
                            Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
                            Text(words[i].readings[j].0).font(.system(size: 19, weight: .semibold))
                            Text(words[i].readings[j].1).font(.subheadline).foregroundStyle(.white.opacity(0.8))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
                    .padding(16).plate(22)
                }
                Text(tr("qiraatNote")).font(.caption).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .textSelection(.enabled)
        .studyScreen(tr("qiraat"))
        .task {
            let id = ayah
            words = await Task.detached {
                (Pack.block("qiraat", ayah: id)?.text ?? "").split(separator: "\n").map { row in
                    let f = row.split(separator: "\t").map(String.init)
                    return (f.first ?? "", f.dropFirst().map { part in
                        let p = part.split(separator: "~", maxSplits: 1).map(String.init)
                        return (p.first ?? "", (p.count > 1 ? p[1] : "").replacingOccurrences(of: "؛", with: "، "))
                    })
                }
            }.value
        }
    }
}

struct SurahPage: View {
    let surah: Int
    @State private var parts: [(String, String)] = []
    var body: some View {
        let info = Quran.surahs[surah - 1], values = Dictionary(parts, uniquingKeysWith: { a, _ in a })
        ScrollView {
            VStack(spacing: 14) {
                Text(Quran.surahNames[surah - 1]).font(.system(size: 34, weight: .bold)).padding(.top, 6)
                if Language.current == .en { Text(info.latin).font(.headline).foregroundStyle(.white.opacity(0.8)) }
                HStack(spacing: 10) {
                    fact(tr(info.isMeccan ? "meccan" : "medinan"), tr("kind"))
                    fact(num(info.count), tr("ayat"))
                    if let order = values["descent"].flatMap({ Int($0.filter(\.isNumber)) }) { fact(num(order), tr("order")) }
                }
                ForEach(parts.filter { !["surah_type", "descent", "words_count"].contains($0.0) }, id: \.0) { key, text in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(tr("info-" + key)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                            Spacer()
                            CopyButton("\(Quran.surahNames[surah - 1])\n\n\(plain(text))\n(Quranpedia.net)")
                        }
                        Text(rich(text)).font(.system(size: 17)).lineSpacing(7).multilineTextAlignment(.leading).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading).environment(\.layoutDirection, .rightToLeft)
                    }
                    .padding(16).plate(22)
                }
                Text("الموسوعة القرآنية · Quranpedia.net").font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            .padding(16)
        }
        .studyScreen(tr("aboutSurah"))
        .task {
            let surah = surah
            parts = await Task.detached {
                (Pack.blocks("surah", surah: surah).first?.text ?? "").split(separator: "\u{07}").compactMap { row -> (String, String)? in
                    let p = row.split(separator: "\u{06}", maxSplits: 1).map(String.init)
                    return p.count == 2 ? (p[0], p[1]) : nil
                }
            }.value
        }
    }
    private func plain(_ text: String) -> String { String(String.UnicodeScalarView(text.unicodeScalars.filter { !(2...5).contains($0.value) })) }
    private func rich(_ text: String) -> AttributedString { AttributedString(plain(text)) }
    private func fact(_ value: String, _ title: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.caption).foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity, minHeight: 74).plate(20)
    }
}

// MARK: - Topics

struct Topic: Identifiable, Hashable {
    let id: Int, parent: Int, name: String, ayat: [Int]
}

enum Topics {
    static let all: [Int: Topic] = {
        var out: [Int: Topic] = [:]
        for row in Similar.file("topics") {
            let f = row.split(separator: "\t", omittingEmptySubsequences: false)
            guard f.count == 4, let id = Int(f[0]) else { continue }
            let ayat = f[3].split(separator: ",").compactMap { place -> Int? in
                let p = place.split(separator: ":").compactMap { Int($0) }
                return p.count == 2 ? Quran.ayah(surah: p[0], number: p[1])?.id : nil
            }
            out[id] = Topic(id: id, parent: Int(f[1]) ?? 0, name: String(f[2]), ayat: ayat)
        }
        return out
    }()
    static let children: [Int: [Topic]] = Dictionary(grouping: all.values, by: \.parent).mapValues { $0.sorted { $0.name < $1.name } }
    private static let byAyah: [Int: [Int]] = {
        var out: [Int: [Int]] = [:]
        for topic in all.values { for id in Set(topic.ayat) { out[id, default: []].append(topic.id) } }
        return out
    }()
    static func of(ayah: Int) -> [Topic] { (byAyah[ayah] ?? []).compactMap { all[$0] }.sorted { $0.name < $1.name } }
    static func search(_ query: String) -> [Topic] {
        let text = Search.plain(query)
        guard text.count > 1 else { return [] }
        return Array(all.values.filter { Search.plain($0.name).contains(text) }.sorted { ($0.name.count, $0.name) < ($1.name.count, $1.name) }.prefix(80))
    }
    /// The ayat of a topic and of all below it.
    static func total(_ id: Int, depth: Int = 0) -> Int {
        (all[id]?.ayat.count ?? 0) + (depth < 6 ? (children[id] ?? []).reduce(0) { $0 + total($1.id, depth: depth + 1) } : 0)
    }
    /// The large ones, with a name in each language.
    static let main: [(Int, String, UInt32, String)] = [
        (4, "sparkles", 0x1FAE86, "topicAllah"), (331, "heart.fill", 0xE0676F, "topicPatience"), (318, "hands.sparkles.fill", 0x3A86D8, "topicPrayer"), (726, "hands.and.sparkles.fill", 0x5B6FD6, "topicDua"),
        (277, "arrow.uturn.backward.circle.fill", 0x1FAE86, "topicRepentance"), (368, "gift.fill", 0xE39A45, "topicThanks"), (2144, "figure.2.and.child.holdinghands", 0xC25FA0, "topicParents"), (1244, "house.fill", 0x3A86D8, "topicFamily"),
        (1541, "scalemass.fill", 0x5B6FD6, "topicJustice"), (98, "cart.fill", 0xE39A45, "topicTrade"), (141, "leaf.fill", 0x7E9A3C, "topicProvision"), (143, "graduationcap.fill", 0x2AA7B8, "topicKnowledge"),
        (171, "tree.fill", 0x1FAE86, "topicParadise"), (108, "flame.fill", 0xE0676F, "topicFire"), (534, "sun.max.trianglebadge.exclamationmark.fill", 0xE39A45, "topicJudgement"), (856, "hourglass", 0x7C8796, "topicDeath"),
        (28, "person.fill.checkmark", 0x3A86D8, "topicBelievers"), (307, "checkmark.seal.fill", 0x1FAE86, "topicTruth"), (524, "figure.child", 0xC25FA0, "topicOrphan"), (696, "person.fill", 0x7E9A3C, "topicIbrahim")
    ]
}

struct TopicsView: View {
    let onOpen: (Int) -> Void
    @State private var query = ""
    @State private var found: [Topic] = []
    @State private var ready = false
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField(tr("searchTopic"), text: $query).autocorrectionDisabled()
                }
                .padding(.horizontal, 16).frame(height: 48).plate(24)
                if !ready { ProgressView().padding(.top, 40) } else if query.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(Topics.main, id: \.0) { id, icon, color, title in
                            if let topic = Topics.all[id] {
                                NavigationLink { TopicView(topic: topic, title: tr(title), onOpen: onOpen) } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Tile(icon: icon, color: color, size: 42)
                                        Text(tr(title)).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                                        Text(say("\(num(Topics.total(id))) \(tr("ayat"))")).font(.caption).foregroundStyle(.white.opacity(0.75))
                                    }
                                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).plate(24)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } else if found.isEmpty { Text(tr("noResults")).foregroundStyle(.secondary).padding(.top, 20) } else { TopicList(topics: found, query: query, onOpen: onOpen) }
                Text("الموسوعة القرآنية · Quranpedia.net").font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            .padding(16)
        }
        .studyScreen(tr("topics"))
        .task { await Task.detached { _ = Topics.children }.value; ready = true }
        .task(id: query) {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            let text = query
            found = await Task.detached { Topics.search(text) }.value
        }
    }
}

private struct TopicList: View {
    let topics: [Topic]
    var query = ""
    let onOpen: (Int) -> Void
    var body: some View {
        LazyVStack(spacing: 8) {
            ForEach(topics) { topic in
                NavigationLink { TopicView(topic: topic, title: topic.name, onOpen: onOpen) } label: {
                    HStack {
                        Text(Highlight.ayah(topic.name, query)).font(.headline).multilineTextAlignment(.leading)
                        Spacer()
                        Text(num(Topics.total(topic.id))).font(.subheadline).foregroundStyle(Color.mintAccent)
                        Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TopicView: View {
    let topic: Topic
    let title: String
    let onOpen: (Int) -> Void
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                TopicList(topics: (Topics.children[topic.id] ?? []).filter { Topics.total($0.id) > 0 }, onOpen: onOpen)
                ForEach(topic.ayat, id: \.self) { AyahCard(id: $0, onOpen: onOpen) }
            }
            .padding(16)
        }
        .studyScreen(title)
    }
}

private struct AyahTopics: View {
    let ayah: Int
    let onOpen: (Int) -> Void
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                AyahCard(id: ayah, onOpen: onOpen)
                TopicList(topics: Topics.of(ayah: ayah), onOpen: onOpen)
            }
            .padding(16)
        }
        .studyScreen(tr("topics"))
    }
}

extension View {
    func studyScreen(_ title: String) -> some View {
        foregroundStyle(.white).background { Backdrop() }.navigationTitle(title).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}

// MARK: - The forms of a root

enum RootForms {
    private static let rows = Similar.file("forms")
    /// Each form with the ayat where it stands, as often as it stands there.
    static func of(_ root: Int) -> [(form: String, ayat: [Int])] {
        guard rows.indices.contains(root) else { return [] }
        return rows[root].split(separator: "\t").compactMap { part in
            let p = part.split(separator: ":")
            return p.count == 2 ? (String(p[0]), p[1].split(separator: ",").compactMap { Int($0) }) : nil
        }
    }
}

struct FormsCard: View {
    let forms: [(form: String, ayat: [Int])]
    @Binding var chosen: String?
    @State private var all = false
    var body: some View {
        let most = max(1, forms.map(\.ayat.count).max() ?? 1), list = all ? forms : Array(forms.prefix(6))
        VStack(spacing: 6) {
            Text(num(forms.reduce(0) { $0 + $1.ayat.count })).font(.system(size: 40, weight: .bold)).foregroundStyle(Color.mintAccent)
            Text(tr("timesInQuran")).font(.caption).foregroundStyle(.white.opacity(0.75)).padding(.bottom, 6)
            ForEach(list, id: \.form) { form, ayat in
                Button { withAnimation { chosen = chosen == form ? nil : form } } label: {
                    HStack(spacing: 12) {
                        Text(form).font(AyahFont.quran.font(size: 21)).lineLimit(1).minimumScaleFactor(0.6).frame(width: 100, alignment: .leading)
                        GeometryReader { box in
                            Capsule().fill(.white.opacity(0.14))
                            Capsule().fill(Color.mintAccent).frame(width: max(6, box.size.width * CGFloat(ayat.count) / CGFloat(most)))
                        }
                        .frame(height: 7)
                        Text(num(ayat.count)).font(.subheadline.weight(.semibold)).monospacedDigit().frame(minWidth: 34, alignment: .trailing)
                    }
                    .padding(.horizontal, 10).frame(minHeight: 46)
                    .background(chosen == form ? Color.mintAccent.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if list.count < forms.count { Button(tr("readMore")) { withAnimation { all = true } }.font(.subheadline.weight(.semibold)).frame(minHeight: 36) }
            Text(tr("formsHint")).font(.caption).foregroundStyle(.white.opacity(0.7))
        }
        .padding(14).plate(24)
    }
}

// MARK: - Tajweed

enum Tajweed {
    /// The colours on light and on dark paper.
    static let colors: [(Character, String, UInt32, UInt32)] = [
        ("g", "tajGhunnah", 0x1B9A48, 0x55D883), ("i", "tajIkhfa", 0x9A45B8, 0xD48CEB), ("b", "tajIqlab", 0x1689B8, 0x5CC8F0), ("q", "tajQalqalah", 0x2A5BD0, 0x86AAFF),
        ("m", "tajMadd", 0xD0402C, 0xFF8572), ("n", "tajArid", 0xD9820F, 0xFFB95A), ("l", "tajLazim", 0x9E1440, 0xFF6C97), ("s", "tajSilent", 0x9B9B93, 0x7E8788)
    ]
    private static let rows = Similar.file("tajweed")
    static func marks(_ ayah: Int) -> [(NSRange, Character)] {
        guard rows.indices.contains(ayah - 1) else { return [] }
        return rows[ayah - 1].split(separator: ";").compactMap { part in
            guard let rule = part.last else { return nil }
            let p = part.dropLast().split(separator: ",").compactMap { Int($0) }
            return p.count == 2 && p[1] > p[0] ? (NSRange(location: p[0], length: p[1] - p[0]), rule) : nil
        }
    }
    static func color(_ rule: Character, dark: Bool) -> UIColor {
        let one = colors.first { $0.0 == rule } ?? colors[0]
        return UIColor(rgb(dark ? one.3 : one.2))
    }
}

struct TajweedLegend: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 9) {
            ForEach(Tajweed.colors, id: \.0) { _, title, light, dark in
                HStack(spacing: 8) {
                    Circle().fill(LinearGradient(colors: [rgb(light), rgb(dark)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 14, height: 14)
                    Text(tr(title)).font(.footnote).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
        }
    }
}
