import SwiftUI
import WidgetKit

func rgb(_ hex: UInt32) -> Color {
    Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
}

enum CardSize: String {
    case small, medium, large
    var ayahSize: CGFloat { self == .small ? 18 : self == .medium ? 22 : 30 }
    var titleSize: CGFloat { self == .small ? 12 : 15 }
}

// MARK: - Home Screen

/// Each style is a widget of its own, so that it also works where the app can't share its settings with the widgets.
enum HomeStyle: String, CaseIterable, Identifiable {
    case noor, hilal, mihrab, qubba, sada, glass
    var id: String { rawValue }
    var title: String { tr(rawValue) }
    /// The name in the list of widgets, for all languages.
    var name: String { ["noor": "نوور", "hilal": "هیلال", "mihrab": "میحراب", "qubba": "گومەز", "sada": "سادە"][rawValue] ?? "شووشە" }

    /// The longest ayah, in letters, that fits whole.
    func limit(_ size: CardSize) -> Int {
        switch self {
        case .noor, .hilal, .qubba, .mihrab: return size == .small ? 24 : size == .medium ? 45 : 90
        case .sada, .glass: return size == .small ? 38 : size == .medium ? 85 : 200
        }
    }
    func ink(_ size: CardSize) -> Color {
        switch self {
        case .mihrab: return rgb(0x143A34)
        case .sada: return rgb(0x18201D)
        default: return .white
        }
    }
    func accent(_ size: CardSize) -> Color {
        switch self {
        case .noor: return rgb(0xF1CD83)
        case .hilal: return rgb(0xF6DC9F)
        case .mihrab: return rgb(0x8F6420)
        case .qubba: return rgb(0xF4D590)
        case .sada: return rgb(0x0C7A5E)
        case .glass: return .white
        }
    }
    /// The free room in the picture, as shares of its size: left, top, right, bottom.
    fileprivate func room(_ size: CardSize) -> (CGFloat, CGFloat, CGFloat, CGFloat) {
        let medium = size == .medium
        switch self {
        case .noor: return medium ? (0.44, 0.10, 0.05, 0.10) : (0.07, 0.53, 0.07, 0.07)
        case .hilal: return medium ? (0.36, 0.10, 0.05, 0.10) : (0.07, 0.53, 0.07, 0.07)
        case .mihrab: return medium ? (0.23, 0.34, 0.23, 0.05) : (0.16, 0.40, 0.16, 0.05)
        case .qubba: return medium ? (0.47, 0.10, 0.05, 0.10) : (0.07, 0.55, 0.07, 0.07)
        case .sada: return medium ? (0.07, 0.10, 0.07, 0.10) : (0.08, 0.10, 0.08, 0.10)
        case .glass: return (0.08, 0.10, 0.08, 0.10)
        }
    }
}

struct HomeBackground: View {
    let style: HomeStyle
    let size: CardSize
    var body: some View {
        if style == .glass {
            LinearGradient(colors: [rgb(0x4A4E55), rgb(0x24262A)], startPoint: .top, endPoint: .bottom)
        } else {
            Image("w-\(style.rawValue)-\(size.rawValue)").resizable()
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
                .padding(EdgeInsets(top: r.1 * h, leading: r.0 * w, bottom: r.3 * h, trailing: r.2 * w))
        }
        .environment(\.layoutDirection, .leftToRight)
        .foregroundStyle(style.ink(size))
    }
}

struct HomeCard: View {
    let ayah: Ayah
    let style: HomeStyle
    let size: CardSize
    var textSize = 1.0
    var hijri: String?

    var body: some View {
        let open = style == .sada || style == .glass
        CardRoom(style: style, size: size) {
            VStack(spacing: 0) {
                if let hijri, size != .small, open {
                    Text(hijri).font(.system(size: 13, weight: .medium)).foregroundStyle(style.accent(size)).lineLimit(1)
                }
                Text(ayah.text)
                    .font(AyahFont.quran.font(size: (open && size == .small ? 20 : size.ayahSize) * textSize))
                    .minimumScaleFactor(0.4)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .widgetAccentable()
                Text(ayah.reference)
                    .font(.system(size: size == .small ? 11 : size == .medium ? 14 : 17, weight: .semibold))
                    .foregroundStyle(style.accent(size))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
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
    case classic, hilal, mihrab, dome, star, lamp, box, date
    var id: String { rawValue }
    var title: String { tr("lock-" + rawValue) }
    var name: String {
        ["classic": "ئایەت", "hilal": "هیلال", "mihrab": "میحراب", "dome": "گومەز", "star": "ئەستێرە", "lamp": "فانۆس", "box": "شووشە"][rawValue] ?? "بەرواری کۆچی"
    }
    var icon: String? {
        switch self {
        case .classic, .box, .date: return nil
        default: return "lock-" + rawValue
        }
    }
    /// The longest ayah, in letters, that fits whole.
    var limit: Int { icon != nil ? 20 : self == .classic ? 28 : 24 }
}

struct LockCard: View {
    let ayah: Ayah
    let style: LockStyle
    let hijri: String

    var body: some View {
        Group {
            if let icon = style.icon {
                HStack(spacing: 8) {
                    Image(icon).resizable().scaledToFit().frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 2) { words(18, side: true); reference }
                }
            } else if style == .box {
                VStack(spacing: 0) { words(19); reference }
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(.white.opacity(0.35), lineWidth: 1))
            } else {
                VStack(spacing: 2) {
                    if style == .date { Text(hijri).font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7) }
                    words(style == .date ? 18 : 20)
                    if style == .classic { reference }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func words(_ size: CGFloat, side: Bool = false) -> some View {
        Text(ayah.text)
            .font(AyahFont.quran.font(size: size))
            .lineLimit(side ? 1 : 2)
            .lineSpacing(3)
            .minimumScaleFactor(0.45)
            .multilineTextAlignment(side ? .leading : .center)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: side ? .leading : .center)
    }
    private var reference: some View {
        Text(ayah.reference).font(.system(size: 12, weight: .medium)).opacity(0.8).lineLimit(1).minimumScaleFactor(0.7)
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
