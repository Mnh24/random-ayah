import SwiftUI

/// Short surahs for children: hear, say after it, and collect stars.
struct KidsView: View {
    @AppStorage("kidStars") private var kept = ""
    static let surahs = [1] + Array((93...114).reversed())
    static func stars(_ kept: String) -> [Int: Int] {
        Dictionary(kept.split(separator: ",").compactMap { part in
            let p = part.split(separator: ":").compactMap { Int($0) }
            return p.count == 2 ? (p[0], p[1]) : nil
        }, uniquingKeysWith: max)
    }
    var body: some View {
        let stars = Self.stars(kept), sum = stars.values.reduce(0, +)
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "star.fill").font(.system(size: 34)).foregroundStyle(rgb(0xFFD25E))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(say("\(num(sum)) \(tr("stars"))")).font(.title2.bold())
                        Text(tr("kidsHint")).font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    }
                    Spacer()
                }
                .padding(18).plate(26)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(Array(Self.surahs.enumerated()), id: \.element) { index, surah in
                        let colors: [UInt32] = [0xE0676F, 0x3A86D8, 0x1FAE86, 0xE39A45, 0x8B7BE0, 0x2AA7B8]
                        NavigationLink { KidSurah(surah: surah) } label: {
                            VStack(spacing: 10) {
                                Text(num(index + 1)).font(.title2.bold()).frame(width: 54, height: 54).background(rgb(colors[index % colors.count]).gradient, in: Circle())
                                Text(Language.current == .en ? Quran.surahs[surah - 1].latin : Quran.surahNames[surah - 1]).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.7)
                                StarRow(count: stars[surah] ?? 0, size: 15)
                            }
                            .padding(14).frame(maxWidth: .infinity).plate(26)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .studyScreen(tr("kids"))
    }
}

private struct StarRow: View {
    let count: Int, size: CGFloat
    var body: some View {
        HStack(spacing: size * 0.25) { ForEach(0..<5, id: \.self) { Image(systemName: "star.fill").font(.system(size: size)).foregroundStyle($0 < count ? rgb(0xFFD25E) : .white.opacity(0.2)) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("\(num(count)) \(tr("stars"))")
    }
}

struct KidSurah: View {
    let surah: Int
    @EnvironmentObject private var player: Player
    @AppStorage("kidStars") private var kept = ""
    @AppStorage("kidTimes") private var times = 2
    @State private var cheer = false
    var body: some View {
        let info = Quran.surahs[surah - 1], ayat = info.firstAyah...(info.firstAyah + info.count - 1), running = player.passage == ayat && player.isPlaying
        let stars = KidsView.stars(kept)[surah] ?? 0
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    if surah != 1 { Text(Quran.all[0].text).font(AyahFont.quran.font(size: 22)).foregroundStyle(.white.opacity(0.85)) }
                    VStack(spacing: 4) {
                        ForEach(Array(ayat), id: \.self) { id in
                            Button { player.playPassage(id...id, times: 1, rest: 2) } label: {
                                Text(Quran.all[id - 1].text).font(AyahFont.quran.font(size: 28)).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.horizontal, 10)
                                    .background(player.ayah == id ? Color.mintAccent.opacity(0.24) : .clear, in: RoundedRectangle(cornerRadius: 20, style: .continuous)).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).id(id)
                        }
                    }
                    .environment(\.layoutDirection, .rightToLeft)
                    .padding(14).plate(30)
                    CopyButton("\(ayat.map { Quran.all[$0 - 1].text }.joined(separator: " ۝ "))\n(\(Quran.surahNames[surah - 1]))", titled: true)
                    StarRow(count: stars, size: 34).scaleEffect(cheer ? 1.25 : 1)
                    HStack {
                        Text(tr("eachAyah")).font(.headline)
                        Spacer()
                        Counter(value: $times, range: 1...10, label: tr("eachAyah"))
                    }
                    .padding(14).plate(22)
                    Text(tr("kidsTap")).font(.footnote).foregroundStyle(.white.opacity(0.75)).multilineTextAlignment(.center)
                }
                .padding(16)
            }
            .onChange(of: player.ayah) { _, id in if let id, ayat.contains(id) { withAnimation { proxy.scrollTo(id, anchor: .center) } } }
        }
        .safeAreaInset(edge: .bottom) {
            // Time to say it after each ayah
            Button { running ? player.pause() : player.playPassage(ayat, times: times, rest: 4) } label: {
                Label(tr(running ? "stop" : "hearAndSay"), systemImage: running ? "pause.fill" : "play.fill").font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 60).background(Color.mintAccent, in: Capsule()).foregroundStyle(Color.deepInk)
            }
            .buttonStyle(.plain).padding(.horizontal, 16).padding(.bottom, 8)
        }
        .studyScreen(Language.current == .en ? info.latin : Quran.surahNames[surah - 1])
        .onChange(of: player.rounds) { _, new in
            // The whole surah was heard: a star, and a pause
            guard new > 0 else { return }
            guard player.passage == ayat else { return player.close() }
            var all = KidsView.stars(kept)
            all[surah] = min(5, stars + 1)
            kept = all.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ",")
            player.close()
            withAnimation(.bouncy) { cheer = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { withAnimation { cheer = false } }
        }
        .sensoryFeedback(.success, trigger: cheer) { _, new in new }
        .onDisappear { if player.passage != nil { player.close() } }
    }
}
