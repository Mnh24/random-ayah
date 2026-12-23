import SwiftUI

struct Book: Identifiable, Hashable {
    let id: String
    let title: String
    let author: String
    let year: Int
}

/// The nine classical dictionaries, by the roots of the Quran's words.
enum Dictionary9 {
    static let books = [
        Book(id: "ayn", title: "كتاب العين", author: "الخليل بن أحمد", year: 786),
        Book(id: "thd", title: "تهذيب اللغة", author: "الأزهري", year: 980),
        Book(id: "sihah", title: "الصحاح", author: "الجوهري", year: 1003),
        Book(id: "maqayis", title: "مقاييس اللغة", author: "ابن فارس", year: 1004),
        Book(id: "mhk", title: "المحكم", author: "ابن سيده", year: 1066),
        Book(id: "mufradat", title: "المفردات", author: "الراغب الأصفهاني", year: 1108),
        Book(id: "ls", title: "لسان العرب", author: "ابن منظور", year: 1311),
        Book(id: "qamus", title: "القاموس المحيط", author: "الفيروزآبادي", year: 1415),
        Book(id: "taj", title: "تاج العروس", author: "الزبيدي", year: 1790)
    ]

    static let roots: [(root: String, gist: String)] = Quran.lines(of: "roots").map { line in
        let f = Quran.fields(line)
        return (f[0], f.count > 1 ? f[1] : "")
    }
    static func spaced(_ root: Int) -> String { roots[root].root.map(String.init).joined(separator: " ") }

    /// For each ayah, the root of each of its words. Nil for words such as "من".
    static let wordRoots: [[Int?]] = Quran.lines(of: "wordroots").map { line in
        line.utf8.split(separator: UInt8(ascii: " ")).map { (part) -> Int? in
            var value = 0
            for byte in part {
                guard (48...57).contains(byte) else { return nil }
                value = value * 10 + Int(byte) - 48
            }
            return value
        }
    }
    static func root(ofWord word: Int, ayah: Int) -> Int? {
        let row = wordRoots[ayah - 1]
        return row.indices.contains(word) ? row[word] : nil
    }
    static func ayat(withRoot root: Int) -> [Int] {
        wordRoots.indices.filter { wordRoots[$0].contains(root) }.map { $0 + 1 }
    }

    private static var places: [String: [(Int, Int)]] = [:]

    /// What a book says of a root, in paragraphs.
    static func entry(_ book: Book, root: Int) -> [String] {
        if places[book.id] == nil, let url = Bundle.main.url(forResource: book.id, withExtension: "idx"),
           let content = try? String(contentsOf: url, encoding: .utf8) {
            places[book.id] = content.split(separator: "\n").map { line in
                let p = line.split(separator: " ").compactMap { Int($0) }
                return (p[0], p[1])
            }
        }
        guard let list = places[book.id], list.indices.contains(root), list[root].1 > 0,
              let url = Bundle.main.url(forResource: book.id, withExtension: "dat"),
              let file = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? file.close() }
        try? file.seek(toOffset: UInt64(list[root].0))
        guard let packed = try? file.read(upToCount: list[root].1),
              let data = try? (packed as NSData).decompressed(using: .zlib),
              let text = String(data: data as Data, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").map(String.init)
    }
}

/// Makes words that are written in different ways equal, for searching.
enum Search {
    static func plain(_ text: String, longAlef: Bool = false) -> String {
        var out = String.UnicodeScalarView()
        let scalars = Array(text.unicodeScalars)
        for (i, s) in scalars.enumerated() {
            switch s.value {
            case 0x622, 0x623, 0x625, 0x671: out.append("ا")
            case 0x624: out.append("و")
            case 0x626, 0x649, 0x6CC: out.append("ي")
            case 0x629: out.append("ه")
            case 0x6A9: out.append("ك")
            case 0x621: break
            case 0x670 where longAlef:
                let before = i > 0 ? scalars[i - 1].value : 0
                if before == 0x649 { break }                       // على
                if before == 0x648 { _ = out.popLast() }           // الصلوة
                out.append("ا")
            case 0x627...0x63A, 0x641...0x64A, 0x20: out.append(s)
            default: break
            }
        }
        return String(out)
    }
    static let ayat: [(String, String)] = Quran.all.map { (plain($0.text), plain($0.text, longAlef: true)) }

    static func ayat(matching query: String) -> [Int] {
        let words = plain(query).split(separator: " ").map(String.init)
        guard !words.isEmpty, words.joined().count > 1 else { return [] }
        return ayat.indices.filter { i in words.allSatisfy { ayat[i].0.contains($0) || ayat[i].1.contains($0) } }.map { $0 + 1 }
    }

    static func roots(matching query: String) -> [Int] {
        let word = plain(query).replacingOccurrences(of: " ", with: "")
        guard !word.isEmpty else { return [] }
        var found = Dictionary9.roots.indices.filter { plain(Dictionary9.roots[$0].root) == word }
        var counts: [Int: Int] = [:]
        for ayah in Quran.all.indices {
            guard ayat[ayah].0.contains(word) || ayat[ayah].1.contains(word) else { continue }
            let tokens = Quran.all[ayah].text.split(separator: " ").filter(isWord)
            for (i, token) in tokens.enumerated() {
                guard let root = Dictionary9.root(ofWord: i, ayah: ayah + 1) else { continue }
                let a = plain(String(token)), b = plain(String(token), longAlef: true)
                if a == word || b == word { counts[root, default: 0] += 100 } else if a.contains(word) || b.contains(word) { counts[root, default: 0] += 1 }
            }
        }
        found += counts.sorted { $0.value > $1.value }.map(\.key).filter { !found.contains($0) }
        return Array(found.prefix(30))
    }
}

struct DictionaryView: View {
    @EnvironmentObject private var router: Router
    @State private var query = ""
    @State private var results: [Int] = []
    @State private var path: [Int] = []
    private let sample = Array(Quran.shuffledWords().prefix(24))

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        TextField(tr("searchWord"), text: $query).autocorrectionDisabled()
                    }
                    .padding(.horizontal, 16).frame(height: 48).plate(24)
                    if query.isEmpty {
                        Text(tr("someWords")).font(.headline).padding(.top, 8)
                        ForEach(sample, id: \.self) { word in row(word.root, word: word.text, meaning: word.meaning) }
                    } else if results.isEmpty {
                        Text(tr("noResults")).foregroundStyle(.secondary).padding(.top, 20)
                    } else {
                        ForEach(results, id: \.self) { root in row(root, word: Dictionary9.spaced(root), meaning: Dictionary9.roots[root].gist) }
                    }
                }
                .padding(16)
            }
            .background { Backdrop() }
            .navigationTitle(tr("dictionary"))
            .navigationDestination(for: Int.self) { EntryView(root: $0, word: nil) }
        }
        .task(id: query) {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let text = query
            let found = await Task.detached { Search.roots(matching: text) }.value
            if text == query { results = found }
        }
        .onAppear(perform: follow)
        .onChange(of: router.root) { follow() }
    }

    private func follow() {
        guard let root = router.root else { return }
        path = [root]
        router.root = nil
    }

    private func row(_ root: Int, word: String, meaning: String) -> some View {
        NavigationLink(value: root) {
            VStack(alignment: .leading, spacing: 4) {
                Text(word).font(.title3.weight(.bold)).foregroundStyle(Color.mintAccent)
                if !meaning.isEmpty { Text(meaning).font(.subheadline).lineLimit(2).multilineTextAlignment(.leading) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .plate(18)
        }
        .buttonStyle(.plain)
        .contextMenu { Button { UIPasteboard.general.string = "\(word): \(meaning)" } label: { Label(tr("copy"), systemImage: "doc.on.doc") } }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

/// A root in all the chosen dictionaries, or in one.
struct EntryView: View {
    let root: Int
    let word: String?
    /// Goes to the page of an ayah. Without it a new page opens.
    var onOpen: ((Int) -> Void)?
    @EnvironmentObject private var router: Router
    /// "books" or "quran".
    @State private var part = "books"
    @AppStorage(Key.hiddenBooks, store: SharedStore.defaults) private var hidden = ""
    @State private var only: Book?
    @State private var texts: [Book: [String]] = [:]
    @State private var places: [Int] = []
    @State private var forms: [(form: String, ayat: [Int])] = []
    @State private var form: String?

    private var books: [Book] {
        let off = Set(hidden.split(separator: ",").map(String.init))
        return Dictionary9.books.filter { !off.contains($0.id) && !(texts[$0] ?? []).isEmpty }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text(say("\(tr("root")): \(Dictionary9.spaced(root))")).font(.subheadline).foregroundStyle(.secondary)
                Segments(items: [("books", tr("dictionary")), ("quran", places.isEmpty ? tr("inQuran") : "\(tr("inQuran")) (\(num(places.count)))")], chosen: $part)
                if part == "books" { ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip(tr("all"), on: only == nil) { only = nil }
                        ForEach(books) { book in chip(book.title, on: only == book) { only = book } }
                    }
                } }
                if part == "quran" {
                    ayat
                } else if let only {
                    title(only)
                    ForEach(Array((texts[only] ?? []).enumerated()), id: \.offset) { _, part in
                        Text(part).font(.system(size: 18)).lineSpacing(8).frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    ForEach(books) { book in
                        let parts = texts[book] ?? []
                        VStack(alignment: .leading, spacing: 8) {
                            title(book)
                            Text(parts.prefix(3).joined(separator: "\n")).font(.system(size: 16)).lineSpacing(6).lineLimit(5)
                            Button(tr("readMore")) { only = book }.font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .plate(20)
                    }
                }
            }
            .textSelection(.enabled)
            .padding(16)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .background { Backdrop() }
        .navigationTitle(word ?? Dictionary9.roots[root].root)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let root = root
            let loaded = await Task.detached {
                (Dictionary(uniqueKeysWithValues: Dictionary9.books.map { ($0, Dictionary9.entry($0, root: root)) }), Dictionary9.ayat(withRoot: root))
            }.value
            texts = loaded.0
            places = loaded.1
            forms = await Task.detached { RootForms.of(root) }.value
        }
    }

    /// All ayat with a word of this root. A tap goes to the page.
    @ViewBuilder private var ayat: some View {
        if !forms.isEmpty { FormsCard(forms: forms, chosen: $form) }
        let list = form.flatMap { one in forms.first { $0.form == one } }.map { Array(Set($0.ayat)).sorted() } ?? places
        ForEach(list, id: \.self) { id in
            let ayah = Quran.all[id - 1]
            VStack(alignment: .leading, spacing: 4) {
                Button { if let onOpen { onOpen(id) } else { router.open(ayah: id) } } label: {
                    // Selectable text would swallow the tap.
                    AyahText(text: ayah.text, marked: Highlight.root(root, ayah: id), size: 20).textSelection(.disabled).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                HStack {
                    Text(ayah.reference).font(.caption.weight(.semibold)).foregroundStyle(Color.mintAccent)
                    Spacer()
                    CopyButton(ayah.shareText)
                }
            }
            .padding(14)
            .plate(18)
        }
    }

    private func title(_ book: Book) -> some View {
        HStack {
            Text(book.title).font(.headline).foregroundStyle(Color.mintAccent)
            Spacer()
            Text("\(book.author) · \(num(book.year))").font(.caption).foregroundStyle(.secondary)
            CopyButton("\(Dictionary9.spaced(root))\n\((texts[book] ?? []).joined(separator: "\n"))\n(\(book.title) · \(book.author))")
        }
    }
    private func chip(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(.subheadline.weight(.semibold)).padding(.horizontal, 14).frame(height: 36)
                .background(on ? AnyShapeStyle(Color.mintAccent) : AnyShapeStyle(.white.opacity(0.14)), in: Capsule())
                .foregroundStyle(on ? Color.deepInk : .white)
        }
        .buttonStyle(.plain)
    }
}
