import SwiftUI

/// Shows the words that one searched for in green.
enum Highlight {
    /// Whole words of an ayah. With no query, or none found, the text stays as it is.
    static func ayah(_ text: String, _ query: String) -> AttributedString {
        let words = Search.plain(query).split(separator: " ").map(String.init)
        guard words.joined().count > 1 else { return AttributedString(text) }
        return mark(text) { token in
            let short = Search.plain(token), long = Search.plain(token, longAlef: true)
            return words.contains { short.contains($0) || long.contains($0) }
        }
    }
    /// The words of an ayah that come from a root.
    static func root(_ root: Int, ayah id: Int) -> AttributedString {
        var index = -1
        return mark(Quran.all[id - 1].text) { token in
            guard isWord(Substring(token)) else { return false }
            index += 1
            return Dictionary9.root(ofWord: index, ayah: id) == root
        }
    }
    /// Meanings, hadiths and duas.
    static func text(_ text: String, _ query: String) -> AttributedString {
        let words = Meanings.plain(query).split(separator: " ").map(String.init)
        guard words.joined().count > 1 else { return AttributedString(text) }
        return mark(text) { token in
            let plain = Meanings.plain(token)
            return words.contains { plain.contains($0) }
        }
    }
    /// Goes through the words and leaves spaces and lines as they are.
    private static func mark(_ text: String, _ hit: (String) -> Bool) -> AttributedString {
        var out = AttributedString(), word = "", gap = ""
        func close() {
            guard !word.isEmpty else { return }
            var piece = AttributedString(word)
            if hit(word) { piece.foregroundColor = .mintAccent }
            out += piece
            word = ""
        }
        for c in text {
            if c.isWhitespace { close(); gap.append(c) } else {
                if !gap.isEmpty { out += AttributedString(gap); gap = "" }
                word.append(c)
            }
        }
        close()
        return out + AttributedString(gap)
    }
}
