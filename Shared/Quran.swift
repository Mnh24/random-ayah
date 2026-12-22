import Foundation

struct Ayah: Hashable {
    let surah: Int
    let number: Int
    /// Letters without the vowel marks, used to choose ayat that fit a widget whole.
    let letters: Int
    let text: String

    /// The surah's name in Arabic.
    var surahTitle: String { "سورة \(Quran.surahNames[surah - 1])" }
    var numberInArabic: String {
        let digits = Array("٠١٢٣٤٥٦٧٨٩")
        return String(String(number).compactMap { $0.wholeNumberValue }.map { digits[$0] })
    }
    var reference: String { "\(surahTitle) · \(numberInArabic)" }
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
    static let interval: TimeInterval = 600   // a new ayah every 10 minutes

    static let surahNames: [String] = lines(of: "surahs")

    static let all: [Ayah] = lines(of: "quran").compactMap { line in
        let parts = line.split(separator: "|", maxSplits: 3)
        guard parts.count == 4, let surah = Int(parts[0]), let number = Int(parts[1]),
              let letters = Int(parts[2]) else { return nil }
        return Ayah(surah: surah, number: number, letters: letters, text: String(parts[3]))
    }

    /// All ayat of at most `limit` letters, in a fixed random order.
    static func shuffled(limit: Int = .max) -> [Ayah] {
        var generator = SeededGenerator(state: 114)
        return all.filter { $0.letters <= limit }.shuffled(using: &generator)
    }

    static func slot(at date: Date) -> Int {
        Int((date.timeIntervalSince1970 / interval).rounded(.down))
    }

    static func ayah(in list: [Ayah], slot: Int) -> Ayah {
        guard !list.isEmpty else { return Ayah(surah: 1, number: 1, letters: 0, text: "") }
        let index = slot % list.count
        return list[index < 0 ? index + list.count : index]
    }

    private static func lines(of file: String) -> [String] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "txt"),
              let content = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return content.split(separator: "\n").map(String.init)
    }
}
