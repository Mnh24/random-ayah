import AppIntents
import SwiftUI
import WidgetKit

struct NextAyahIntent: AppIntent {
    static let title: LocalizedStringResource = "Another ayah"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        let store = SharedStore.defaults
        store.set(store.integer(forKey: Key.skip) + 1, forKey: Key.skip)
        return .result()
    }
}

func rgb(_ hex: UInt32) -> Color {
    Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
}

enum CardSize: String {
    case small, medium, large
    var ayahSize: CGFloat { self == .small ? 18 : self == .medium ? 22 : 30 }
    var titleSize: CGFloat { self == .small ? 12 : 15 }
}

// MARK: - Home Screen

enum HomeStyle: String, CaseIterable, Identifiable {
    case moon, dome, arch, andalus, tile, lantern, glass, emerald, night, paper, gold, simple
    var id: String { rawValue }
    var title: String { tr(rawValue) }

    /// Drawn with a picture of its own.
    var isArt: Bool {
        switch self {
        case .moon, .dome, .arch, .andalus, .tile, .lantern: return true
        default: return false
        }
    }

    /// The longest ayah, in letters, that fits whole.
    func limit(_ size: CardSize) -> Int {
        if isArt { return size == .small ? 26 : size == .medium ? 45 : 90 }
        return size == .small ? 45 : size == .medium ? 90 : 220
    }

    fileprivate var ground: [Color] {
        switch self {
        case .emerald: return [rgb(0x0F6B55), rgb(0x0A4A3C)]
        case .night: return [rgb(0x1C2F5E), rgb(0x0B1330)]
        case .paper: return [rgb(0xFFFBEF), rgb(0xF8F0DA)]
        case .gold: return [rgb(0x1A1712), rgb(0x0D0B08)]
        case .simple: return [.white, .white]
        default: return [rgb(0x4A4E55), rgb(0x24262A)]
        }
    }
    func ink(_ size: CardSize) -> Color {
        switch self {
        case .paper: return rgb(0x2B2115)
        case .simple: return rgb(0x15181C)
        case .gold: return rgb(0xF0D08A)
        case .arch: return rgb(0x173A34)
        case .tile: return rgb(0x14315A)
        case .lantern: return rgb(0xFFEECB)
        case .andalus: return size == .medium ? rgb(0x4A1D14) : rgb(0xFFF4D8)
        default: return .white
        }
    }
    func accent(_ size: CardSize) -> Color {
        switch self {
        case .emerald: return rgb(0xB5EBD6)
        case .night: return rgb(0xB9CCFF)
        case .paper: return rgb(0x1F6B55)
        case .gold: return rgb(0xD9A93F)
        case .simple: return rgb(0x0A7A5C)
        case .moon: return rgb(0xFFE9B0)
        case .dome: return rgb(0xFFF1C9)
        case .arch: return rgb(0x0F6257)
        case .tile: return rgb(0x1B5FA8)
        case .lantern: return rgb(0xF2C36B)
        case .andalus: return size == .medium ? rgb(0x9C3A28) : rgb(0xF0C987)
        case .glass: return .white
        }
    }
    fileprivate var framed: Bool { self == .paper || self == .gold }
    fileprivate var sided: Bool { self == .simple }

    /// The free room in the picture, as shares of its size: left, top, right, bottom.
    fileprivate func room(_ size: CardSize) -> (CGFloat, CGFloat, CGFloat, CGFloat) {
        let medium = size == .medium
        switch self {
        case .moon: return medium ? (0.34, 0.08, 0.05, 0.15) : (0.08, 0.42, 0.08, 0.13)
        case .dome: return medium ? (0.55, 0.22, 0.04, 0.06) : (0.08, 0.10, 0.08, 0.50)
        case .arch: return medium ? (0.11, 0.28, 0.11, 0.04) : (0.18, 0.34, 0.18, 0.05)
        case .andalus: return medium ? (0.50, 0.10, 0.04, 0.10) : (0.20, 0.24, 0.20, 0.06)
        case .tile: return medium ? (0.10, 0.24, 0.10, 0.24) : (0.19, 0.24, 0.19, 0.24)
        case .lantern: return medium ? (0.07, 0.46, 0.07, 0.06) : (0.07, 0.48, 0.07, 0.07)
        default: return (0, 0, 0, 0)
        }
    }
}

struct HomeBackground: View {
    let style: HomeStyle
    let size: CardSize
    var body: some View {
        if style.isArt {
            Image("w-\(style.rawValue)-\(size.rawValue)").resizable()
        } else {
            ZStack {
                LinearGradient(colors: style.ground, startPoint: .top, endPoint: .bottom)
                if style.framed {
                    ContainerRelativeShape().inset(by: 6).stroke(style.accent(size).opacity(0.8), lineWidth: 1.5)
                    ContainerRelativeShape().inset(by: 10).stroke(style.accent(size).opacity(0.45), lineWidth: 0.75)
                }
            }
        }
    }
}

/// Puts the words into the free room of a style.
private struct CardRoom<Content: View>: View {
    let style: HomeStyle
    let size: CardSize
    @ViewBuilder let content: Content
    var body: some View {
        GeometryReader { geo in
            let r = style.room(size), w = geo.size.width, h = geo.size.height
            content
                .environment(\.layoutDirection, .rightToLeft)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(style.isArt ? EdgeInsets(top: r.1 * h, leading: r.0 * w, bottom: r.3 * h, trailing: r.2 * w)
                                     : EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
        }
        .environment(\.layoutDirection, .leftToRight)
        .foregroundStyle(style.ink(size))
    }
}

struct HomeCard: View {
    let ayah: Ayah
    let style: HomeStyle
    let size: CardSize
    var font = AyahFont.system
    var textSize = 1.0
    var hijri: String?
    var showsButton = true

    var body: some View {
        let face = style.isArt ? AyahFont.quran : font
        let side = style.sided
        CardRoom(style: style, size: size) {
            HStack(spacing: 10) {
                if side { Capsule().fill(style.accent(size)).frame(width: 4).padding(.vertical, 4).widgetAccentable() }
                VStack(alignment: side ? .leading : .center, spacing: style.isArt ? 0 : 6) {
                    if let hijri, size != .small, !style.isArt {
                        Text(hijri).font(.system(size: 13, weight: .medium)).foregroundStyle(style.accent(size)).lineLimit(1)
                    }
                    Text(ayah.text)
                        .font(face.font(size: size.ayahSize * textSize))
                        .lineSpacing(face.lineSpacing(size == .large ? 10 : 4))
                        .minimumScaleFactor(0.4)
                        .multilineTextAlignment(side ? .leading : .center)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: side ? .leading : .center)
                        .widgetAccentable()
                    HStack(spacing: 6) {
                        Text(ayah.reference)
                            .font(.system(size: style.isArt && size == .small ? 11 : size.titleSize, weight: .medium))
                            .foregroundStyle(style.accent(size))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity, alignment: side ? .leading : .center)
                        if showsButton && !style.isArt {
                            Button(intent: NextAyahIntent()) {
                                Image(systemName: "shuffle")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(width: 32, height: 32)
                                    .background(style.ink(size).opacity(0.14), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Another ayah")
                        }
                    }
                }
            }
        }
    }
}

struct WordCard: View {
    let word: QuranWord
    let style: HomeStyle
    let size: CardSize

    var body: some View {
        let big: CGFloat = size == .small ? 21 : size == .medium ? 28 : 40
        let text: CGFloat = size == .small ? 13 : size == .medium ? 16 : 21
        CardRoom(style: style, size: size) {
            VStack(spacing: size == .large ? 8 : 0) {
                Text(word.text).font(AyahFont.quran.font(size: big)).lineLimit(1).minimumScaleFactor(0.6).widgetAccentable()
                Text(word.meaning)
                    .font(.system(size: text, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Text("مقاييس اللغة")
                    .font(.system(size: size == .small ? 10 : 12))
                    .foregroundStyle(style.accent(size))
                    .lineLimit(1)
                    .padding(.top, 2)
            }
        }
    }
}

// MARK: - Lock Screen

enum LockStyle: String, CaseIterable, Identifiable {
    case classic, moon, dome, arch, large, boxed, line, date
    var id: String { rawValue }
    var title: String { tr(self == .large ? "largeText" : rawValue) }
    var icon: String? {
        switch self {
        case .moon: return "lock-moon"
        case .dome: return "lock-dome"
        case .arch: return "lock-arch"
        default: return nil
        }
    }
    var limit: Int {
        switch self {
        case .large: return 45
        case .date, .boxed: return 28
        case .moon, .dome, .arch: return 24
        default: return 34
        }
    }
}

struct LockCard: View {
    let ayah: Ayah
    let style: LockStyle
    let hijri: String

    var body: some View {
        Group {
            switch style {
            case .classic:
                VStack(spacing: 1) { words(15, lines: 2); reference }
            case .large:
                words(17, lines: 3)
            case .boxed:
                VStack(spacing: 0) { words(14, lines: 2); reference }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            case .line:
                HStack(spacing: 7) {
                    Capsule().frame(width: 3)
                    VStack(alignment: .leading, spacing: 1) { words(15, lines: 2, side: true); reference }
                }
            case .moon, .dome, .arch:
                HStack(spacing: 7) {
                    Image(style.icon ?? "").resizable().scaledToFit().frame(width: 34)
                    VStack(alignment: .leading, spacing: 1) { words(14, lines: 2, side: true); reference }
                }
            case .date:
                VStack(spacing: 1) {
                    Text(hijri).font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    words(14, lines: 2)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func words(_ size: CGFloat, lines: Int, side: Bool = false) -> some View {
        Text(ayah.text)
            .font(.system(size: size, weight: .semibold))
            .lineLimit(lines)
            .minimumScaleFactor(0.55)
            .multilineTextAlignment(side ? .leading : .center)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: side ? .leading : .center)
    }
    private var reference: some View {
        Text(ayah.reference).font(.system(size: 12)).opacity(0.75).lineLimit(1).minimumScaleFactor(0.7)
    }
}

struct LockWordCard: View {
    let word: QuranWord
    let icon: String?
    var body: some View {
        HStack(spacing: 7) {
            if let icon { Image(icon).resizable().scaledToFit().frame(width: 32) }
            VStack(spacing: 1) {
                Text(word.text).font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(word.meaning).font(.system(size: 13, weight: .medium)).lineLimit(2).minimumScaleFactor(0.7)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
