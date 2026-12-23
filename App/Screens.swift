import SwiftUI
import UserNotifications
import WidgetKit

// MARK: - The index of the Quran

struct IndexView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var router: Router
    @State private var part = 0
    @State private var query = ""
    @State private var found: [Int] = []
    /// "text" or "meaning": where to search.
    @State private var place = "text"
    @State private var meanings: [Int: String] = [:]
    @EnvironmentObject private var notes: NoteStore
    @EnvironmentObject private var memory: MemoryStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        TextField(tr("search"), text: $query).autocorrectionDisabled()
                    }
                    .padding(.horizontal, 16).frame(height: 48).plate(24)
                    if !query.isEmpty { Segments(items: [("text", tr("inText")), ("meaning", tr("inMeaning"))], chosen: $place) }
                    if query.isEmpty { browse } else { LazyVStack(spacing: 10) { results } }
                }
                .padding(16)
            }
            .background { Backdrop() }
            .navigationTitle(tr("quran"))
        }
        .task(id: query + place) {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let text = query, inMeaning = place == "meaning"
            let result = await Task.detached {
                let list = Array((inMeaning ? Meanings.search(text) : Search.ayat(matching: text)).prefix(200))
                return (list, inMeaning ? Dictionary(uniqueKeysWithValues: list.map { ($0, Meanings.of($0)?.text ?? "") }) : [:])
            }.value
            if text == query { (found, meanings) = result }
        }
    }

    @ViewBuilder private var browse: some View {
        Picker("", selection: $part) {
            Text(tr("surah")).tag(0)
            Text(tr("juz")).tag(1)
            Text(tr("saved")).tag(2)
        }
        .pickerStyle(.segmented)
        if library.ribbon > 0 && part != 2 {
            Button { router.reader = ReaderTarget(page: library.ribbon) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tr("place")).font(.headline)
                        Text(say("\(tr("page")) \(num(library.ribbon))")).font(.subheadline).opacity(0.9)
                    }
                    Spacer()
                    Text(Quran.surahNames[Quran.all[Quran.pageStarts[library.ribbon - 1] - 1].surah - 1]).font(.title3.bold())
                }
                .foregroundStyle(.white)
                .padding(16)
                .modifier(RedGlass())
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        if library.lastPage > 0 && library.lastPage != library.ribbon && part != 2 {
            Button { router.reader = ReaderTarget(page: library.lastPage) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tr("continue")).font(.caption)
                        Text(say("\(tr("page")) \(num(library.lastPage))")).font(.headline)
                    }
                    Spacer()
                    Text(Quran.surahNames[Quran.all[Quran.pageStarts[library.lastPage - 1] - 1].surah - 1]).font(.title3.bold())
                }
                .padding(16)
                .background(Color.mintAccent.opacity(0.18), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        if part == 0 {
            card {
                row("brain.head.profile", 0x1FAE86, tr("memorize"), memory.due.isEmpty ? "" : num(memory.due.count)) { MemorizeView() }
                line
                row("tag.fill", 0xE39A45, tr("topics")) { TopicsView { router.open(ayah: $0) } }
                line
                row("sparkle", 0x5B6FD6, tr("ayahForYou")) { AyahView().navigationTitle(tr("ayahForYou")).navigationBarTitleDisplayMode(.inline) }
            }
        }
        // Each part is a list of its own. In one list the rows of the surahs stayed when the juz were chosen.
        switch part {
        case 0: LazyVStack(spacing: 10) { ForEach(1...114, id: \.self) { surahRow($0) } }.id("surahs")
        case 1:
            LazyVStack(spacing: 10) {
                ForEach(1...30, id: \.self) { juz in
                    let first = Quran.all[Quran.juzStarts[juz - 1] - 1]
                    row(juz, say("\(tr("juzOne")) \(num(juz))"), first.reference, Quran.page(of: first.id)) { router.open(ayah: first.id) }
                }
            }
            .id("juz")
        default:
            LazyVStack(spacing: 10) {
                if !notes.notes.isEmpty {
                    Text(tr("myNotes")).font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                    ForEach(notes.notes.keys.sorted(), id: \.self) { ayahRow($0) }
                    if !library.saved.isEmpty { Text(tr("saved")).font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6) }
                }
                if library.saved.isEmpty && notes.notes.isEmpty { Text(tr("noSaved")).foregroundStyle(.secondary).padding(.top, 40) }
                ForEach(library.saved, id: \.self) { ayahRow($0) }
            }
            .id("saved")
        }
    }

    @ViewBuilder private var results: some View {
        let plain = Search.plain(query), latin = query.lowercased()
        let digits = query.map { c in c.wholeNumberValue.map(String.init) ?? String(c) }.joined()
        let numbers = digits.split(whereSeparator: { ":：-/".contains($0) }).compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        let surahs = (1...114).filter { matches($0, plain: plain, latin: latin, numbers: numbers) }
        if numbers.count == 2, let ayah = Quran.ayah(surah: numbers[0], number: numbers[1]) { ayahRow(ayah.id) }
        if numbers.count == 1, (1...Quran.pageCount).contains(numbers[0]) {
            row(numbers[0], say("\(tr("page")) \(num(numbers[0]))"), Quran.all[Quran.pageStarts[numbers[0] - 1] - 1].surahTitle, numbers[0]) {
                router.reader = ReaderTarget(page: numbers[0])
            }
        }
        if place == "text" { ForEach(surahs, id: \.self) { surahRow($0) } }
        ForEach(found, id: \.self) { ayahRow($0) }
        if (surahs.isEmpty || place == "meaning") && found.isEmpty && numbers.isEmpty { Text(tr("noResults")).foregroundStyle(.secondary).padding(.top, 20) }
    }

    private func matches(_ surah: Int, plain: String, latin: String, numbers: [Int]) -> Bool {
        if numbers.count == 1 && numbers[0] == surah { return true }
        if !plain.isEmpty && Search.plain(Quran.surahNames[surah - 1]).contains(plain) { return true }
        return latin.count > 1 && Quran.surahs[surah - 1].latin.lowercased().contains(latin)
    }

    private func surahRow(_ surah: Int) -> some View {
        let info = Quran.surahs[surah - 1]
        return row(surah, Language.current == .en ? info.latin : Quran.surahNames[surah - 1],
                   say("\(tr(info.isMeccan ? "meccan" : "medinan")) · \(num(info.count)) \(tr("ayat"))"), Quran.page(of: info.firstAyah)) {
            router.reader = ReaderTarget(page: Quran.page(of: info.firstAyah))
        }
        .overlay(alignment: .trailing) {
            NavigationLink { SurahPage(surah: surah) } label: {
                Image(systemName: "info.circle").font(.system(size: 19)).foregroundStyle(Color.mintAccent).frame(width: 44, height: 50).contentShape(Rectangle())
            }
            .buttonStyle(.plain).padding(.trailing, 46).accessibilityLabel(tr("aboutSurah"))
        }
    }
    private func row(_ number: Int, _ title: String, _ detail: String, _ page: Int, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(num(number)).font(.subheadline.weight(.semibold)).frame(width: 38, height: 38).background(.white.opacity(0.15), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    Text(detail).font(.caption).foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                Text(num(page)).font(.subheadline).foregroundStyle(.white.opacity(0.75))
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    private func ayahRow(_ id: Int) -> some View {
        Button { router.open(ayah: id) } label: {
            VStack(alignment: .leading, spacing: 0) {
                AyahText(text: Quran.all[id - 1].text, marked: place == "meaning" || query.isEmpty ? nil : Highlight.ayah(Quran.all[id - 1].text, query), size: 21)
                if place == "meaning" && !query.isEmpty, let meaning = meanings[id] {
                    Text(Highlight.text(meaning, query)).font(.subheadline).lineSpacing(3).multilineTextAlignment(.leading).foregroundStyle(.white.opacity(0.85)).padding(.bottom, 8)
                }
                if query.isEmpty, let note = notes.notes[id] {
                    HStack(alignment: .top, spacing: 8) {
                        if let color = note.color { Circle().fill(rgb(NoteStore.colors[min(color, 3)])).frame(width: 12, height: 12).padding(.top, 4) }
                        if !note.text.isEmpty { Text(note.text).font(.subheadline).multilineTextAlignment(.leading) }
                    }
                    .padding(.bottom, 8)
                }
                Text(Quran.all[id - 1].reference).font(.caption).foregroundStyle(Color.mintAccent)
            }
            .environment(\.layoutDirection, .rightToLeft)
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(tr("copy"), systemImage: "doc.on.doc") { UIPasteboard.general.string = Quran.all[id - 1].shareText }
            Button(tr("save"), systemImage: "bookmark") { library.toggle(id) }
        }
    }
}

// MARK: - Khatm

struct KhatmView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var router: Router
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 390
    @AppStorage("kahfOn") private var kahfOn = false
    @State private var choosing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    GoalCard()
                    if let khatm = library.khatm { current(khatm) } else { KhatmChoices { start($0) } }
                    VStack(spacing: 14) {
                        Toggle(tr("reminder"), isOn: $reminderOn)
                        if reminderOn {
                            DatePicker("", selection: time, displayedComponents: .hourAndMinute).labelsHidden()
                        }
                        Divider()
                        Toggle(tr("kahf"), isOn: $kahfOn)
                    }
                    .padding(16).plate()
                    if !library.finished.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack { Text(tr("finished")).font(.headline); Spacer(); Text(num(library.finished.count)).font(.headline) }
                            ForEach(library.finished, id: \.self) { Text($0, format: .dateTime.day().month().year()).font(.subheadline).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16).plate()
                    }
                    if library.khatm != nil { Button(tr("newKhatm")) { choosing = true }.padding(.top, 4) }
                }
                .padding(16)
            }
            .background { Backdrop() }
            .navigationTitle(tr("khatm"))
            .sheet(isPresented: $choosing) {
                VStack(spacing: 16) {
                    Text(tr("newKhatmAsk")).font(.headline)
                    KhatmChoices { start($0); choosing = false }
                }
                .padding(20)
                .presentationDetents([.medium, .large])
            }
        }
        .onChange(of: "\(reminderOn)\(reminderMinutes)\(kahfOn)") { schedule() }
    }

    private func start(_ days: Int) { library.khatm = Khatm(start: .now, days: days) }

    private func current(_ khatm: Khatm) -> some View {
        VStack(spacing: 14) {
            VStack(spacing: 12) {
                ZStack {
                    Circle().stroke(.white.opacity(0.18), lineWidth: 16)
                    Circle().trim(from: 0, to: khatm.share).stroke(Color.mintAccent, style: StrokeStyle(lineWidth: 16, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text("\(num(Int(khatm.share * 100)))\(percentSign)").font(.system(size: 42, weight: .bold))
                        Text(say("\(num(khatm.page)) \(tr("of")) \(num(Quran.pageCount)) \(tr("pages"))")).font(.subheadline)
                    }
                }
                .frame(width: 200, height: 200)
                .padding(8)
                Text(say("\(tr("day")) \(num(khatm.dayNumber)) \(tr("of")) \(num(khatm.days))"))
            }
            .frame(maxWidth: .infinity).padding(18).plate()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(say("\(tr("today")): \(tr("page")) \(num(khatm.todayFirst)) \(tr("to")) \(num(khatm.todayLast))")).font(.headline)
                    Spacer()
                    if khatm.leftToday > 0 { Text(say("\(num(khatm.leftToday)) \(tr("left"))")).foregroundStyle(Color.mintAccent) }
                }
                if khatm.leftToday == 0 { Label(tr("doneToday"), systemImage: "checkmark.circle.fill").foregroundStyle(Color.mintAccent) }
                MainButton(title: say("\(tr("continueFrom")) \(num(min(khatm.page + 1, Quran.pageCount)))")) {
                    router.reader = ReaderTarget(page: min(khatm.page + 1, Quran.pageCount), isKhatm: true)
                }
                Stepper(say("\(tr("readUpTo")) \(num(khatm.page))"), value: Binding(get: { library.khatm?.page ?? 0 }, set: { library.khatm?.page = $0 }), in: 0...Quran.pageCount)
                    .font(.subheadline)
            }
            .padding(18).plate()
        }
    }

    private var time: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now },
                set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            reminderMinutes = (parts.hour ?? 6) * 60 + (parts.minute ?? 30)
        })
    }

    private func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily", "kahf"])
        guard reminderOn || kahfOn else { return }
        let wantsDaily = reminderOn, wantsKahf = kahfOn, minutes = reminderMinutes
        center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
            guard allowed else {
                DispatchQueue.main.async { reminderOn = false; kahfOn = false }
                return
            }
            func add(_ id: String, _ body: String, _ when: DateComponents) {
                let content = UNMutableNotificationContent()
                content.title = "القرآن الكريم"
                content.body = body
                content.sound = .default
                center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
            }
            if wantsDaily { add("daily", tr("reminderBody"), DateComponents(hour: minutes / 60, minute: minutes % 60)) }
            if wantsKahf { add("kahf", tr("kahfBody"), DateComponents(hour: 9, minute: 0, weekday: 6)) }
        }
    }
}

struct KhatmChoices: View {
    var chosen: Int?
    let action: (Int) -> Void
    var body: some View {
        VStack(spacing: 12) {
            ForEach([30, 60, 15, 7], id: \.self) { days in
                let pages = Int((Double(Quran.pageCount) / Double(days)).rounded(.up))
                ChoiceRow(title: say("\(num(days)) \(tr("days"))"), detail: say("\(tr("aboutPages")) \(num(pages)) \(tr("perDay"))"), selected: chosen == days) { action(days) }
            }
        }
    }
}

struct ChoiceRow: View {
    let title: String
    let detail: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.weight(.semibold))
                    if !detail.isEmpty { Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.8)) }
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(selected ? Color.mintAccent : .white.opacity(0.5))
            }
            .padding(18)
            .background(selected ? Color.mintAccent.opacity(0.2) : .white.opacity(0.1), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(selected ? Color.mintAccent : .white.opacity(0.2)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - One ayah and one word

struct AyahView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var router: Router
    @State private var skip = 0
    @State private var copied = 0
    @AppStorage(Key.minutes, store: SharedStore.defaults) private var minutes = 10
    @AppStorage(Key.font, store: SharedStore.defaults) private var font = AyahFont.quran
    @AppStorage(Key.textSize, store: SharedStore.defaults) private var textSize = 1.0
    @AppStorage(Key.showHijri, store: SharedStore.defaults) private var showHijri = false
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var hijriOffset = 0
    private let ayat = Quran.shuffled()

    /// A word of this ayah that has a meaning, another one at each change.
    private func word(of ayah: Ayah, slot: Int) -> QuranWord? {
        let tokens = ayah.text.split(separator: " ").filter(isWord)
        let known = tokens.indices.compactMap { i in Dictionary9.root(ofWord: i, ayah: ayah.id).map { (i, $0) } }
            .filter { !Dictionary9.roots[$0.1].gist.isEmpty }
        guard !known.isEmpty else { return nil }
        let (i, root) = Quran.pick(known, slot: slot)
        return QuranWord(text: String(tokens[i]), root: root, meaning: Dictionary9.roots[root].gist, surah: ayah.surah, ayah: ayah.number)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { context in
            let slot = Quran.slot(at: context.date, minutes: minutes) + skip
            let ayah = Quran.pick(ayat, slot: slot)
            page(ayah, word(of: ayah, slot: slot))
        }
        .background { Backdrop() }
    }

    private func page(_ ayah: Ayah, _ word: QuranWord?) -> some View {
        VStack(spacing: 14) {
            ViewThatFits(in: .vertical) {
                card(ayah)
                ScrollView { card(ayah) }
            }
            .frame(maxHeight: .infinity)
            if let word { Button {
                router.root = word.root
                router.tab = 3
            } label: {
                HStack(spacing: 14) {
                    Text(word.text).font(AyahFont.quran.font(size: 24)).foregroundStyle(Color.mintAccent)
                    Text(word.meaning).font(.subheadline.weight(.medium)).lineLimit(3).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                }
                .environment(\.layoutDirection, .rightToLeft)
                .padding(.horizontal, 18).padding(.vertical, 4)
                .plate(20)
            }
            .buttonStyle(.plain) }
            HStack(spacing: 10) {
                Button { withAnimation { skip += 1 } } label: {
                    Label(tr("another"), systemImage: "shuffle").font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 54).contentShape(Capsule())
                }
                .modifier(Glass(shape: Capsule()))
                round(copied == ayah.id ? "checkmark" : "doc.on.doc", tr("copy")) {
                    UIPasteboard.general.string = ayah.shareText
                    copied = ayah.id
                }
                round(library.saved.contains(ayah.id) ? "bookmark.fill" : "bookmark", tr("save")) { library.toggle(ayah.id) }
                ShareLink(item: ayah.shareText) { icon("square.and.arrow.up") }.modifier(Glass(shape: Circle())).accessibilityLabel(tr("share"))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(.white)
        .padding(18)
    }

    private func round(_ name: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { icon(name) }.modifier(Glass(shape: Circle())).accessibilityLabel(label)
    }
    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.headline).frame(width: 52, height: 52).contentShape(Circle())
    }

    private func card(_ ayah: Ayah) -> some View {
        VStack(spacing: 18) {
            if showHijri { Text(Hijri.text(for: .now, offset: hijriOffset)).font(.subheadline.weight(.medium)).opacity(0.85) }
            Text(ayah.text)
                .font(font.font(size: 32 * textSize))
                .lineSpacing(font.lineSpacing(14))
                .multilineTextAlignment(.center)
            Text(ayah.reference).font(.title3.weight(.medium)).opacity(0.85)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(24)
        .frame(maxWidth: .infinity)
        .plate(32)
        .onTapGesture { router.open(ayah: ayah.id) }
    }
}

// MARK: - First open

struct WelcomeView: View {
    @State var step: Int
    let done: () -> Void
    @EnvironmentObject private var library: Library
    @AppStorage("welcomeStep") private var savedStep = 0
    @AppStorage(Key.language, store: SharedStore.defaults) private var language = Language.ku
    @State private var days = 30

    var body: some View {
        VStack(spacing: 16) {
            switch step {
            case 0:
                head("welcome", "chooseLanguage")
                VStack(spacing: 12) {
                    ForEach(Language.allCases) { item in
                        ChoiceRow(title: item.title, detail: "", selected: item == language) { language = item }
                    }
                }
                Spacer()
            case 1:
                head("whichPage", "choosePage")
                PageStylePicker()
            case 2:
                head("whichWidget", "homeScreen")
                ScrollView { HomeStyles() }
            default:
                head("startKhatm", "chooseTime")
                KhatmChoices(chosen: days) { days = $0 }
                Spacer()
            }
            HStack(spacing: 7) {
                ForEach(0..<4, id: \.self) { i in Capsule().fill(i == step ? Color.mintAccent : .white.opacity(0.35)).frame(width: i == step ? 24 : 8, height: 8) }
            }
            MainButton(title: tr(step == 3 ? "start" : "next")) {
                if step < 3 { step += 1 } else {
                    library.khatm = Khatm(start: .now, days: days)
                    done()
                }
            }
            if step == 3 { Button(tr("notNow"), action: done) } else { Text(tr("changeLater")).font(.footnote).opacity(step == 0 ? 0 : 0.8) }
        }
        .foregroundStyle(.white)
        .padding(20)
        .background { Backdrop() }
    }

    private func head(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 6) {
            Text(tr(title)).font(.largeTitle.bold()).multilineTextAlignment(.center).minimumScaleFactor(0.7)
            Text(tr(detail)).opacity(0.85)
        }
        .padding(.top, 16)
    }
}

// MARK: - Pickers of styles

struct PageStylePicker: View {
    @AppStorage(Key.pageStyle, store: SharedStore.defaults) private var style = PageStyle.uthmani
    @EnvironmentObject private var theme: Theme
    var body: some View {
        VStack(spacing: 14) {
            preview(style, width: 340).frame(maxHeight: .infinity)
            HStack(spacing: 6) {
                ForEach(PageStyle.allCases) { item in
                    Button { style = item } label: {
                        VStack(spacing: 6) {
                            preview(item, width: 340)
                            // Only the official script has a name to show
                            Text(item == .uthmani ? item.title : " ").font(.caption).lineLimit(1).minimumScaleFactor(0.45)
                        }
                        .padding(3)
                        // The pictures take no taps themselves, so the button needs a shape that does
                        .contentShape(Rectangle())
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(item == style ? Color.mintAccent : .clear, lineWidth: 2.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.title)
                    .accessibilityAddTraits(item == style ? .isSelected : [])
                }
            }
            .frame(height: 142)
        }
    }

    /// A real page, drawn at one size and made smaller.
    private func preview(_ item: PageStyle, width: CGFloat) -> some View {
        GeometryReader { geo in
            let height = width * (item == .uthmani ? 1.78 : 1.72), scale = min(geo.size.width / width, geo.size.height / height)
            AnyPage(page: 1, style: item, dark: theme.dark, showsHead: false)
                .frame(width: width, height: height)
                .scaleEffect(scale)
                .frame(width: width * scale, height: height * scale)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(width: geo.size.width, height: geo.size.height)
                .allowsHitTesting(false)
        }
    }
}

/// The Home Screen widgets, and how to add one.
struct HomeStyles: View {
    var body: some View {
        VStack(spacing: 18) {
            HowTo(text: tr("howHome"))
            VStack(spacing: 8) {
                PrayerCard(now: PrayerNow.sample, wide: true)
                    .frame(height: 158)
                    .background { SkyView(now: PrayerNow.sample, showsArc: false) }
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                Text(tr("prayerWidget")).font(.subheadline.weight(.semibold))
                if !SharedStore.reachesWidgets { Text(tr("prayerWidgetHint")).font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center) }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 14)], spacing: 18) {
                ForEach(HomeStyle.allCases) { item in
                    VStack(spacing: 8) {
                        HomeCard(ayah: sampleAyah, style: item, size: .small)
                            .aspectRatio(1, contentMode: .fit)
                            .background { HomeBackground(style: item, size: .small) }
                            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        Text(item.title).font(.subheadline.weight(.semibold))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

extension PrayerNow {
    /// Of the chosen city, now.
    static var sample: PrayerNow {
        let s = AppSettings.load()
        return PrayerNow(date: .now, place: s.place ?? .erbil, offsets: s.offsets, hijriOffset: s.hijriOffset)
    }
}

struct LockStyles: View {
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var hijriOffset = 0
    private func sample<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 8) {
            content().foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 72).padding(10).plate(22)
            Text(tr(title)).font(.subheadline.weight(.semibold))
        }
        .accessibilityElement(children: .combine)
    }
    var body: some View {
        VStack(spacing: 18) {
            HowTo(text: tr("howLock"))
            VStack(spacing: 8) {
                LockPrayer(now: PrayerNow.sample).foregroundStyle(.white).frame(width: 160, height: 72).padding(12).plate(22)
                Text(tr("prayerWidget")).font(.subheadline.weight(.semibold))
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 14)], spacing: 18) {
                let now = PrayerNow.sample, today = Today.load()
                sample("allTimes") { LockTimes(now: now) }
                sample("zikrNow") { LockLines(icon: HourZikr(now).icon, title: tr(HourZikr(now).title), detail: tr("tapToOpen")) }
                sample("hijriRamadan") { LockLines(icon: "moon.stars.fill", title: Hijri.text(for: .now, offset: hijriOffset), detail: Hijri.ramadanText(.now, offset: hijriOffset)) }
                if let name = HolyName.of(.now) { sample("nameOfDay") { LockLines(icon: nil, title: name.name, detail: name.meaning, quran: true) } }
                sample("myPrayers") { LockRing(icon: "checkmark", value: today.prayers, total: 5).frame(width: 66, height: 66) }
                sample("todayPages") { LockRing(icon: "book.fill", value: today.read, total: today.goal).frame(width: 66, height: 66) }
            }
            HowTo(text: tr("howControls"))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 14)], spacing: 18) {
                ForEach(LockStyle.allCases) { item in
                    VStack(spacing: 8) {
                        LockCard(ayah: sampleAyah, style: item, hijri: Hijri.text(for: .now, offset: hijriOffset))
                            .foregroundStyle(.white).frame(height: 72).padding(12)
                            .plate(22)
                        Text(item.title).font(.subheadline.weight(.semibold))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

private struct HowTo: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "plus.app").font(.title2).foregroundStyle(Color.mintAccent)
            Text(text).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .plate(20)
    }
}

/// Ash-Sharh 94:6, short enough for each style.
private let sampleAyah = Quran.ayah(surah: 94, number: 6) ?? Quran.all[0]

// MARK: - More

/// A coloured picture, as in the rows of the settings.
struct Tile: View {
    let icon: String
    let color: UInt32
    var size: CGFloat = 34
    var body: some View {
        Image(systemName: icon).font(.system(size: size * 0.47, weight: .semibold)).foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(rgb(color).gradient, in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

/// Choices side by side, the chosen one in mint like the rest of the app.
struct Segments: View {
    let items: [(String, String)]
    @Binding var chosen: String
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.0) { id, title in
                Button { withAnimation(.snappy) { chosen = id } } label: {
                    Text(title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .foregroundStyle(id == chosen ? Color.deepInk : .white)
                        .background(id == chosen ? Color.mintAccent : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(id == chosen ? .isSelected : [])
            }
        }
        .padding(3)
        .background(.black.opacity(0.2), in: Capsule())
    }
}

struct MoreView: View {
    @AppStorage(Key.language, store: SharedStore.defaults) private var language = Language.ku
    @AppStorage(Key.digits, store: SharedStore.defaults) private var digits = "auto"
    @AppStorage(Key.minutes, store: SharedStore.defaults) private var minutes = 10
    @AppStorage(Key.textSize, store: SharedStore.defaults) private var textSize = 1.0
    @AppStorage(Key.showHijri, store: SharedStore.defaults) private var showHijri = false
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var hijriOffset = 0
    @AppStorage(Key.look, store: SharedStore.defaults) private var look = "auto"
    @AppStorage(Key.turning) private var turning = "book"
    @AppStorage(Key.readerScale) private var readerScale = 1.0
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: Player

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    card {
                        head("globe", 0x3A86D8, "language")
                        Segments(items: Language.allCases.map { ($0.rawValue, $0.title) },
                                 chosen: Binding(get: { language.rawValue }, set: { language = Language(rawValue: $0) ?? .ku }))
                    }
                    card {
                        head("textformat.123", 0x5B6FD6, "digits")
                        Segments(items: [("auto", tr("auto")), ("kurdish", "\(tr("digitsKurdish")) ١٢٣"), ("latin", "\(tr("digitsLatin")) 123")], chosen: $digits)
                    }
                    card {
                        head("sun.max.fill", 0xE39A45, "look")
                        Segments(items: [("auto", tr("auto")), ("light", tr("light")), ("dark", tr("dark"))], chosen: $look)
                    }
                    card {
                        head("book.fill", 0x1FAE86, "turning")
                        Segments(items: [("book", tr("book")), ("slide", tr("slide"))], chosen: $turning)
                        line
                        ScaleSlider(scale: $readerScale)
                    }
                    card {
                        row("speaker.wave.2.fill", 0xDD6F73, tr("audio"), player.title) {
                            AudioOptions(ayah: Quran.pageStarts[max(library.lastPage, 1) - 1]).navigationTitle(tr("audio")).navigationBarTitleDisplayMode(.inline)
                        }
                        line
                        row("doc.richtext.fill", 0xE39A45, tr("pageStyle")) { screen("pageStyle") { PageStylePicker().padding(16) } }
                        line
                        row("character.book.closed.fill", 0x1FAE86, tr("books")) { BooksView() }
                    }
                    card {
                        row("square.grid.2x2.fill", 0x29A6B8, tr("widgetsHome")) { screen("widgetsHome") { ScrollView { HomeStyles().padding(16) } } }
                        line
                        row("lock.fill", 0x3A86D8, tr("widgetsLock")) { screen("widgetsLock") { ScrollView { LockStyles().padding(16) } } }
                        line
                        HStack(spacing: 12) {
                            Tile(icon: "timer", color: 0xDD6F73)
                            Text(tr("timer")).font(.headline)
                            Spacer()
                            Picker("", selection: $minutes) { ForEach(Interval.choices, id: \.self) { Text(say(Interval.title($0))).tag($0) } }.labelsHidden()
                        }
                        if !SharedStore.reachesWidgets { Text(tr("noSharing")).font(.footnote).foregroundStyle(.white.opacity(0.7)) }
                    }
                    card {
                        Toggle(isOn: $showHijri) { head("moon.stars.fill", 0x5B6FD6, "hijri") }
                        HStack {
                            Text(Hijri.text(for: .now, offset: hijriOffset)).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                            Spacer()
                            Stepper(tr("adjust"), value: $hijriOffset, in: -2...2).labelsHidden()
                        }
                    }
                    card {
                        row("arrow.up.doc.fill", 0x1FAE86, tr("backup")) { BackupView() }
                    }
                    card {
                        row("info", 0x7A8794, tr("about")) { AboutView() }
                    }
                }
                .padding(16)
            }
            .background { Backdrop() }
            .navigationTitle(tr("more"))
        }
        .tint(Color.mintAccent)
        .onChange(of: "\(minutes)\(textSize)\(showHijri)\(hijriOffset)\(language.rawValue)\(digits)") {
            Courier.send()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

// The glass cards of the settings, for all screens with choices
extension View {
    var line: some View { Rectangle().fill(.white.opacity(0.14)).frame(height: 1) }
    func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) { content() }.padding(16).frame(maxWidth: .infinity).plate(26)
    }
    func head(_ icon: String, _ color: UInt32, _ title: String) -> some View {
        HStack(spacing: 12) {
            Tile(icon: icon, color: color)
            Text(tr(title)).font(.headline)
        }
    }
    func row<Target: View>(_ icon: String, _ color: UInt32, _ title: String, _ value: String = "", @ViewBuilder to target: @escaping () -> Target) -> some View {
        NavigationLink(destination: target) {
            HStack(spacing: 12) {
                Tile(icon: icon, color: color)
                Text(title).font(.headline)
                Spacer(minLength: 8)
                Text(value).font(.subheadline).foregroundStyle(Color.mintAccent).lineLimit(1)
                Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    func screen<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        content().background { Backdrop() }.navigationTitle(tr(title)).navigationBarTitleDisplayMode(.inline)
    }
}

struct AboutView: View {
    @Environment(\.openURL) private var openURL
    private let sources: [(String, String)] = [
        ("Tanzil Quran Text", "https://tanzil.net"),
        ("مجمع الملك فهد لطباعة المصحف الشريف", "https://qurancomplex.gov.sa"),
        ("EveryAyah.com", "https://everyayah.com"),
        ("تفسیری باموکی 1.1.1 · QuranEnc.com", "https://quranenc.com"),
        ("التفسير الميسر · QuranEnc.com", "https://quranenc.com"),
        ("Rowwad 1.0.22 · QuranEnc.com", "https://quranenc.com"),
        ("حصن المسلم · Seen-Arabic", "https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB"),
        ("کاتەکانی بانگ · imanikurd", "https://github.com/Abdulla090/imanikurd"),
        ("أسماء الله الحسنى · imanikurd · ویکیپیدیا", "https://ar.wikipedia.org/wiki/أسماء_الله_الحسنى".addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? "https://ar.wikipedia.org"),
        ("الأذان: عاقب عزيز · Wikimedia · CC0", "https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3"),
        ("Amiri Quran", "https://github.com/aliftype/amiri"),
        ("فەرموودەکان · HadeethEnc.com", "https://hadeethenc.com"),
        ("حصن المسلم · hisnmuslim.com", "https://www.hisnmuslim.com"),
        ("المكتبة الشاملة · OpenITI", "https://github.com/OpenITI"),
        ("Quranic Arabic Corpus", "https://corpus.quran.com"),
        ("The Quranic Treebank · NoorBayan", "https://github.com/NoorBayan/Quranic"),
        ("الموسوعة القرآنية · Quranpedia", "https://quranpedia.net"),
        ("Tajweed: cpfair/quran-tajweed", "https://github.com/cpfair/quran-tajweed"),
        ("غابة الجذور", "https://github.com/hsnsalhi/roots")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                card {
                    HStack(spacing: 14) {
                        Tile(icon: "chevron.left.forwardslash.chevron.right", color: 0x1FAE86, size: 54)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tr("developer")).font(.caption.weight(.semibold)).foregroundStyle(Color.mintAccent)
                            Text("Mohammed Nawzad").font(.title3.bold())
                            Text("Full-Stack Developer").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                        }
                    }
                    line
                    contact("globe", 0x3A86D8, tr("portfolio"), "portfolio-8f5ce.web.app", copies: "https://portfolio-8f5ce.web.app", opens: "https://portfolio-8f5ce.web.app")
                    line
                    contact("phone.fill", 0x1FAE86, "WhatsApp", "+964 771 737 7102", copies: "+9647717377102", opens: "https://wa.me/9647717377102")
                    line
                    contact("envelope.fill", 0xE39A45, tr("email"), "mohammednawzad44@gmail.com", copies: "mohammednawzad44@gmail.com", opens: "mailto:mohammednawzad44@gmail.com")
                }
                card {
                    Text(tr("sources")).font(.headline)
                    ForEach(sources, id: \.0) { name, address in
                        line
                        Button { if let url = URL(string: address) { openURL(url) } } label: {
                            HStack {
                                Text(name).font(.subheadline.weight(.medium)).multilineTextAlignment(.leading)
                                Spacer(minLength: 8)
                                Image(systemName: "arrow.up.forward").font(.caption.bold()).foregroundStyle(Color.mintAccent)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(say("\(tr("version")) \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")).font(.footnote).foregroundStyle(.white.opacity(0.6))
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("about")).navigationBarTitleDisplayMode(.inline)
    }

    /// A tap opens it, and the small button copies it.
    private func contact(_ icon: String, _ color: UInt32, _ title: String, _ shown: String, copies: String, opens: String) -> some View {
        HStack(spacing: 12) {
            Button { if let url = URL(string: opens) { openURL(url) } } label: {
                HStack(spacing: 12) {
                    Tile(icon: icon, color: color)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline)
                        Text("\u{2066}\(shown)\u{2069}").font(.subheadline).foregroundStyle(Color.mintAccent).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            CopyButton(copies)
        }
    }
}

struct BooksView: View {
    @AppStorage(Key.hiddenBooks, store: SharedStore.defaults) private var hidden = ""
    var body: some View {
        Form {
            Section {
                ForEach(Dictionary9.books) { book in
                    Toggle(isOn: binding(book.id)) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(book.title).font(.headline)
                            Text("\(book.author) · \(num(book.year))").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            } header: { Text(tr("booksHint")) }
            .listRowBackground(Color.white.opacity(0.1))
        }
        .scrollContentBackground(.hidden)
        .background { Backdrop() }
        .navigationTitle(tr("books"))
    }
    private func binding(_ id: String) -> Binding<Bool> {
        Binding(get: { !hidden.split(separator: ",").contains(Substring(id)) }, set: { on in
            var list = hidden.split(separator: ",").map(String.init).filter { $0 != id }
            if !on { list.append(id) }
            hidden = list.joined(separator: ",")
        })
    }
}

struct TasbihView: View {
    @AppStorage("tasbih") private var count = 0
    var body: some View {
        VStack(spacing: 28) {
            Button { count += 1 } label: {
                ZStack {
                    Circle().stroke(.white.opacity(0.18), lineWidth: 16)
                    Circle().trim(from: 0, to: count == 0 ? 0 : Double((count - 1) % 33 + 1) / 33)
                        .stroke(Color.mintAccent, style: StrokeStyle(lineWidth: 16, lineCap: .round)).rotationEffect(.degrees(-90))
                    Text(num(count)).font(.system(size: 80, weight: .bold)).contentTransition(.numericText()).minimumScaleFactor(0.4).padding(30)
                }
                .frame(width: 280, height: 280)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            Button(tr("reset")) { count = 0 }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sensoryFeedback(.impact, trigger: count)
        .background { Backdrop() }
        .navigationTitle(tr("tasbih"))
    }
}

/// The size of the Quran's letters, like in an e-book.
struct ScaleSlider: View {
    @Binding var scale: Double
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(tr("textSize"))
                Spacer()
                Text("\(num(Int((scale * 100).rounded())))\(percentSign)").foregroundStyle(.tint)
            }
            HStack(spacing: 12) {
                Text("أ").font(.system(size: 15, weight: .semibold))
                Slider(value: $scale, in: 1...2.2, step: 0.1).accessibilityLabel(tr("textSize"))
                Text("أ").font(.system(size: 28, weight: .semibold))
            }
        }
    }
}

/// Soft red glass, for the reading place.
struct RedGlass: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.tint(Color.softRed.opacity(0.75)).interactive(), in: shape)
        } else {
            content.background(Color.softRed.opacity(0.72), in: shape).overlay(shape.stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }
}
