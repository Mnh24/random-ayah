import SwiftUI
import WidgetKit

/// Shown only when this copy of the app cannot pass its settings to the widgets.
struct NoSharingNote: View {
    var body: some View {
        if !SharedStore.reachesWidgets {
            Label("This copy was signed without a shared group, so your choice here can't reach the widgets. Touch and hold a widget, tap Edit Widget, and choose there.",
                  systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(.orange)
        }
    }
}

struct StylesView: View {
    enum Kind { case home, lock }
    let kind: Kind

    @AppStorage(Key.homeStyle, store: SharedStore.defaults) private var homeStyle = HomeStyle.glass
    @AppStorage(Key.lockStyle, store: SharedStore.defaults) private var lockStyle = LockStyle.classic
    @AppStorage(Key.font, store: SharedStore.defaults) private var font = AyahFont.system
    @AppStorage(Key.textSize, store: SharedStore.defaults) private var textSize = 1.0
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var hijriOffset = 0

    /// Ash-Sharh 94:6, short enough for each style.
    private let sample = Quran.all.first { $0.surah == 94 && $0.number == 6 }
        ?? Ayah(surah: 1, number: 1, letters: 0, text: "")

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    NoSharingNote()
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 20) {
                        if kind == .home {
                            ForEach(HomeStyle.allCases) { style in
                                choice(style.title, selected: style == homeStyle) { homeStyle = style } card: {
                                    HomeCard(ayah: sample, style: style, size: .small, font: font, textSize: textSize, showsButton: false)
                                        .padding(16)
                                        .frame(maxWidth: .infinity)
                                        .aspectRatio(1, contentMode: .fit)
                                        .background { HomeBackground(style: style) }
                                        .containerShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                }
                            }
                        } else {
                            ForEach(LockStyle.allCases) { style in
                                choice(style.title, selected: style == lockStyle) { lockStyle = style } card: {
                                    LockCard(ayah: sample, style: style, hijri: Hijri.text(for: .now, offset: hijriOffset))
                                        .foregroundStyle(.white)
                                        .frame(height: 62)
                                        .padding(12)
                                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                }
                            }
                        }
                    }
                    Text(kind == .home
                         ? "To give one widget its own style, touch and hold it, then tap Edit Widget. For real glass, set your Home Screen icons to Clear."
                         : "To give one widget its own style, touch and hold the Lock Screen, tap Customize, then tap the widget.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.75))
                }
                .padding(20)
            }
            .background { Backdrop() }
            .navigationTitle(kind == .home ? "Home Screen" : "Lock Screen")
        }
    }

    private func choice<Card: View>(_ title: String, selected: Bool, pick: @escaping () -> Void,
                                    @ViewBuilder card: () -> Card) -> some View {
        Button {
            pick()
            WidgetCenter.shared.reloadAllTimelines()
        } label: {
            VStack(spacing: 8) {
                card()
                Label(title, systemImage: selected ? "checkmark.circle.fill" : "circle")
                    .font(.subheadline.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.white))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct SettingsView: View {
    @AppStorage(Key.minutes, store: SharedStore.defaults) private var minutes = 10
    @AppStorage(Key.font, store: SharedStore.defaults) private var font = AyahFont.system
    @AppStorage(Key.textSize, store: SharedStore.defaults) private var textSize = 1.0
    @AppStorage(Key.showHijri, store: SharedStore.defaults) private var showHijri = false
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var hijriOffset = 0

    var body: some View {
        NavigationStack {
            Form {
                if !SharedStore.reachesWidgets { Section { NoSharingNote() } }
                Section {
                    Picker("Change the ayah every", selection: $minutes) {
                        ForEach(Interval.choices, id: \.self) { Text(Interval.title($0)).tag($0) }
                    }
                } header: { Text("Timer") } footer: {
                    Text("Used by the app and by each widget set to Same as the app.")
                }
                Section {
                    Picker("Font", selection: $font) {
                        ForEach(AyahFont.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Text size", selection: $textSize) {
                        Text("Small").tag(0.85)
                        Text("Normal").tag(1.0)
                        Text("Large").tag(1.2)
                    }
                } header: { Text("Text") } footer: {
                    Text("For the app and the Home Screen. Long ayat shrink to fit.")
                }
                Section {
                    Toggle("Show the Hijri date", isOn: $showHijri)
                    Stepper("Adjust by \(hijriOffset) days", value: $hijriOffset, in: -2...2)
                    LabeledContent("Today") { Text(Hijri.text(for: .now, offset: hijriOffset)) }
                } header: { Text("Hijri date") } footer: {
                    Text("Follows the Umm al-Qura calendar. Adjust it if your country is a day apart.")
                }
                Section("About") {
                    Link("Quran text: Tanzil Project", destination: URL(string: "https://tanzil.net")!)
                    Link("Quran font: Amiri Quran", destination: URL(string: "https://github.com/aliftype/amiri")!)
                }
            }
            .scrollContentBackground(.hidden)
            .background { Backdrop() }
            .navigationTitle("Settings")
        }
        .onChange(of: "\(minutes)\(font.rawValue)\(textSize)\(showHijri)\(hijriOffset)") {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
