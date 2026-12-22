import SwiftUI

@main
struct RandomAyahApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

/// Liquid Glass on iOS 26 and later, a frosted plate before that.
struct Glass<S: Shape>: ViewModifier {
    let shape: S
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.25), lineWidth: 1))
        }
    }
}

struct ContentView: View {
    private let ayat = Quran.shuffled()
    @State private var skip = 0

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            page(Quran.ayah(in: ayat, slot: Quran.slot(at: context.date) + skip))
        }
        .background { backdrop }
        .preferredColorScheme(.dark)
    }

    private func page(_ ayah: Ayah) -> some View {
        VStack(spacing: 20) {
            ViewThatFits(in: .vertical) {
                card(ayah)
                ScrollView { card(ayah) }
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 12) {
                Button { withAnimation { skip += 1 } } label: {
                    Label("Another ayah", systemImage: "shuffle")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .contentShape(Capsule())
                }
                .modifier(Glass(shape: Capsule()))

                ShareLink(item: "\(ayah.text)\n\(ayah.reference)") {
                    Image(systemName: "square.and.arrow.up")
                        .font(.headline)
                        .frame(width: 54, height: 54)
                        .contentShape(Circle())
                }
                .modifier(Glass(shape: Circle()))
                .accessibilityLabel("Share")
            }
            .buttonStyle(.plain)

            Text("Quran text: Tanzil Project, tanzil.net")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
        }
        .foregroundStyle(.white)
        .padding(20)
    }

    private func card(_ ayah: Ayah) -> some View {
        VStack(spacing: 24) {
            Text(ayah.text)
                .font(.system(size: 32, weight: .semibold))
                .lineSpacing(14)
                .multilineTextAlignment(.center)
            Text(ayah.reference)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white.opacity(0.85))
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(28)
        .frame(maxWidth: .infinity)
        .modifier(Glass(shape: RoundedRectangle(cornerRadius: 32, style: .continuous)))
    }

    /// Soft color behind the glass, so that it has something to bend.
    private var backdrop: some View {
        ZStack {
            Color(red: 0.03, green: 0.12, blue: 0.13)
            Circle().fill(Color(red: 0.05, green: 0.50, blue: 0.42))
                .frame(width: 360).blur(radius: 90).offset(x: -120, y: -240)
            Circle().fill(Color(red: 0.10, green: 0.32, blue: 0.58))
                .frame(width: 380).blur(radius: 100).offset(x: 140, y: 260)
        }
        .ignoresSafeArea()
    }
}
