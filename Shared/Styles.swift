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

private func rgb(_ hex: UInt32) -> Color {
    Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
}

// MARK: - Home Screen

enum HomeStyle: String, CaseIterable, Identifiable {
    case glass, emerald, night, paper, gold, simple
    var id: String { rawValue }

    var title: String {
        switch self {
        case .glass: return "Glass"
        case .emerald: return "Emerald"
        case .night: return "Night"
        case .paper: return "Mushaf page"
        case .gold: return "Gold"
        case .simple: return "Simple"
        }
    }

    fileprivate var ground: [Color] {
        switch self {
        case .glass: return [rgb(0x4A4E55), rgb(0x24262A)]
        case .emerald: return [rgb(0x0F6B55), rgb(0x0A4A3C)]
        case .night: return [rgb(0x1C2F5E), rgb(0x0B1330)]
        case .paper: return [rgb(0xFFFBEF), rgb(0xF8F0DA)]
        case .gold: return [rgb(0x1A1712), rgb(0x0D0B08)]
        case .simple: return [rgb(0xFFFFFF), rgb(0xFFFFFF)]
        }
    }
    fileprivate var ink: Color {
        switch self {
        case .paper: return rgb(0x2B2115)
        case .simple: return rgb(0x15181C)
        case .gold: return rgb(0xF0D08A)
        default: return .white
        }
    }
    fileprivate var accent: Color {
        switch self {
        case .glass: return .white
        case .emerald: return rgb(0xB5EBD6)
        case .night: return rgb(0xB9CCFF)
        case .paper: return rgb(0x1F6B55)
        case .gold: return rgb(0xD9A93F)
        case .simple: return rgb(0x0A7A5C)
        }
    }
    /// A frame like the page of a mushaf.
    fileprivate var framed: Bool { self == .paper || self == .gold }
    /// Text at the right edge beside a line, not in the middle.
    fileprivate var sided: Bool { self == .simple }
}

struct HomeBackground: View {
    let style: HomeStyle
    var body: some View {
        ZStack {
            LinearGradient(colors: style.ground, startPoint: .top, endPoint: .bottom)
            if style.framed {
                ContainerRelativeShape().inset(by: 6).stroke(style.accent.opacity(0.8), lineWidth: 1.5)
                ContainerRelativeShape().inset(by: 10).stroke(style.accent.opacity(0.45), lineWidth: 0.75)
            }
        }
    }
}

enum CardSize {
    case small, medium, large
    var ayahSize: CGFloat { self == .small ? 18 : self == .medium ? 22 : 30 }
    var titleSize: CGFloat { self == .small ? 12 : 15 }
    /// The longest ayah, in letters, that fits whole.
    var limit: Int { self == .small ? 45 : self == .medium ? 90 : 220 }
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
        HStack(spacing: 10) {
            if style.sided {
                Capsule().fill(style.accent).frame(width: 4).padding(.vertical, 4).widgetAccentable()
            }
            VStack(alignment: style.sided ? .leading : .center, spacing: 6) {
                if let hijri, size != .small {
                    Text(hijri)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(style.accent)
                        .lineLimit(1)
                }
                Text(ayah.text)
                    .font(font.font(size: size.ayahSize * textSize))
                    .lineSpacing(font.lineSpacing(size == .large ? 10 : 4))
                    .minimumScaleFactor(0.4)
                    .multilineTextAlignment(style.sided ? .leading : .center)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: style.sided ? .leading : .center)
                    .widgetAccentable()
                HStack(spacing: 6) {
                    Text(ayah.reference)
                        .font(.system(size: size.titleSize, weight: .medium))
                        .foregroundStyle(style.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: style.sided ? .leading : .center)
                    if showsButton {
                        Button(intent: NextAyahIntent()) {
                            Image(systemName: "shuffle")
                                .font(.system(size: 13, weight: .semibold))
                                .frame(width: 32, height: 32)
                                .background(style.ink.opacity(0.14), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Another ayah")
                    }
                }
            }
        }
        .foregroundStyle(style.ink)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Lock Screen

enum LockStyle: String, CaseIterable, Identifiable {
    case classic, large, boxed, line, date
    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Ayah and surah"
        case .large: return "Ayah only"
        case .boxed: return "Glass box"
        case .line: return "Side line"
        case .date: return "Hijri date"
        }
    }
    var limit: Int {
        switch self {
        case .large: return 45
        case .date, .boxed: return 28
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
