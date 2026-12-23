import SwiftUI
import UIKit

enum PageStyle: String, CaseIterable, Identifiable {
    case uthmani, royal, garden, lapis, rose, night
    // The same styles in the dark. They are chosen by the app and not shown in the list.
    case royalDark = "royal-dark", gardenDark = "garden-dark", lapisDark = "lapis-dark", roseDark = "rose-dark"
    static let allCases: [PageStyle] = [.uthmani, .royal, .garden, .lapis, .rose, .night]
    var id: String { rawValue }
    var title: String { tr(rawValue) }
    var isRoyal: Bool { self == .royal || self == .royalDark }

    /// Paper, ink, ground of the frame, gold, accent, mark
    private var colors: (UInt32, UInt32, UInt32, UInt32, UInt32, UInt32) {
        switch self {
        case .uthmani, .royal: return (0xFBF0D6, 0x1C160C, 0x123C8C, 0xC8932F, 0x123C8C, 0xF4D58A)
        case .garden: return (0xFFFBF1, 0x1D1A14, 0x0F6F68, 0xA78335, 0x0F6F68, 0xC6E8DD)
        case .lapis: return (0xFFFDF6, 0x171A22, 0x1F4B86, 0xA9852F, 0x1F4B86, 0xCFE0F7)
        case .rose: return (0xFFF8F3, 0x2A1A19, 0xE9B9B6, 0xC49A4A, 0xA5485A, 0xF6D5D3)
        case .night: return (0x0E1A1F, 0xF3EAD6, 0x12343B, 0xB8923F, 0xDCB75E, 0x2A4A50)
        case .royalDark: return (0x120F0A, 0xEFE4C8, 0x0B2350, 0xB48A36, 0xE0B659, 0x4A3A18)
        case .gardenDark: return (0x0C1513, 0xECE3D0, 0x0B3D39, 0x86692C, 0x7FD0BF, 0x1E4A42)
        case .lapisDark: return (0x0B111C, 0xE6E8EE, 0x14305C, 0x86692C, 0x8FB8EE, 0x23406B)
        case .roseDark: return (0x191012, 0xF1E2DC, 0x5A2F38, 0x94703A, 0xEDA3AC, 0x57303A)
        }
    }
    func shown(dark: Bool) -> PageStyle {
        guard dark else { return self }
        switch self {
        case .royal: return .royalDark
        case .garden: return .gardenDark
        case .lapis: return .lapisDark
        case .rose: return .roseDark
        default: return self
        }
    }
    func pagePaper(dark: Bool) -> UIColor { self == .uthmani ? UthmaniColors(dark: dark).paper : shown(dark: dark).paper }
    func pageAccent(dark: Bool) -> UIColor {
        self == .uthmani ? (dark ? UIColor(rgb(0xD8C3A0)) : UIColor(rgb(0x7A5230))) : shown(dark: dark).accent
    }
    var paper: UIColor { UIColor(rgb(colors.0)) }
    var ink: UIColor { UIColor(rgb(colors.1)) }
    var ground: UIColor { UIColor(rgb(colors.2)) }
    var gold: UIColor { UIColor(rgb(colors.3)) }
    var accent: UIColor { UIColor(rgb(colors.4)) }
    var mark: UIColor { UIColor(rgb(colors.5)) }
}

// MARK: - The decorated frame

enum FramePainter {
    private static let cache = NSCache<NSString, UIImage>()

    static func band(_ size: CGSize, wide: Bool) -> CGFloat { (size.width * (wide ? 0.115 : 0.062)).rounded() }
    /// From the edge of the page to the text.
    static func inset(_ size: CGSize, wide: Bool) -> CGFloat { band(size, wide: wide) + 13 }

    static func image(_ style: PageStyle, size: CGSize, wide: Bool) -> UIImage? {
        guard size.width > 60, size.height > 60 else { return nil }
        let key = "\(style.rawValue)-\(Int(size.width))-\(Int(size.height))-\(wide)" as NSString
        if let image = cache.object(forKey: key) { return image }
        let image = UIGraphicsImageRenderer(size: size).image { paint(style, size, wide, $0.cgContext) }
        cache.setObject(image, forKey: key)
        return image
    }

    private static func paint(_ style: PageStyle, _ size: CGSize, _ wide: Bool, _ context: CGContext) {
        guard let tile = UIImage(named: "\(style.rawValue)-strip"), let corner = UIImage(named: "\(style.rawValue)-corner") else { return }
        let b = band(size, wide: wide), m: CGFloat = 4, w = size.width, h = size.height
        let royal = style.isRoyal

        func strip(_ x: CGFloat, _ y: CGFloat, _ length: CGFloat, turned: Bool) {
            context.saveGState()
            context.translateBy(x: x, y: y)
            if turned { context.rotate(by: .pi / 2) }
            let count = max(1, (length / (b * tile.size.width / tile.size.height)).rounded())
            let step = length / count
            for i in 0..<Int(count) { tile.draw(in: CGRect(x: CGFloat(i) * step, y: 0, width: step + 0.3, height: b)) }
            context.restoreGState()
        }
        strip(m + b, m, w - 2 * (m + b), turned: false)
        strip(m + b, h - m - b, w - 2 * (m + b), turned: false)
        strip(m + b, m + b, h - 2 * (m + b), turned: true)
        strip(w - m, m + b, h - 2 * (m + b), turned: true)

        style.ground.setFill()
        let corners = [CGPoint(x: m, y: m), CGPoint(x: w - m - b, y: m), CGPoint(x: m, y: h - m - b), CGPoint(x: w - m - b, y: h - m - b)]
        corners.forEach { context.fill(CGRect(origin: $0, size: CGSize(width: b, height: b))) }

        let outer = CGRect(x: m, y: m, width: w - 2 * m, height: h - 2 * m), inner = outer.insetBy(dx: b, dy: b)
        for rect in [outer, inner] {
            context.setStrokeColor((royal ? UIColor(red: 0.54, green: 0.36, blue: 0.09, alpha: 1) : style.gold).cgColor)
            context.setLineWidth(royal ? 3 : 1.6)
            context.stroke(rect)
            if royal {
                context.saveGState()
                context.setStrokeColor(UIColor(red: 0.97, green: 0.86, blue: 0.57, alpha: 1).cgColor)
                context.setLineWidth(1.6)
                context.setLineCap(.round)
                context.setLineDash(phase: 0, lengths: [0.1, 3.2])
                context.stroke(rect)
                context.restoreGState()
            }
        }
        if !royal {
            context.setStrokeColor(style.accent.cgColor)
            context.setLineWidth(0.6)
            context.stroke(inner.insetBy(dx: 3, dy: 3))
        }
        for point in corners {
            let side = b * (royal ? 1.34 : 1.12)
            corner.draw(in: CGRect(x: point.x + (b - side) / 2, y: point.y + (b - side) / 2, width: side, height: side))
        }
        if royal, let almond = UIImage(named: "\(style.rawValue)-almond") {
            let aw = b * 1.3, ah = b * 0.9
            almond.draw(in: CGRect(x: (w - aw) / 2, y: m + (b - ah) / 2, width: aw, height: ah))
            almond.draw(in: CGRect(x: (w - aw) / 2, y: h - m - b + (b - ah) / 2, width: aw, height: ah))
        }
    }

    /// The decorated title of a surah.
    static func title(_ surah: Int, style: PageStyle, width: CGFloat) -> UIImage {
        let size = CGSize(width: width, height: width * 42 / 305)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIImage(named: "\(style.rawValue)-band")?.draw(in: CGRect(origin: .zero, size: size))
            let text = NSAttributedString(string: "سورة \(Quran.surahNames[surah - 1])", attributes: [
                .font: UIFont.systemFont(ofSize: size.height * 0.4, weight: .bold), .foregroundColor: style.accent])
            let box = text.size()
            text.draw(at: CGPoint(x: (size.width - box.width) / 2, y: (size.height - box.height) / 2))
        }
    }

    /// The star with the number of an ayah.
    static func star(_ number: Int, style: PageStyle, side: CGFloat) -> UIImage {
        let key = "star-\(style.rawValue)-\(number)-\(Int(side * 10))" as NSString
        if let image = cache.object(forKey: key) { return image }
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
            let c = side / 2, path = UIBezierPath()
            for i in 0..<16 {
                let r = side * (i % 2 == 0 ? 0.48 : 0.365), a = CGFloat(i) * .pi / 8
                let point = CGPoint(x: c + cos(a) * r, y: c + sin(a) * r)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.close()
            style.ground.setFill()
            path.fill()
            let circle = UIBezierPath(arcCenter: CGPoint(x: c, y: c), radius: side * 0.31, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            style.paper.setFill()
            circle.fill()
            style.gold.setStroke()
            circle.lineWidth = side * 0.03
            circle.stroke()
            let size = side * (number > 99 ? 0.25 : number > 9 ? 0.31 : 0.37)
            let text = NSAttributedString(string: arabicDigits(number), attributes: [
                .font: UIFont.systemFont(ofSize: size, weight: .bold), .foregroundColor: style.accent])
            let box = text.size()
            text.draw(at: CGPoint(x: c - box.width / 2, y: c - box.height / 2))
        }
        cache.setObject(image, forKey: key)
        return image
    }
}

// MARK: - The text of a page

extension NSAttributedString.Key {
    static let ayahID = NSAttributedString.Key("ayahID")
    static let wordIndex = NSAttributedString.Key("wordIndex")
}

extension UIColor {
    var brightness: CGFloat {
        var white: CGFloat = 0, alpha: CGFloat = 0
        return getWhite(&white, alpha: &alpha) ? white : 0
    }
}

struct Selection: Equatable, Identifiable {
    let ayah: Int
    let word: Int?
    /// Pressed long, for the word.
    var long = false
    /// In the lower part of the screen, so that a bar at the bottom would cover it.
    var low = false
    var id: Int { ayah * 1000 + (word ?? 999) }
}

extension UIGestureRecognizer {
    /// In the lower part of the window.
    var isLow: Bool {
        guard let window = view?.window else { return false }
        return location(in: window).y > window.bounds.height * 0.62
    }
}

func isWord(_ token: Substring) -> Bool {
    token.unicodeScalars.contains { (0x621...0x63A).contains($0.value) || (0x641...0x64A).contains($0.value) || $0.value == 0x671 }
}

enum PageLayout {
    private static var sizes: [String: CGFloat] = [:]

    /// The largest letters with which the whole page fits.
    static func fontSize(page: Int, box: CGSize) -> CGFloat {
        let key = "\(page)-\(Int(box.width))-\(Int(box.height))"
        if let size = sizes[key] { return size }
        var low: CGFloat = 9, high: CGFloat = page <= 2 ? 27 : 34
        for _ in 0..<8 {
            let middle = (low + high) / 2
            if height(text(page: page, size: middle, width: box.width, style: .garden, measuring: true), width: box.width) <= box.height {
                low = middle
            } else {
                high = middle
            }
        }
        sizes[key] = low
        return low
    }

    static func height(_ text: NSAttributedString, width: CGFloat) -> CGFloat {
        let storage = NSTextStorage(attributedString: text), manager = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        return manager.usedRect(for: container).height
    }

    static func text(page: Int, size: CGFloat, width: CGFloat, style: PageStyle, measuring: Bool = false,
                     selected: Selection? = nil, hidden: Bool = false, shown: Set<Int> = [], marks: [Int: Int] = [:], tajweed: Bool = false) -> NSAttributedString {
        let night = style.ink.brightness > 0.5
        let result = NSMutableAttributedString()
        let font = UIFont(name: "AmiriQuran-Regular", size: size) ?? .systemFont(ofSize: size)
        func paragraph(_ alignment: NSTextAlignment) -> NSMutableParagraphStyle {
            let p = NSMutableParagraphStyle()
            p.alignment = alignment
            p.baseWritingDirection = .rightToLeft
            p.minimumLineHeight = size * 2.02
            p.maximumLineHeight = size * 2.02
            return p
        }
        let body = paragraph(page <= 2 ? .center : .justified), centered = paragraph(.center)
        let titleParagraph = NSMutableParagraphStyle()
        titleParagraph.alignment = .center
        titleParagraph.paragraphSpacing = 2
        titleParagraph.paragraphSpacingBefore = 4

        /// The words stand in the text as in the ayah, with one space between them.
        func color(_ id: Int, from: Int) {
            for (range, rule) in Tajweed.marks(id) where from + range.upperBound <= result.length {
                result.addAttribute(.foregroundColor, value: Tajweed.color(rule, dark: night), range: NSRange(location: from + range.location, length: range.length))
            }
        }

        for ayah in Quran.ayat(onPage: page) {
            if ayah.number == 1 {
                if result.length > 0 { result.append(NSAttributedString(string: "\n", attributes: [.font: font, .paragraphStyle: body])) }
                let title = NSTextAttachment()
                title.bounds = CGRect(x: 0, y: 0, width: width, height: width * 42 / 305)
                title.image = measuring ? UIImage() : FramePainter.title(ayah.surah, style: style, width: width)
                let line = NSMutableAttributedString(attachment: title)
                line.append(NSAttributedString(string: "\n"))
                line.addAttribute(.paragraphStyle, value: titleParagraph, range: NSRange(location: 0, length: line.length))
                result.append(line)
                if ayah.surah != 1 && ayah.surah != 9 {
                    let from = result.length
                    result.append(NSAttributedString(string: Quran.all[0].text + "\n", attributes: [
                        .font: font, .foregroundColor: style.ink, .paragraphStyle: centered]))
                    if tajweed { color(1, from: from) }
                }
            }
            let covered = hidden && !shown.contains(ayah.id)
            let start = result.length
            var word = 0
            for token in ayah.text.split(separator: " ") {
                var attributes: [NSAttributedString.Key: Any] = [
                    .font: font, .paragraphStyle: body, .foregroundColor: covered ? UIColor.clear : style.ink]
                if isWord(token) {
                    attributes[.wordIndex] = word
                    word += 1
                }
                result.append(NSAttributedString(string: String(token), attributes: attributes))
                result.append(NSAttributedString(string: " ", attributes: [.font: font, .paragraphStyle: body]))
            }
            if tajweed && !covered { color(ayah.id, from: start) }
            let star = NSTextAttachment(), side = size * 1.42
            star.bounds = CGRect(x: 0, y: -size * 0.34, width: side, height: side)
            star.image = measuring ? UIImage() : FramePainter.star(ayah.number, style: style, side: side)
            let mark = NSMutableAttributedString(attachment: star)
            mark.append(NSAttributedString(string: " "))
            mark.addAttributes([.paragraphStyle: body, .font: font], range: NSRange(location: 0, length: mark.length))
            result.append(mark)
            let range = NSRange(location: start, length: result.length - start)
            result.addAttribute(.ayahID, value: ayah.id, range: range)
            if let color = marks[ayah.id], !covered { result.addAttribute(.backgroundColor, value: UIColor(rgb(NoteStore.colors[min(color, 3)])).withAlphaComponent(0.38), range: range) }
            if covered {
                result.addAttribute(.backgroundColor, value: style.mark.withAlphaComponent(0.55), range: range)
            } else if selected?.ayah == ayah.id {
                result.addAttribute(.backgroundColor, value: style.mark.withAlphaComponent(0.45), range: range)
                result.enumerateAttribute(.wordIndex, in: range) { value, part, _ in
                    if let value = value as? Int, value == selected?.word {
                        result.addAttribute(.backgroundColor, value: style.mark, range: part)
                    }
                }
            }
        }
        return result
    }
}

struct PageText: UIViewRepresentable {
    let page: Int
    let box: CGSize
    let style: PageStyle
    let selected: Selection?
    let hidden: Bool
    let shown: Set<Int>
    var marks: [Int: Int] = [:]
    var scale: CGFloat = 1
    @AppStorage(Key.tajweed) var tajweed = false
    let onTap: (Selection) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView(usingTextLayoutManager: false)
        view.isEditable = false
        view.isSelectable = false
        view.isScrollEnabled = false
        view.backgroundColor = .clear
        view.clipsToBounds = false
        view.textContainer.lineFragmentPadding = 0
        view.textContainerInset = .zero
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap)))
        let hold = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.hold))
        hold.minimumPressDuration = 0.35
        view.addGestureRecognizer(hold)
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.onTap = onTap
        let size = PageLayout.fontSize(page: page, box: box) * max(1, scale)
        view.isScrollEnabled = scale > 1
        view.clipsToBounds = scale > 1
        let text = PageLayout.text(page: page, size: size, width: box.width, style: style, selected: selected, hidden: hidden, shown: shown, marks: marks, tajweed: tajweed)
        view.attributedText = text
        let free = box.height - PageLayout.height(text, width: box.width)
        view.textContainerInset = UIEdgeInsets(top: max(0, free / 2), left: 0, bottom: 0, right: 0)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? { box }

    final class Coordinator: NSObject {
        var onTap: ((Selection) -> Void)?

        @objc func tap(_ gesture: UITapGestureRecognizer) { find(gesture, long: false) }
        @objc func hold(_ gesture: UILongPressGestureRecognizer) { if gesture.state == .began { find(gesture, long: true) } }
        private func find(_ gesture: UIGestureRecognizer, long: Bool) {
            guard let view = gesture.view as? UITextView, view.textStorage.length > 0 else { return }
            var point = gesture.location(in: view)
            point.y -= view.textContainerInset.top
            let glyph = view.layoutManager.glyphIndex(for: point, in: view.textContainer)
            let index = view.layoutManager.characterIndexForGlyph(at: glyph)
            guard index < view.textStorage.length else { return }
            let attributes = view.textStorage.attributes(at: index, effectiveRange: nil)
            if let ayah = attributes[.ayahID] as? Int { onTap?(Selection(ayah: ayah, word: attributes[.wordIndex] as? Int, long: long, low: gesture.isLow)) }
        }
    }
}

/// One page of the mushaf: its head, the frame with the text, and its number.
struct MushafPage: View {
    let page: Int
    let style: PageStyle
    var selected: Selection?
    var hidden = false
    var shown: Set<Int> = []
    var marks: [Int: Int] = [:]
    var showsHead = true
    var scale: CGFloat = 1
    var ribbon = false
    var onTap: (Selection) -> Void = { _ in }

    var body: some View {
        let first = Quran.pageStarts[page - 1]
        VStack(spacing: 4) {
            if showsHead {
                HStack {
                    Text(Quran.all[first - 1].surahTitle)
                    Spacer()
                    Text("الجزء \(arabicDigits(Quran.juz(of: first)))")
                }
                .padding(.horizontal, 10)
            }
            GeometryReader { geo in
                let wide = page <= 2
                let inset = FramePainter.inset(geo.size, wide: wide)
                let box = CGSize(width: max(40, geo.size.width - 2 * inset), height: max(40, geo.size.height - 2 * inset))
                ZStack {
                    if let frame = FramePainter.image(style, size: geo.size, wide: wide) { Image(uiImage: frame) }
                    PageText(page: page, box: box, style: style, selected: selected, hidden: hidden, shown: shown, marks: marks, scale: scale, onTap: onTap)
                        .frame(width: box.width, height: box.height)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            if showsHead { Text(arabicDigits(page)) }
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(Color(uiColor: style == .royal ? UIColor(red: 0.48, green: 0.32, blue: 0.06, alpha: 1) : style.accent))
        .environment(\.layoutDirection, .rightToLeft)
        .background(Color(uiColor: style.paper))
        .overlay(alignment: .topTrailing) { if ribbon { Ribbon().frame(width: 8, height: 66).padding(.top, 20) } }
    }
}

/// A page in any style.
struct AnyPage: View {
    let page: Int
    let style: PageStyle
    let dark: Bool
    var scale: CGFloat = 1
    var selected: Selection?
    var hidden = false
    var shown: Set<Int> = []
    var marks: [Int: Int] = [:]
    var showsHead = true
    var ribbon = false
    var onTap: (Selection) -> Void = { _ in }

    var body: some View {
        if style == .uthmani {
            UthmaniPage(page: page, dark: dark, scale: scale, selected: selected, hidden: hidden, shown: shown, marks: marks, ribbon: ribbon, onTap: onTap)
        } else {
            MushafPage(page: page, style: style.shown(dark: dark), selected: selected, hidden: hidden, shown: shown, marks: marks,
                       showsHead: showsHead, scale: scale, ribbon: ribbon, onTap: onTap)
                .padding(.horizontal, showsHead ? 8 : 0)
        }
    }
}
