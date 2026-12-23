import SwiftUI

/// The 99 names of Allah with their meaning.
struct NamesView: View {
    @State private var query = ""
    var body: some View {
        let text = Search.plain(query), other = Meanings.plain(query)
        let list = HolyName.all.filter { query.isEmpty || (!text.isEmpty && Search.plain($0.name).contains(text)) || Meanings.plain($0.meaning).contains(other) }
        ScrollView {
            VStack(spacing: 14) {
                if query.isEmpty, let name = HolyName.of(.now) {
                    NameCard(name: name).frame(height: 170).background { NameBackground() }
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay(alignment: .topLeading) { Text(tr("nameOfDay")).font(.caption.weight(.semibold)).padding(14) }
                        .overlay(alignment: .topTrailing) { CopyButton("\(name.name): \(name.meaning)").padding(10) }
                }
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField(tr("searchShort"), text: $query).autocorrectionDisabled()
                }
                .padding(.horizontal, 16).frame(height: 48).plate(24)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(list) { name in
                        VStack(spacing: 6) {
                            HStack {
                                Text(num(name.id)).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                                Spacer()
                                CopyButton("\(name.name): \(name.meaning)")
                            }
                            Text(name.name).font(AyahFont.quran.font(size: 28)).lineLimit(1).minimumScaleFactor(0.6)
                            Text(name.meaning).font(.subheadline).foregroundStyle(Color.mintAccent).multilineTextAlignment(.center)
                            Spacer(minLength: 0)
                        }
                        .padding(12).frame(maxWidth: .infinity, minHeight: 150).plate(24)
                    }
                }
                Text(tr("namesSource")).font(.caption).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("names")).navigationBarTitleDisplayMode(.inline)
    }
}
