import SwiftUI
import UIKit

final class ReaderModel: ObservableObject {
    @Published var page: Int
    @Published var selected: Selection?
    @Published var testing = false { didSet { shown = [] } }
    @Published var shown: Set<Int> = []
    @Published var sheet: Selection?
    /// The ayah for which the small bar is open.
    @Published var bar: Selection?
    /// No buttons, only the page.
    @Published var quiet = false
    @Published var note: Selection?
    @Published var picture: Selection?
    /// The ayah that is heard now.
    @Published var reading: Selection?

    init(page: Int, ayah: Int?) {
        self.page = min(max(page, 1), Quran.pageCount)
        selected = ayah.map { Selection(ayah: $0, word: nil) }
    }
    func close() {
        bar = nil
        selected = nil
    }
    func tap(_ selection: Selection) {
        if quiet {
            quiet = false
        } else if testing {
            if shown.contains(selection.ayah) { shown.remove(selection.ayah) } else { shown.insert(selection.ayah) }
        } else {
            if selection.long {
                bar = nil
                selected = selection
                sheet = selection
            } else if bar?.ayah == selection.ayah {
                close()
            } else {
                let whole = Selection(ayah: selection.ayah, word: nil, low: selection.low)
                selected = whole
                bar = whole
            }
        }
    }
}

private struct LivePage: View {
    @ObservedObject var model: ReaderModel
    @ObservedObject var library: Library
    @ObservedObject var theme: Theme
    @ObservedObject var notes: NoteStore
    let page: Int
    let style: PageStyle
    let scale: CGFloat
    var body: some View {
        AnyPage(page: page, style: style, dark: theme.dark, scale: scale, selected: model.selected ?? model.reading, hidden: model.testing,
                shown: model.shown, marks: notes.marks, ribbon: library.ribbon == page, onTap: model.tap)
    }
}

/// Turns pages like a mushaf: bound on the right, and the next page comes from the left, in each language.
private struct Pager: UIViewControllerRepresentable {
    @ObservedObject var model: ReaderModel
    let library: Library
    let theme: Theme
    let notes: NoteStore
    let style: PageStyle
    let scale: CGFloat
    let curls: Bool
    /// Two pages side by side, as in an open book.
    var double = false

    final class Host: UIHostingController<LivePage> { var page = 1 }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pager = curls
            ? UIPageViewController(transitionStyle: .pageCurl, navigationOrientation: .horizontal,
                                   options: [.spineLocation: (double ? UIPageViewController.SpineLocation.mid : .max).rawValue])
            : UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
        pager.view.semanticContentAttribute = .forceLeftToRight
        pager.dataSource = context.coordinator
        pager.delegate = context.coordinator
        // A tap opens the word, so it must not turn the page
        pager.gestureRecognizers.filter { $0 is UITapGestureRecognizer }.forEach { $0.isEnabled = false }
        pager.setViewControllers(context.coordinator.hosts(model.page), direction: .forward, animated: false)
        return pager
    }

    func updateUIViewController(_ pager: UIPageViewController, context: Context) {
        context.coordinator.parent = self
        guard let host = pager.viewControllers?.last as? Host else { return }
        let page = double ? Self.right(model.page) : model.page
        if host.page != page {
            guard !context.coordinator.isTurning else { return }
            let step = double ? 2 : 1, next = page == host.page + step, near = abs(page - host.page) == step
            context.coordinator.isTurning = near
            let coordinator = context.coordinator
            pager.setViewControllers(coordinator.hosts(model.page), direction: next ? .reverse : .forward, animated: near) { _ in coordinator.isTurning = false }
        } else {
            for case let one as Host in pager.viewControllers ?? [] {
                one.rootView = context.coordinator.view(one.page)
                one.view.backgroundColor = style.pagePaper(dark: theme.dark)
            }
        }
    }

    /// The right page of the two, which has an odd number.
    static func right(_ page: Int) -> Int { page % 2 == 1 ? page : page - 1 }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: Pager
        var isTurning = false
        init(_ parent: Pager) { self.parent = parent }

        func view(_ page: Int) -> LivePage {
            LivePage(model: parent.model, library: parent.library, theme: parent.theme, notes: parent.notes, page: page, style: parent.style, scale: parent.scale)
        }
        /// From left to right.
        func hosts(_ page: Int) -> [Host] {
            guard parent.double else { return [host(page)] }
            let right = Pager.right(page)
            return [host(right + 1), host(right)]
        }
        func host(_ page: Int) -> Host {
            let host = Host(rootView: view(page))
            host.page = page
            host.view.backgroundColor = parent.style.pagePaper(dark: parent.theme.dark)
            host.safeAreaRegions = []
            return host
        }
        func pageViewController(_ pager: UIPageViewController, viewControllerBefore controller: UIViewController) -> UIViewController? {
            guard let page = (controller as? Host)?.page, page < Quran.pageCount else { return nil }
            return host(page + 1)
        }
        func pageViewController(_ pager: UIPageViewController, viewControllerAfter controller: UIViewController) -> UIViewController? {
            guard let page = (controller as? Host)?.page, page > 1 else { return nil }
            return host(page - 1)
        }
        func pageViewController(_ pager: UIPageViewController, willTransitionTo pending: [UIViewController]) { isTurning = true }
        func pageViewController(_ pager: UIPageViewController, didFinishAnimating finished: Bool,
                                previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
            isTurning = false
            if completed, let host = pager.viewControllers?.last as? Host { parent.model.page = host.page }
        }
    }
}

struct ReaderView: View {
    let target: ReaderTarget
    @StateObject private var model: ReaderModel
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var theme: Theme
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var downloads: Downloads
    @EnvironmentObject private var notes: NoteStore
    @EnvironmentObject private var memory: MemoryStore
    @EnvironmentObject private var reading: ReadingStore
    @State private var opened = Date()
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Key.pageStyle, store: SharedStore.defaults) private var chosenStyle = PageStyle.uthmani
    @AppStorage(Key.tajweed) private var tajweed = false
    /// The letters of the printed mushaf come as whole words, so they can't have colours inside.
    private var style: PageStyle { tajweed && chosenStyle == .uthmani ? .garden : chosenStyle }
    @AppStorage(Key.turning) private var turning = "book"
    @AppStorage(Key.readerScale) private var scale = 1.0
    @AppStorage(Key.look, store: SharedStore.defaults) private var look = "auto"
    @State private var showsText = false
    /// An iPad on its side has room for two pages.
    @State private var wide = false
    @State private var showsAudio = false

    init(target: ReaderTarget) {
        self.target = target
        _model = StateObject(wrappedValue: ReaderModel(page: target.page, ayah: target.ayah))
    }

    var body: some View {
        // Large letters scroll up and down inside a page, which goes with sliding and not with curling
        let double = wide && scale <= 1, curls = double || (turning == "book" && scale <= 1)
        VStack(spacing: 2) {
            if !model.quiet { bar.opacity(lift > 0 ? 0 : 1).allowsHitTesting(lift == 0).accessibilityHidden(lift > 0).transition(.move(edge: .top).combined(with: .opacity)) }
            Pager(model: model, library: library, theme: theme, notes: notes, style: style, scale: scale, curls: curls, double: double)
                .id("\(curls)\(double)")
                .offset(y: -lift)
                .animation(.snappy(duration: 0.2), value: model.bar)
                .sensoryFeedback(.selection, trigger: model.bar) { _, new in new != nil }
                .sensoryFeedback(.impact, trigger: model.sheet) { _, new in new?.long == true }
            if target.isKhatm && model.page == Quran.pageCount && library.khatm != nil {
                Button {
                    library.finishKhatm()
                    dismiss()
                } label: {
                    Text(tr("finish")).font(.headline).padding(.horizontal, 28).padding(.vertical, 12)
                        .background(Color(uiColor: style.pageAccent(dark: theme.dark)), in: Capsule())
                        .foregroundStyle(Color(uiColor: style.pagePaper(dark: theme.dark)))
                }
            }
            if player.ayah != nil && !model.quiet {
                // The bar of an ayah takes its place, so there is only one bar
                PlayerBar { showsAudio = true }.padding(.horizontal, 10).padding(.bottom, 4)
                    .opacity(model.bar == nil ? 1 : 0).allowsHitTesting(model.bar == nil).accessibilityHidden(model.bar != nil)
            }
        }
        .overlay(alignment: .bottom) {
            if let chosen = model.bar {
                AyahBar(ayah: chosen.ayah, onListen: {
                    model.close()
                    player.play(from: chosen.ayah)
                }, onMeaning: {
                    model.bar = nil
                    model.sheet = chosen
                }, onNote: {
                    model.bar = nil
                    model.note = chosen
                }, onPicture: {
                    model.bar = nil
                    model.picture = chosen
                }, onClose: model.close)
                .padding(.horizontal, 10).padding(.bottom, 4)
                .transition(.opacity.combined(with: .offset(y: 14)))
            }
        }
        .animation(.snappy(duration: 0.22), value: model.bar)
        .foregroundStyle(Color(uiColor: style.pageAccent(dark: theme.dark)))
        .background(Color(uiColor: style.pagePaper(dark: theme.dark)).ignoresSafeArea())
        .statusBarHidden()
        .background { GeometryReader { box in Color.clear.onChange(of: box.size, initial: true) { _, size in wide = size.width > size.height && size.width > 900 } } }
        .animation(.easeInOut(duration: 0.25), value: model.quiet)
        .onChange(of: model.quiet) { _, quiet in UIApplication.shared.isIdleTimerDisabled = quiet }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            if Date().timeIntervalSince(opened) > 20 { reading.read(model.page) }
        }
        .sheet(item: $model.note, onDismiss: { model.selected = nil }) { chosen in
            NoteSheet(ayah: chosen.ayah).environmentObject(notes)
                .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
                .presentationDetents([.height(400), .large]).presentationDragIndicator(.visible)
        }
        .sheet(item: $model.picture, onDismiss: { model.selected = nil }) { chosen in
            PictureSheet(ayah: chosen.ayah).environmentObject(theme)
                .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $model.sheet, onDismiss: { model.selected = nil }) { selection in
            WordSheet(selection: selection, onListen: {
                model.sheet = nil
                player.play(from: selection.ayah)
            }, onOpen: { ayah in
                model.sheet = nil
                model.page = Quran.page(of: ayah)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { model.selected = Selection(ayah: ayah, word: nil) }
            })
            .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
            .environmentObject(router)
            .environmentObject(player)
            .environmentObject(memory)
            .environmentObject(library)
            .environmentObject(theme)
            .presentationDetents([.fraction(0.72), .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showsText) { textOptions.environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight) }
        .sheet(isPresented: $showsAudio) {
            AudioOptions(ayah: player.ayah ?? Quran.pageStarts[model.page - 1])
                .environmentObject(player)
                .environmentObject(downloads)
                .environmentObject(theme)
                .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            library.lastPage = model.page
            follow()
        }
        .onChange(of: player.ayah) { follow() }
        .onChange(of: model.testing) { model.close() }
        .onChange(of: model.page) { old, new in
            // A page counts as read when one turns on from it
            if (new == old + 1 || (wide && new == old + 2)) && Date().timeIntervalSince(opened) > 3 { reading.read(old); if wide && new == old + 2 { reading.read(old + 1) } }
            opened = .now
            if model.bar != nil { model.close() }
            library.lastPage = new
            if target.isKhatm, new == old + 1, let khatm = library.khatm, old == khatm.page + 1 { library.khatm?.page = old }
        }
    }

    /// The page goes up a little when the bar would cover an ayah at its end.
    private var lift: CGFloat {
        guard model.bar?.low == true else { return 0 }
        return player.ayah != nil && !model.quiet ? 26 : 86
    }

    /// Marks the ayah that is heard, and turns to its page.
    private func follow() {
        model.reading = player.ayah.map { Selection(ayah: $0, word: nil) }
        if let ayah = player.ayah, player.isPlaying {
            let page = Quran.page(of: ayah)
            if page != model.page { model.page = page }
        }
    }

    private var bar: some View {
        HStack(spacing: 8) {
            button("xmark", tr("close")) { dismiss() }
            Spacer(minLength: 0)
            if model.testing {
                Text(tr("testHint")).font(.footnote.weight(.medium)).lineLimit(1).minimumScaleFactor(0.6)
            } else if target.isKhatm, let khatm = library.khatm {
                Text(khatm.leftToday == 0 ? tr("doneToday") : say("\(tr("today")): \(num(khatm.leftToday)) \(tr("left"))"))
                    .font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            Spacer(minLength: 0)
            // While one listens the player has this button
            if player.ayah == nil { button("play.fill", tr("listen")) { player.play(from: Quran.pageStarts[model.page - 1]) } }
            if model.testing { button("eye", tr("test")) { model.testing = false } }
            button(library.ribbon == model.page ? "bookmark.fill" : "bookmark", tr(library.ribbon == model.page ? "removePlace" : "setPlace"),
                   color: library.ribbon == model.page ? .softRed : nil) {
                library.ribbon = library.ribbon == model.page ? 0 : model.page
            }
            Menu {
                Button { showsText = true } label: { Label(tr("textSize"), systemImage: "textformat.size") }
                Button {
                    model.close()
                    model.quiet = true
                } label: { Label(tr("quiet"), systemImage: "rectangle.expand.vertical") }
                Button { model.testing.toggle() } label: { Label(tr("test"), systemImage: model.testing ? "eye" : "eye.slash") }
            } label: { circle("ellipsis") }
            .accessibilityLabel(tr("more"))
        }
        .padding(.horizontal, 12)
        .sensoryFeedback(.impact, trigger: library.ribbon)
    }

    private var textOptions: some View {
        VStack(spacing: 22) {
            ScaleSlider(scale: $scale)
            Picker(tr("look"), selection: $look) {
                Text(tr("auto")).tag("auto")
                Text(tr("light")).tag("light")
                Text(tr("dark")).tag("dark")
            }
            .pickerStyle(.segmented)
            Picker(tr("turning"), selection: $turning) {
                Text(tr("book")).tag("book")
                Text(tr("slide")).tag("slide")
            }
            .pickerStyle(.segmented)
            .disabled(scale > 1)
            Toggle(isOn: $tajweed.animation()) { Text(tr("tajweed")).font(.headline) }
            if tajweed { TajweedLegend() }
        }
        .padding(24)
        .onChange(of: look) { theme.update() }
        .presentationDetents([.height(tajweed ? 430 : 300)])
        .presentationDragIndicator(.visible)
        .presentationBackgroundInteraction(.enabled)
    }

    private func button(_ icon: String, _ label: String, color: Color? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) { circle(icon, color: color) }.accessibilityLabel(label)
    }
    private func circle(_ icon: String, color: Color? = nil) -> some View {
        Image(systemName: icon).font(.system(size: 15, weight: .semibold)).frame(width: 38, height: 38)
            .foregroundStyle(color ?? Color(uiColor: style.pageAccent(dark: theme.dark)))
            .background(Color(uiColor: style.pageAccent(dark: theme.dark)).opacity(0.12), in: Circle())
            .contentShape(Circle())
    }
}

/// What one can do with the ayah that was tapped.
private struct AyahBar: View {
    let ayah: Int
    let onListen: () -> Void
    let onMeaning: () -> Void
    let onNote: () -> Void
    let onPicture: () -> Void
    let onClose: () -> Void
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var notes: NoteStore
    @EnvironmentObject private var player: Player
    @State private var copied = false

    var body: some View {
        let one = Quran.all[ayah - 1], saved = library.saved.contains(ayah)
        VStack(spacing: 8) {
            HStack {
                Text(one.reference).font(.footnote.weight(.semibold))
                Spacer()
                if let heard = player.ayah {
                    // The player, made small
                    Button { player.toggle() } label: {
                        HStack(spacing: 6) {
                            if player.isLoading { ProgressView().controlSize(.mini).tint(Color.mintAccent) } else { Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.caption2) }
                            Text(say("\(player.title.components(separatedBy: " (")[0]) · \(num(Quran.all[heard - 1].number))")).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .foregroundStyle(Color.mintAccent)
                        .padding(.horizontal, 12).frame(height: 30).background(Color.mintAccent.opacity(0.16), in: Capsule()).contentShape(Capsule())
                    }
                    .accessibilityLabel(tr(player.isPlaying ? "pause" : "listen"))
                } else { Text(tr("holdHint")).font(.caption2).opacity(0.7).lineLimit(1).minimumScaleFactor(0.7) }
                Button(action: onClose) { Image(systemName: "xmark").font(.caption.bold()).frame(width: 28, height: 28).background(.white.opacity(0.14), in: Circle()) }
                    .accessibilityLabel(tr("close"))
            }
            .padding(.horizontal, 6)
            HStack(spacing: 2) {
                Button(action: onListen) { item("play.fill", "listen") }
                Button(action: onMeaning) { item("text.book.closed.fill", "meaningShort") }
                Button {
                    UIPasteboard.general.string = one.shareText
                    copied = true
                } label: { item(copied ? "checkmark" : "doc.on.doc", copied ? "copied" : "copy", on: copied) }
                Button { library.toggle(ayah) } label: { item(saved ? "bookmark.fill" : "bookmark", "save", on: saved) }
                Button(action: onNote) { item(notes.notes[ayah] == nil ? "pencil.line" : "pencil.circle.fill", "note", on: notes.notes[ayah] != nil) }
                Menu {
                    ShareLink(item: one.shareText) { Label(tr("asText"), systemImage: "text.alignright") }
                    Button(action: onPicture) { Label(tr("asPicture"), systemImage: "photo") }
                } label: { item("square.and.arrow.up", "send") }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .padding(10)
        .background(Color(red: 0.05, green: 0.21, blue: 0.21).opacity(0.94), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
        .frame(maxWidth: 480)
        .onChange(of: ayah) { copied = false }
    }
    private func item(_ icon: String, _ title: String, on: Bool = false) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 18, weight: .medium)).frame(height: 22)
            Text(tr(title)).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .foregroundStyle(on ? Color.mintAccent : .white)
        .frame(maxWidth: .infinity, minHeight: 50).contentShape(Rectangle())
    }
}

/// The word that was tapped, its short meaning, and what one can do with its ayah.
struct WordSheet: View {
    let selection: Selection
    let onListen: () -> Void
    let onOpen: (Int) -> Void
    @EnvironmentObject private var library: Library
    @State private var copied = false

    var body: some View {
        let ayah = Quran.all[selection.ayah - 1]
        let tokens = ayah.text.split(separator: " ").filter(isWord)
        let word = selection.word.flatMap { tokens.indices.contains($0) ? String(tokens[$0]) : nil }
        let root = selection.word.flatMap { Dictionary9.root(ofWord: $0, ayah: selection.ayah) }
        NavigationStack {
            ScrollView { VStack(spacing: 14) {
                HStack(alignment: .center) {
                    Text(word ?? ayah.surahTitle).font(word == nil ? .title2.bold() : AyahFont.quran.font(size: 30)).lineLimit(1)
                    Spacer()
                    if let root { Text(say("\(tr("root")): \(Dictionary9.spaced(root))")).font(.subheadline).foregroundStyle(.secondary) }
                }
                if let root {
                    NavigationLink { EntryView(root: root, word: word, onOpen: onOpen) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            if !Dictionary9.roots[root].gist.isEmpty {
                                Text("مقاييس اللغة · ابن فارس").font(.caption).foregroundStyle(.secondary).frame(minHeight: 32)
                                Text(Dictionary9.roots[root].gist).font(.headline).multilineTextAlignment(.leading).lineLimit(3)
                            }
                            Text(tr("allBooks")).font(.subheadline.weight(.semibold)).foregroundStyle(.tint)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .topTrailing) {
                        if !Dictionary9.roots[root].gist.isEmpty {
                            CopyButton("\(word ?? Dictionary9.spaced(root)): \(Dictionary9.roots[root].gist)\nمقاييس اللغة · ابن فارس").padding(10)
                        }
                    }
                } else if word != nil {
                    Text(tr("noRoot")).font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                }
                if word == nil { AyahText(text: ayah.text, size: 23).padding(16).background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous)) }
                UnderstandView(ayah: selection.ayah, word: selection.word, onOpen: onOpen)
                HStack(spacing: 10) {
                    action("play.fill", tr("listen"), run: onListen)
                    action(copied ? "checkmark" : "doc.on.doc", tr(copied ? "copied" : "copy")) {
                        UIPasteboard.general.string = ayah.shareText
                        copied = true
                    }
                    action(library.saved.contains(ayah.id) ? "bookmark.fill" : "bookmark", tr("save")) { library.toggle(ayah.id) }
                    ShareLink(item: ayah.shareText) { label("square.and.arrow.up", tr("share")) }.buttonStyle(.plain)
                }
                NavigationLink { MemorizeView(start: selection.ayah) } label: {
                    Label(tr("memorize"), systemImage: "brain.head.profile").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 46)
                        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                Text(ayah.reference).font(.footnote).foregroundStyle(.secondary)
            }
            .padding(20)
            .padding(.top, 8) }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func action(_ icon: String, _ title: String, run: @escaping () -> Void) -> some View {
        Button(action: run) { label(icon, title) }.buttonStyle(.plain)
    }
    private func label(_ icon: String, _ title: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 18, weight: .medium)).frame(height: 22)
            Text(title).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: 58)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
    }
}
