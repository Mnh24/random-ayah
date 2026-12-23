import SwiftUI

/// An ayah as a picture, to send to others.
struct AyahPicture: View {
    let ayah: Ayah
    let look: Int
    let meaning: String
    let story: Bool

    static let looks: [(top: UInt32, bottom: UInt32, ink: UInt32, gold: UInt32)] = [
        (0x0A3F38, 0x0F6A58, 0xFFFFFF, 0xF1CD83), (0x142A5C, 0x2B4A86, 0xFFFFFF, 0xF1CD83), (0xFBF5E6, 0xEFE2C4, 0x2C2118, 0xA9782F),
        (0x3A1D42, 0x8A4B6B, 0xFFFFFF, 0xFFD9A8), (0x07090F, 0x171C2A, 0xFFFFFF, 0x7CF0C9)
    ]
    var body: some View {
        let l = Self.looks[look], count = ayah.text.count
        let size: CGFloat = count < 70 ? 36 : count < 160 ? 30 : count < 330 ? 24 : count < 700 ? 19 : 15
        VStack(spacing: 14) {
            Spacer(minLength: story ? 150 : 92)
            Text(ayah.text).font(AyahFont.quran.font(size: size)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Text(ayah.reference).font(.system(size: 14, weight: .semibold)).foregroundStyle(rgb(l.gold))
            if !meaning.isEmpty {
                Text(meaning).font(.system(size: count < 330 ? 14 : 12, weight: .medium)).lineSpacing(5).multilineTextAlignment(.center).opacity(0.9).fixedSize(horizontal: false, vertical: true)
                    .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
            }
            Spacer(minLength: 20)
            Text("القرآن الكريم").font(.system(size: 11, weight: .medium)).opacity(0.6)
        }
        .foregroundStyle(rgb(l.ink))
        .padding(.horizontal, 30).padding(.bottom, 18)
        .frame(width: 360).frame(minHeight: story ? 640 : 360)
        .background {
            ZStack {
                LinearGradient(colors: [rgb(l.top), rgb(l.bottom)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Canvas { context, size in
                    context.stroke(SkyView.rose(CGPoint(x: size.width / 2, y: 0), size.width * (story ? 0.38 : 0.22)), with: .color(rgb(l.gold).opacity(0.5)), lineWidth: 1)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct PictureSheet: View {
    let ayah: Int
    @AppStorage("pictureLook") private var look = 0
    @AppStorage("pictureMeaning") private var withMeaning = true
    @State private var shape = "square"
    @State private var meaning = ""
    @State private var picture: UIImage?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(tr("asPicture")).font(.headline)
                if let picture {
                    Image(uiImage: picture).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .frame(maxHeight: 420)
                }
                HStack(spacing: 10) {
                    ForEach(AyahPicture.looks.indices, id: \.self) { i in
                        Button { look = i } label: {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(LinearGradient(colors: [rgb(AyahPicture.looks[i].top), rgb(AyahPicture.looks[i].bottom)], startPoint: .top, endPoint: .bottom))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(i == look ? Color.mintAccent : .white.opacity(0.25), lineWidth: i == look ? 3 : 1))
                                .frame(height: 54)
                        }
                        .buttonStyle(.plain).accessibilityLabel(num(i + 1))
                    }
                }
                card {
                    Toggle(isOn: $withMeaning) { Text(tr("withMeaning")).font(.headline) }
                    line
                    Segments(items: [("square", tr("square")), ("story", tr("story"))], chosen: $shape)
                }
                if let picture {
                    ShareLink(item: Image(uiImage: picture), preview: SharePreview(Quran.all[ayah - 1].reference, image: Image(uiImage: picture))) { bigLabel(tr("send")) }.buttonStyle(.plain)
                }
            }
            .padding(18)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .task { meaning = await Task.detached { [ayah] in Meanings.of(ayah)?.text ?? "" }.value; draw() }
        .onChange(of: "\(look)\(withMeaning)\(shape)") { draw() }
    }
    @MainActor private func draw() {
        let renderer = ImageRenderer(content: AyahPicture(ayah: Quran.all[ayah - 1], look: min(max(look, 0), AyahPicture.looks.count - 1), meaning: withMeaning ? meaning : "", story: shape == "story"))
        renderer.scale = 3
        picture = renderer.uiImage
    }
}
