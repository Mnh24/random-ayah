import SwiftUI
import UIKit

final class ReaderModel: ObservableObject {
    @Published var page: Int
    @Published var selected: Selection?
    @Published var testing = false { didSet { shown = [] } }
    @Published var shown: Set<Int> = []
    @Published var sheet: Selection?

    init(page: Int, ayah: Int?) {
        self.page = min(max(page, 1), Quran.pageCount)
        selected = ayah.map { Selection(ayah: $0, word: nil) }
    }
    func tap(_ selection: Selection) {
        if testing {
            if shown.contains(selection.ayah) { shown.remove(selection.ayah) } else { shown.insert(selection.ayah) }
        } else {
            selected = selection
            sheet = selection
        }
    }
}

private struct LivePage: View {
    @ObservedObject var model: ReaderModel
    let page: Int
    let style: PageStyle
    var body: some View {
        MushafPage(page: page, style: style, selected: model.selected, hidden: model.testing, shown: model.shown, onTap: model.tap)
            .padding(.horizontal, 8)
    }
}

/// Turns pages like a mushaf: the next page comes from the left, in each language.
private struct Pager: UIViewControllerRepresentable {
    @ObservedObject var model: ReaderModel
    let style: PageStyle

    final class Host: UIHostingController<LivePage> { var page = 1 }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pager = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
        pager.view.semanticContentAttribute = .forceLeftToRight
        pager.dataSource = context.coordinator
        pager.delegate = context.coordinator
        pager.setViewControllers([context.coordinator.host(model.page)], direction: .forward, animated: false)
        return pager
    }

    func updateUIViewController(_ pager: UIPageViewController, context: Context) {
        context.coordinator.parent = self
        if let host = pager.viewControllers?.first as? Host, host.page != model.page {
            pager.setViewControllers([context.coordinator.host(model.page)], direction: .forward, animated: false)
        }
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: Pager
        init(_ parent: Pager) { self.parent = parent }

        func host(_ page: Int) -> Host {
            let host = Host(rootView: LivePage(model: parent.model, page: page, style: parent.style))
            host.page = page
            host.view.backgroundColor = .clear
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
        func pageViewController(_ pager: UIPageViewController, didFinishAnimating finished: Bool,
                                previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
            if completed, let host = pager.viewControllers?.first as? Host { parent.model.page = host.page }
        }
    }
}

struct ReaderView: View {
    let target: ReaderTarget
    @StateObject private var model: ReaderModel
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Key.pageStyle, store: SharedStore.defaults) private var style = PageStyle.royal

    init(target: ReaderTarget) {
        self.target = target
        _model = StateObject(wrappedValue: ReaderModel(page: target.page, ayah: target.ayah))
    }

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                button("xmark", tr("close")) { dismiss() }
                Spacer()
                if model.testing {
                    Text(tr("testHint")).font(.footnote.weight(.medium))
                } else if target.isKhatm, let khatm = library.khatm {
                    Text(khatm.leftToday == 0 ? tr("doneToday") : "\(tr("today")): \(num(khatm.leftToday)) \(tr("left"))").font(.footnote.weight(.semibold))
                }
                Spacer()
                button(model.testing ? "eye" : "eye.slash", tr("test")) { model.testing.toggle() }
            }
            .padding(.horizontal, 14)
            Pager(model: model, style: style)
            if target.isKhatm && model.page == Quran.pageCount && library.khatm != nil {
                Button {
                    library.finishKhatm()
                    dismiss()
                } label: {
                    Text(tr("finish")).font(.headline).padding(.horizontal, 28).padding(.vertical, 12)
                        .background(Color(uiColor: style.accent), in: Capsule())
                        .foregroundStyle(Color(uiColor: style.paper))
                }
            }
        }
        .foregroundStyle(Color(uiColor: style.accent))
        .background(Color(uiColor: style.paper).ignoresSafeArea())
        .statusBarHidden()
        .sheet(item: $model.sheet, onDismiss: { model.selected = nil }) { selection in
            WordSheet(selection: selection)
                .environmentObject(library)
                .presentationDetents([.height(340), .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear { library.lastPage = model.page }
        .onChange(of: model.page) { old, new in
            library.lastPage = new
            if target.isKhatm, new == old + 1, let khatm = library.khatm, old == khatm.page + 1 { library.khatm?.page = old }
        }
    }

    private func button(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).frame(width: 40, height: 40)
                .background(Color(uiColor: style.accent).opacity(0.12), in: Circle())
        }
        .accessibilityLabel(label)
    }
}

/// The word that was tapped, its short meaning, and what one can do with its ayah.
struct WordSheet: View {
    let selection: Selection
    @EnvironmentObject private var library: Library
    @State private var copied = false

    var body: some View {
        let ayah = Quran.all[selection.ayah - 1]
        let tokens = ayah.text.split(separator: " ").filter(isWord)
        let word = selection.word.flatMap { tokens.indices.contains($0) ? String(tokens[$0]) : nil }
        let root = selection.word.flatMap { Dictionary9.root(ofWord: $0, ayah: selection.ayah) }
        NavigationStack {
            VStack(spacing: 14) {
                HStack(alignment: .center) {
                    Text(word ?? ayah.surahTitle).font(word == nil ? .title2.bold() : AyahFont.quran.font(size: 30)).lineLimit(1)
                    Spacer()
                    if let root { Text("\(tr("root")): \(Dictionary9.spaced(root))").font(.subheadline).foregroundStyle(.secondary) }
                }
                if let root {
                    NavigationLink { EntryView(root: root, word: word) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            if !Dictionary9.roots[root].gist.isEmpty {
                                Text("مقاييس اللغة · ابن فارس").font(.caption).foregroundStyle(.secondary)
                                Text(Dictionary9.roots[root].gist).font(.headline).multilineTextAlignment(.leading).lineLimit(3)
                            }
                            Text(tr("allBooks")).font(.subheadline.weight(.semibold)).foregroundStyle(.tint)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else if word != nil {
                    Text(tr("noRoot")).font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack(spacing: 10) {
                    action(copied ? "checkmark" : "doc.on.doc", tr(copied ? "copied" : "copy")) {
                        UIPasteboard.general.string = ayah.shareText
                        copied = true
                    }
                    action(library.saved.contains(ayah.id) ? "bookmark.fill" : "bookmark", tr("save")) { library.toggle(ayah.id) }
                    ShareLink(item: ayah.shareText) { label("square.and.arrow.up", tr("share")) }.buttonStyle(.plain)
                }
                Text(ayah.reference).font(.footnote).foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            .padding(20)
            .padding(.top, 8)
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
