import Foundation

struct Ayah: Hashable, Identifiable {
    /// 1 to 6236, in the order of the mushaf.
    let id: Int
    let surah: Int
    let number: Int
    /// Letters without the vowel marks, used to choose ayat that fit a widget whole.
    let letters: Int
    let text: String

    var surahTitle: String { "سورة \(Quran.surahNames[surah - 1])" }
    var reference: String { "\(surahTitle) · \(arabicDigits(number))" }
    var shareText: String { "\(text)\n\(reference)" }
}

struct SurahInfo {
    let latin: String
    let isMeccan: Bool
    let count: Int
    let firstAyah: Int
}

/// A word of the Quran with the short meaning of its root by Ibn Faris.
struct QuranWord: Hashable {
    let text: String
    let root: Int
    let meaning: String
    let surah: Int
    let ayah: Int
}

func arabicDigits(_ value: Int) -> String {
    String(value).map { digit in digit.wholeNumberValue.map { String("٠١٢٣٤٥٦٧٨٩".map { $0 }[$0]) } ?? String(digit) }.joined()
}

/// Always gives the same order, so the app and the widget agree without sharing data.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum Quran {
    static let pageCount = 604
    static let surahNames: [String] = lines(of: "surahs")

    static let surahs: [SurahInfo] = {
        var first = 1
        return lines(of: "surahinfo").map { line in
            let f = fields(line)
            let count = Int(f[2]) ?? 0
            defer { first += count }
            return SurahInfo(latin: f[0], isMeccan: f[1] == "1", count: count, firstAyah: first)
        }
    }()

    static let all: [Ayah] = lines(of: "quran").enumerated().compactMap { index, line in
        let f = fields(line)
        guard f.count == 4, let surah = Int(f[0]), let number = Int(f[1]), let letters = Int(f[2]) else { return nil }
        return Ayah(id: index + 1, surah: surah, number: number, letters: letters, text: f[3])
    }

    static let words: [QuranWord] = lines(of: "words").compactMap { line in
        let f = fields(line)
        guard f.count == 5, let root = Int(f[1]), let surah = Int(f[3]), let ayah = Int(f[4]) else { return nil }
        return QuranWord(text: f[0], root: root, meaning: f[2], surah: surah, ayah: ayah)
    }

    // The pages and the ajza of the Madinah mushaf, by their first ayah
    private static let starts: [[Int]] = lines(of: "pages").map { $0.split(separator: " ").compactMap { Int($0) } }
    static var pageStarts: [Int] { starts[0] }
    static var juzStarts: [Int] { starts[1] }

    static func page(of ayah: Int) -> Int { index(of: ayah, in: pageStarts) }
    static func juz(of ayah: Int) -> Int { index(of: ayah, in: juzStarts) }
    static func ayat(onPage page: Int) -> ArraySlice<Ayah> {
        let first = pageStarts[page - 1]
        let end = page < pageCount ? pageStarts[page] : all.count + 1
        return all[(first - 1)..<(end - 1)]
    }
    static func ayah(surah: Int, number: Int) -> Ayah? {
        guard surahs.indices.contains(surah - 1), (1...surahs[surah - 1].count).contains(number) else { return nil }
        return all[surahs[surah - 1].firstAyah + number - 2]
    }
    private static func index(of ayah: Int, in list: [Int]) -> Int {
        var low = 0, high = list.count
        while low < high {
            let middle = (low + high) / 2
            if list[middle] <= ayah { low = middle + 1 } else { high = middle }
        }
        return max(low, 1)
    }

    /// All ayat of at most `limit` letters, in a fixed random order.
    static func shuffled(limit: Int = .max) -> [Ayah] {
        var generator = SeededGenerator(state: 114)
        return all.filter { $0.letters <= limit }.shuffled(using: &generator)
    }
    static func shuffledWords(limit: Int = .max) -> [QuranWord] {
        var generator = SeededGenerator(state: 29)
        return words.filter { $0.meaning.count <= limit }.shuffled(using: &generator)
    }

    /// Reads single ayat out of the file, because a widget may only use 30 MB and all ayat together take most of that.
    /// Gives the same ayat as `pick(shuffled(limit:))`.
    static func light(limit: Int) -> (Int) -> Ayah {
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "txt"),
              let file = try? Data(contentsOf: url, options: .mappedIfSafe) else { return { _ in all[0] } }
        var rows: [(id: Int32, start: Int32, end: Int32)] = []
        file.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            var start = 0, id: Int32 = 0
            while start < bytes.count {
                var i = start, bars = 0, letters = 0
                while bars < 3, i < bytes.count {
                    if bytes[i] == UInt8(ascii: "|") { bars += 1 } else if bars == 2 { letters = letters * 10 + Int(bytes[i]) - 48 }
                    i += 1
                }
                while i < bytes.count, bytes[i] != 10 { i += 1 }
                id += 1
                if letters <= limit { rows.append((id, Int32(start), Int32(i))) }
                start = i + 1
            }
        }
        var generator = SeededGenerator(state: 114)
        rows.shuffle(using: &generator)
        return { slot in
            let row = pick(rows, slot: slot)
            let f = fields(String(decoding: file[Int(row.start)..<Int(row.end)], as: UTF8.self))
            return Ayah(id: Int(row.id), surah: Int(f[0]) ?? 1, number: Int(f[1]) ?? 1, letters: Int(f[2]) ?? 0, text: f[3])
        }
    }

    /// Counts periods of `minutes` in local time, so that a daily ayah changes at midnight.
    static func slot(at date: Date, minutes: Int) -> Int {
        let local = date.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: date))
        return Int((local / Double(minutes * 60)).rounded(.down))
    }
    static func start(of slot: Int, minutes: Int) -> Date {
        let local = Date(timeIntervalSince1970: Double(slot) * Double(minutes * 60))
        return local.addingTimeInterval(-Double(TimeZone.current.secondsFromGMT(for: local)))
    }
    static func pick<T>(_ list: [T], slot: Int) -> T {
        let index = slot % list.count
        return list[index < 0 ? index + list.count : index]
    }

    // Splitting by bytes is many times faster than by letters
    static func lines(of file: String) -> [String] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "txt"),
              let content = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return content.utf8.split(separator: UInt8(ascii: "\n")).map { String(Substring($0)) }
    }
    static func fields(_ line: String) -> [String] {
        line.utf8.split(separator: UInt8(ascii: "|"), omittingEmptySubsequences: false).map { String(Substring($0)) }
    }
}
