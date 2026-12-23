import CoreText
import SwiftUI
import UIKit

/// The Madinah mushaf of 1423 AH: each page has its own font of the King Fahd Complex, with the exact lines of the print.
enum Uthmani {
    struct Word {
        let ayah: Int
        /// The number of the word in its ayah. Nil for the circle with the number of the ayah.
        let index: Int?
        let glyphs: String
    }
    enum Line { case title(Int), basmala, text([Word]) }

    /// In these ayat the print writes two words as one, which the app's word list counts as two.
    private static let joined = [188: 2, 1166: 3, 1744: 7, 3918: 2]

    private static let raw: [[Substring]] = {
        var pages = [[Substring]](repeating: [], count: Quran.pageCount + 1)
        guard let url = Bundle.main.url(forResource: "lines", withExtension: "txt"),
              let content = try? String(contentsOf: url, encoding: .utf8) else { return pages }
        for line in content.utf8.split(separator: UInt8(ascii: "\n")) {
            guard let bar = line.firstIndex(of: UInt8(ascii: "|")), let page = Int(String(Substring(line[..<bar]))) else { continue }
            pages[page].append(Substring(line[line.index(after: bar)...]))
        }
        return pages
    }()

    static func lines(of page: Int) -> [Line] {
        raw[page].map { line in
            let kind = line.prefix(1), rest = line.dropFirst(2)
            if kind == "s" { return .title(Int(rest) ?? 1) }
            if kind == "b" { return .basmala }
            var words: [Word] = []
            for part in rest.split(separator: "/") {
                let f = part.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
                guard f.count == 3, let ayah = Int(f[0]), var index = Int(f[1]) else { continue }
                let halves = f[2].split(separator: "=", omittingEmptySubsequences: false)
                for glyphs in halves[0].split(separator: " ") {
                    let shift = joined[ayah].map { index > $0 ? 1 : 0 } ?? 0
                    words.append(Word(ayah: ayah, index: index + shift, glyphs: String(glyphs)))
                    index += 1
                }
                if halves.count > 1 { words.append(Word(ayah: ayah, index: nil, glyphs: String(halves[1]))) }
            }
            return .text(words)
        }
    }

    // MARK: Fonts

    private static let fonts = NSCache<NSNumber, CTFont>()

    /// The font of a page, 100 points large. Page 0 has the titles.
    static func font(_ page: Int) -> CTFont? {
        if let font = fonts.object(forKey: page as NSNumber) { return font }
        var data: Data?
        if page == 0 {
            data = Bundle.main.url(forResource: "titles", withExtension: "ttf").flatMap { try? Data(contentsOf: $0) }
        } else if let url = Bundle.main.url(forResource: String(format: "p%03d", page), withExtension: "z"),
                  let packed = try? Data(contentsOf: url) {
            data = try? (packed as NSData).decompressed(using: .zlib) as Data
        }
        guard let data, let provider = CGDataProvider(data: data as CFData), let file = CGFont(provider) else { return nil }
        let font = CTFontCreateWithGraphicsFont(file, 100, nil, nil)
        fonts.setObject(font, forKey: page as NSNumber)
        return font
    }

    private static let surahGlyphs: [UInt16] = {
        let ranges: [ClosedRange<UInt16>] = [0x5D...0x7F, 0xA1...0xAC, 0xAE...0xF1]
        return ranges.flatMap { Array($0) }.filter { $0 != 0xB7 }
    }()
    static func surahTitle(_ surah: Int) -> String { String(utf16CodeUnits: [0x5C, surahGlyphs[surah - 1]], count: 2) }
    static func juzTitle(_ juz: Int) -> String { String(utf16CodeUnits: [0xFC38, 0xFC38 + UInt16(juz)], count: 2) }
    static let basmala = "\u{21}\u{22}\u{23}"

    /// Letters in the order of reading, with the width of all of them for a size of 1.
    static func shapes(_ text: String, _ font: CTFont) -> (glyphs: [CGGlyph], widths: [CGFloat], width: CGFloat) {
        let units = Array(text.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: units.count), sizes = [CGSize](repeating: .zero, count: units.count)
        CTFontGetGlyphsForCharacters(font, units, &glyphs, units.count)
        CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, &sizes, units.count)
        let widths = sizes.map { $0.width / 100 }
        return (glyphs, widths, widths.reduce(0, +))
    }

    /// How far the ink reaches over the left end of a word, for a size of 1. Some letters lie over their neighbour.
    static func overhang(_ text: String, _ font: CTFont) -> CGFloat {
        let s = shapes(text, font)
        var boxes = [CGRect](repeating: .zero, count: s.glyphs.count)
        CTFontGetBoundingRectsForGlyphs(font, .horizontal, s.glyphs, &boxes, s.glyphs.count)
        var left = s.width, most: CGFloat = 0
        for (width, box) in zip(s.widths, boxes) {
            left -= width
            if box.width > 0 { most = max(most, -(left + box.minX / 100)) }
        }
        return most
    }

    /// The same for the right end of a word.
    static func overhangRight(_ text: String, _ font: CTFont) -> CGFloat {
        let s = shapes(text, font)
        var boxes = [CGRect](repeating: .zero, count: s.glyphs.count)
        CTFontGetBoundingRectsForGlyphs(font, .horizontal, s.glyphs, &boxes, s.glyphs.count)
        guard let box = boxes.first, let width = s.widths.first else { return 0 }
        return max(0, box.maxX / 100 - width)
    }

    /// Draws letters from the right edge to the left.
    static func draw(_ text: String, _ font: CTFont, right: CGFloat, baseline: CGFloat, size: CGFloat, color: UIColor, bold: CGFloat = 0, in context: CGContext) {
        let s = shapes(text, font)
        var x = right / size * 100
        var points: [CGPoint] = []
        for width in s.widths {
            x -= width * 100
            points.append(CGPoint(x: x, y: 0))
        }
        context.saveGState()
        context.translateBy(x: 0, y: baseline)
        context.scaleBy(x: size / 100, y: -size / 100)
        context.textMatrix = .identity
        context.setFillColor(color.cgColor)
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(bold * 100 / size)
        context.setTextDrawingMode(bold > 0 ? .fillStroke : .fill)
        CTFontDrawGlyphs(font, s.glyphs, points, s.glyphs.count, context)
        context.restoreGState()
    }
    static func drawCentered(_ text: String, middle: CGPoint, size: CGFloat, limit: CGFloat, color: UIColor, in context: CGContext) {
        guard let font = font(0) else { return }
        let width = shapes(text, font).width
        let size = min(size, limit / max(width, 0.1))
        draw(text, font, right: middle.x + width * size / 2, baseline: middle.y + size * 0.27, size: size, color: color, in: context)
    }
}

struct UthmaniColors {
    let dark: Bool
    private func pick(_ light: UInt32, _ night: UInt32) -> UIColor { UIColor(rgb(dark ? night : light)) }
    var paper: UIColor { pick(0xFCFCF9, 0x121009) }
    var ink: UIColor { pick(0x231A19, 0xECE2D0) }
    var mark: UIColor { pick(0xDCEBF0, 0x21424C) }
    var word: UIColor { pick(0xBBDDE8, 0x2E6473) }
    var circle: UIColor { pick(0xE4DFDC, 0x332B24) }
    var rule: UIColor { pick(0x5B5352, 0x7D6B58) }
    var picture: String { dark ? "-dark" : "" }
}

/// The lines of a page. With a scale over 1 the words flow into new lines and the page scrolls.
final class UthmaniText: UIView {
    struct Place { let rect: CGRect; let word: Uthmani.Word; let baseline: CGFloat; let size: CGFloat }
    /// Room at both sides, into which letters may reach.
    static let side: CGFloat = 8
    private(set) var places: [Place] = []
    private var ornaments: [(Uthmani.Line, CGRect)] = []
    private var key = ""
    var page = 1
    var colors = UthmaniColors(dark: false)
    var selected: Selection?
    var hiddenAyat = false
    var shown: Set<Int> = []
    var marks: [Int: Int] = [:]
    var onTap: ((Selection) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(hold))
        hold.minimumPressDuration = 0.35
        addGestureRecognizer(hold)
    }
    required init?(coder: NSCoder) { nil }

    /// Places all words, and returns the height that they need.
    func arrange(box: CGSize, scale: CGFloat) -> CGFloat {
        let next = "\(page)-\(Int(box.width))-\(Int(box.height))-\(scale)"
        if next == key { return max(box.height, (places.map(\.rect.maxY).max() ?? 0) + 8) }
        key = next
        places = []
        ornaments = []
        guard let font = Uthmani.font(page), box.width > 40, box.height > 40 else { return box.height }
        let lines = Uthmani.lines(of: page), full = page > 2
        let fit = min(box.width / (full ? 15.6 : 12.4), box.height / (full ? 15 : 8) / 1.45), size = fit * scale
        let ascent = CTFontGetAscent(font) / 100, descent = CTFontGetDescent(font) / 100
        func baseline(_ top: CGFloat, _ height: CGFloat) -> CGFloat { top + height / 2 + (ascent - descent) / 2 * size }

        func place(_ words: [(Uthmani.Word, CGFloat)], top: CGFloat, height: CGFloat, justified: Bool) {
            let width = words.reduce(0) { $0 + $1.1 } * size
            // The ink of the last word has to stay on the page
            let over = words.last.map { max(0, Uthmani.overhang($0.0.glyphs, font) * size - Self.side) } ?? 0
            let start = words.first.map { Uthmani.overhangRight($0.0.glyphs, font) * size } ?? 0
            let gap = justified && words.count > 1 ? (box.width - start - over - width) / CGFloat(words.count - 1) : 0
            var x = justified ? box.width - start : (box.width + width + over) / 2
            for (word, w) in words {
                let rect = CGRect(x: x - w * size, y: top, width: w * size, height: height)
                places.append(Place(rect: rect, word: word, baseline: baseline(top, height), size: size))
                x = rect.minX - gap
            }
        }
        func measured(_ words: [Uthmani.Word]) -> [(Uthmani.Word, CGFloat)] { words.map { ($0, Uthmani.shapes($0.glyphs, font).width) } }

        if scale <= 1 {
            let slot = full ? box.height / 15 : min(box.height / 8, size * 2.5)
            var top = full ? 0 : (box.height - slot * CGFloat(lines.count)) / 2
            for line in lines {
                if case .text(let words) = line {
                    let list = measured(words)
                    place(list, top: top, height: slot, justified: full && list.reduce(0) { $0 + $1.1 } > 12.6)
                } else {
                    ornaments.append((line, CGRect(x: 0, y: top, width: box.width, height: slot)))
                }
                top += slot
            }
            return box.height
        }
        let slot = size * 1.95
        var top: CGFloat = 4, waiting: [(Uthmani.Word, CGFloat)] = [], width: CGFloat = 0
        func flush(last: Bool) {
            guard !waiting.isEmpty else { return }
            place(waiting, top: top, height: slot, justified: !last)
            top += slot
            waiting = []
            width = 0
        }
        for line in lines {
            guard case .text(let words) = line else {
                flush(last: true)
                let height = max(box.width * 0.13, slot * 0.7)
                ornaments.append((line, CGRect(x: 0, y: top, width: box.width, height: height)))
                top += height
                continue
            }
            for item in measured(words) {
                if (width + item.1 + Uthmani.overhang(item.0.glyphs, font)) * size > box.width + Self.side { flush(last: false) }
                waiting.append(item)
                width += item.1
            }
        }
        flush(last: true)
        return max(box.height, top + 8)
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext(), let font = Uthmani.font(page) else { return }
        context.translateBy(x: Self.side, y: 0)
        for (line, box) in ornaments {
            if case .title(let surah) = line {
                let height = min(box.height - 2, box.width * 40 / 369), width = height * 369 / 40
                let frame = CGRect(x: box.midX - width / 2, y: box.midY - height / 2, width: width, height: height)
                UIImage(named: "uthmani-band" + colors.picture)?.draw(in: frame)
                Uthmani.drawCentered(Uthmani.surahTitle(surah), middle: CGPoint(x: box.midX, y: box.midY), size: height * 0.66,
                                     limit: width * 0.5, color: colors.ink, in: context)
            } else {
                Uthmani.drawCentered(Uthmani.basmala, middle: CGPoint(x: box.midX, y: box.midY), size: min(box.height * 0.68, box.width / 11),
                                     limit: box.width * 0.72, color: colors.ink, in: context)
            }
        }
        func covered(_ ayah: Int) -> Bool { hiddenAyat && !shown.contains(ayah) }
        // First what lies under the letters, because letters reach over their neighbours
        for place in places {
            let isOn = selected?.ayah == place.word.ayah, height = min(place.rect.height, place.size * 1.6)
            let band = CGRect(x: place.rect.minX - 1.5, y: place.rect.midY - height / 2, width: place.rect.width + 3, height: height)
            if let color = marks[place.word.ayah], !covered(place.word.ayah) {
                UIColor(rgb(NoteStore.colors[min(color, 3)])).withAlphaComponent(colors.dark ? 0.26 : 0.42).setFill()
                context.fill(band)
            }
            if isOn || covered(place.word.ayah) {
                (isOn && place.word.index != nil && place.word.index == selected?.word ? colors.word : colors.mark).setFill()
                context.fill(band)
            }
            if place.word.index == nil {
                let side = place.rect.width
                colors.circle.setFill()
                context.fillEllipse(in: CGRect(x: place.rect.minX + side * 0.1, y: place.baseline - place.size * 0.62, width: side * 0.8, height: place.size * 0.78))
            }
        }
        for place in places where !covered(place.word.ayah) || place.word.index == nil {
            Uthmani.draw(place.word.glyphs, font, right: place.rect.maxX, baseline: place.baseline, size: place.size, color: colors.ink, bold: 0.22, in: context)
        }
    }

    @objc private func tap(_ gesture: UITapGestureRecognizer) { find(gesture, long: false) }
    @objc private func hold(_ gesture: UILongPressGestureRecognizer) { if gesture.state == .began { find(gesture, long: true) } }
    private func find(_ gesture: UIGestureRecognizer, long: Bool) {
        var point = gesture.location(in: self)
        point.x -= Self.side
        guard let place = places.first(where: { $0.rect.insetBy(dx: -2, dy: 0).contains(point) }) else { return }
        onTap?(Selection(ayah: place.word.ayah, word: place.word.index, long: long, low: gesture.isLow))
    }

    /// Where an ayah starts, to scroll to it.
    func top(of ayah: Int) -> CGFloat? { places.first { $0.word.ayah == ayah }?.rect.minY }
}

struct UthmaniBody: UIViewRepresentable {
    let page: Int
    let box: CGSize
    let colors: UthmaniColors
    let scale: CGFloat
    let selected: Selection?
    let hidden: Bool
    let shown: Set<Int>
    let marks: [Int: Int]
    let onTap: (Selection) -> Void

    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.backgroundColor = .clear
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsHorizontalScrollIndicator = false
        scroll.addSubview(UthmaniText())
        return scroll
    }
    func updateUIView(_ scroll: UIScrollView, context: Context) {
        guard let text = scroll.subviews.first(where: { $0 is UthmaniText }) as? UthmaniText else { return }
        text.page = page
        text.colors = colors
        text.hiddenAyat = hidden
        text.shown = shown
        text.marks = marks
        text.onTap = onTap
        let moved = text.selected?.ayah != selected?.ayah
        text.selected = selected
        let height = text.arrange(box: box, scale: scale)
        let width = box.width + 2 * UthmaniText.side
        text.frame = CGRect(x: 0, y: 0, width: width, height: height)
        scroll.clipsToBounds = scale > 1
        scroll.isScrollEnabled = scale > 1
        scroll.contentSize = CGSize(width: width, height: height)
        text.setNeedsDisplay()
        if scale > 1, moved, let ayah = selected?.ayah, let top = text.top(of: ayah) {
            scroll.setContentOffset(CGPoint(x: 0, y: min(max(0, top - box.height * 0.2), max(0, height - box.height))), animated: true)
        }
    }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIScrollView, context: Context) -> CGSize? {
        CGSize(width: box.width + 2 * UthmaniText.side, height: box.height)
    }
}

/// A line of the titles' font, for the head of the page.
private struct TitleText: View {
    let text: String
    let color: UIColor
    let size: CGFloat
    var body: some View {
        Canvas { context, box in
            context.withCGContext { cg in
                Uthmani.drawCentered(text, middle: CGPoint(x: box.width / 2, y: box.height / 2), size: size, limit: box.width, color: color, in: cg)
            }
        }
    }
}

/// The page with the head and foot of the print.
struct UthmaniPage: View {
    let page: Int
    let dark: Bool
    var scale: CGFloat = 1
    var selected: Selection?
    var hidden = false
    var shown: Set<Int> = []
    var marks: [Int: Int] = [:]
    var ribbon = false
    var onTap: (Selection) -> Void = { _ in }

    var body: some View {
        GeometryReader { geo in
            let colors = UthmaniColors(dark: dark)
            let width = min(geo.size.width, geo.size.height / 1.55), z = width / 393, strip = 38 * z
            let height = min(geo.size.height, width * 2.02)
            let first = Quran.all[Quran.pageStarts[page - 1] - 1]
            let odd = page % 2 == 1
            let box = CGSize(width: width - 26 * z, height: height - 2 * strip - 9 * z)
            ZStack(alignment: .topLeading) {
                Image("uthmani-head" + colors.picture).resizable().frame(width: width, height: strip)
                TitleText(text: Uthmani.surahTitle(first.surah), color: colors.ink, size: 19 * z)
                    .frame(width: 92 * z, height: 30 * z).offset(x: 32 * z, y: 2 * z)
                TitleText(text: Uthmani.juzTitle(Quran.juz(of: first.id)), color: colors.ink, size: 21 * z)
                    .frame(width: 108 * z, height: 30 * z).offset(x: 241 * z, y: 2 * z)
                Rectangle().fill(Color(uiColor: colors.rule)).frame(width: 1.5, height: height - 2 * strip + 4 * z)
                    .offset(x: odd ? width - 2.5 : 1, y: strip - 2 * z)
                UthmaniBody(page: page, box: box, colors: colors, scale: scale, selected: selected, hidden: hidden, shown: shown, marks: marks, onTap: onTap)
                    .frame(width: box.width + 2 * UthmaniText.side, height: box.height)
                    .offset(x: (odd ? 8 : 18) * z - UthmaniText.side, y: strip + 5 * z)
                Image("uthmani-foot" + colors.picture).resizable().frame(width: width, height: strip).offset(y: height - strip)
                Text(arabicDigits(page)).font(.system(size: 16 * z, weight: .bold)).foregroundStyle(Color(uiColor: colors.ink))
                    .frame(width: 50 * z, height: 26 * z).offset(x: 171.5 * z, y: height - 32 * z)
                if ribbon { Ribbon().frame(width: 9 * z, height: 60 * z) }
            }
            .frame(width: width, height: height, alignment: .topLeading)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .environment(\.layoutDirection, .leftToRight)
        .background(Color(uiColor: UthmaniColors(dark: dark).paper))
    }
}

extension Color {
    static let softRed = Color(red: 0.93, green: 0.45, blue: 0.47)
}

/// The soft red ribbon that marks the reader's place.
struct Ribbon: View {
    private struct Tail: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in
                p.addLines([CGPoint(x: 0, y: 0), CGPoint(x: r.maxX, y: 0), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: 0, y: r.maxY - r.width * 1.4)])
                p.closeSubpath()
            }
        }
    }
    var body: some View {
        Tail().fill(Color.softRed.opacity(0.88))
            .overlay(Tail().stroke(.white.opacity(0.55), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.25), radius: 2, x: 1, y: 2)
            .accessibilityLabel(tr("place"))
    }
}
