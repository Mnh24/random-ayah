import CoreLocation
import SwiftUI
import WidgetKit

// MARK: - What the Daily tab keeps

/// The city of the prayer times and the minutes that the reader added.
final class PrayerStore: ObservableObject {
    @Published var place: Place? {
        didSet {
            SharedStore.defaults.set(try? JSONEncoder().encode(place), forKey: Key.place)
            changed()
        }
    }
    @Published var offsets: [Int] {
        didSet {
            SharedStore.defaults.set(offsets, forKey: Key.offsets)
            changed()
        }
    }
    init() {
        let settings = AppSettings.load()
        place = settings.place
        offsets = settings.offsets.count == 6 ? settings.offsets : Array(repeating: 0, count: 6)
    }
    func reload() {
        let fresh = PrayerStore()
        place = fresh.place
        offsets = fresh.offsets
    }
    private func changed() {
        Courier.send()
        WidgetCenter.shared.reloadAllTimelines()
        Notify.plan()
    }
}

enum DailyPage: Hashable { case zikr(ZikrSet), qibla, tasbih, reminders, cities, minutes, tracker, missed, miras, heirs, shares, names, night, hijri, fasting, duas, hadith, zakat, learn, pilgrim, janazah, mosques, kids }

/// Where the iPhone is and which way it points.
final class Locator: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var place: Place?
    @Published var heading: Double?
    @Published var unsure = false
    @Published var denied = false
    @Published var searching = false
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    var hasCompass: Bool { CLLocationManager.headingAvailable() }

    func find() {
        searching = true
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() } else { locationManagerDidChangeAuthorization(manager) }
    }
    func startCompass() {
        manager.headingFilter = 1
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        // True north needs the place
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }
    func stopCompass() {
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .denied, .restricted:
            denied = true
            searching = false
        case .notDetermined: break
        default:
            denied = false
            if searching { manager.requestLocation() }
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let here = locations.last?.coordinate, searching else { return }
        searching = false
        guard var found = Place.near(lat: here.latitude, lng: here.longitude) else { return }
        guard found.id == "here" else { place = found; return }
        found.ku = "شوێنی من"
        found.ar = "موقعي"
        found.en = "My location"
        let locale = Locale(identifier: Language.current == .en ? "en" : "ar")
        CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: here.latitude, longitude: here.longitude), preferredLocale: locale) { marks, _ in
            if let name = marks?.first?.locality {
                found.ku = name
                found.ar = name
                found.en = name
            }
            DispatchQueue.main.async { self.place = found }
        }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { searching = false }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading new: CLHeading) {
        heading = new.trueHeading >= 0 ? new.trueHeading : new.magneticHeading
        unsure = new.headingAccuracy < 0 || new.headingAccuracy > 25
    }
}

// MARK: - The tab

struct DailyView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var prayer: PrayerStore
    @EnvironmentObject private var zikr: ZikrStore
    @EnvironmentObject private var worship: WorshipStore
    @ObservedObject private var adhan = Adhan.shared
    @StateObject private var locator = Locator()
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var hijriOffset = 0
    @AppStorage("adhanOn") private var adhanOn = false
    @AppStorage("popupOn") private var popupOn = false
    @AppStorage("nightOn") private var nightOn = false
    @AppStorage("hadithOn") private var hadithOn = false
    /// Only for pictures in tests.
    private let test = UserDefaults.standard.string(forKey: "shot") ?? ""

    var body: some View {
        NavigationStack(path: $router.daily) {
            ScrollView {
                VStack(spacing: 13) {
                    if prayer.place == nil { chooseCity }
                    TimelineView(.periodic(from: .now, by: 15)) { context in
                        let now = PrayerNow(date: moment(context.date), place: prayer.place ?? .erbil, offsets: prayer.offsets, hijriOffset: hijriOffset)
                        VStack(spacing: 13) {
                            Button { router.daily = [.cities] } label: { hero(now) }.buttonStyle(.plain)
                            if PrayerTimes.isRamadan(context.date, offset: hijriOffset) || test.hasSuffix("ramadan") { ramadan(now) }
                            TimesRow(now: now).padding(8).plate(26)
                        }
                    }
                    if adhan.playing {
                        card {
                            HStack(spacing: 12) {
                                Tile(icon: "speaker.wave.2.fill", color: 0x1FAE86)
                                Text(tr("adhan")).font(.headline)
                                Spacer()
                                Button(tr("stop")) { adhan.stop() }.font(.headline)
                            }
                        }
                    }
                    group("prayerWord", [
                        (.tracker, "checkmark.circle.fill", 0x1FAE86, tr("myPrayers"), worship.marks(.now).allSatisfy { $0 == 1 }),
                        (.qibla, "location.north.circle.fill", 0x3A86D8, tr("qibla"), false),
                        (.missed, "arrow.uturn.forward", 0xDD6F73, tr("missed"), false),
                        (.reminders, "bell.fill", 0xE39A45, tr("reminders"), adhanOn || popupOn)
                    ])
                    group("zikrGroup", ZikrSet.allCases.map { (.zikr($0), $0.icon, $0.color, tr($0.short), zikr.finished($0) == $0.items.count) })
                    group("daysGroup", [
                        (.night, "moon.haze.fill", 0x5B6FD6, tr("nightPrayer"), nightOn),
                        (.hijri, "calendar", 0x3A86D8, tr("hijriCalendar"), false),
                        (.fasting, "sun.haze.fill", 0xE39A45, tr("fasting"), false)
                    ])
                    group("readGroup", [
                        (.hadith, "quote.bubble.fill", 0x1FAE86, tr("hadith"), hadithOn),
                        (.duas, "hands.sparkles.fill", 0xDD6F73, tr("duas"), false),
                        (.names, "sparkles", 0x5B6FD6, tr("names"), false)
                    ])
                    group("learnGroup", [
                        (.learn, "figure.mind.and.body", 0x1FAE86, tr("learnPrayer"), false),
                        (.pilgrim, "cube.fill", 0x8A6D3B, tr("pilgrim"), false),
                        (.janazah, "leaf.fill", 0x7C8796, tr("janazah"), false),
                        (.kids, "star.fill", 0xE39A45, tr("kids"), false)
                    ])
                    group("toolsGroup", [
                        (.mosques, "map.fill", 0x3A86D8, tr("mosques"), false),
                        (.zakat, "hands.and.sparkles.fill", 0x1FAE86, tr("zakat"), false),
                        (.miras, "scalemass.fill", 0x8A6D3B, tr("miras"), false),
                        (.tasbih, "circle.dotted", 0x29A6B8, tr("tasbih"), false)
                    ])
                }
                .padding(16)
            }
            .foregroundStyle(.white)
            .background { Backdrop() }
            .navigationTitle(tr("daily"))
            .navigationDestination(for: DailyPage.self) { page in
                switch page {
                case .zikr(let set): ZikrView(set: set)
                case .qibla: QiblaView()
                case .tasbih: TasbihView()
                case .reminders: RemindersView()
                case .cities: CityPicker()
                case .minutes: MinutesView()
                case .tracker: TrackerView()
                case .missed: MissedView()
                case .miras: MirasView()
                case .heirs: HeirsView()
                case .shares: SharesView()
                case .names: NamesView()
                case .night: NightView()
                case .hijri: HijriView()
                case .fasting: FastingView()
                case .duas: DuasView()
                case .hadith: HadithList()
                case .zakat: ZakatView()
                case .learn: LearnView()
                case .pilgrim: PilgrimView()
                case .janazah: JanazahView()
                case .mosques: MosquesView()
                case .kids: KidsView()
                }
            }
        }
        .onChange(of: locator.place) { _, new in if let new { prayer.place = new } }
        .onAppear { zikr.freshen() }
    }

    /// The time now, or in tests the hour that was asked for.
    private func moment(_ date: Date) -> Date {
        guard let hour = UserDefaults.standard.string(forKey: "clock").flatMap(Double.init) else { return date }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = (prayer.place ?? .erbil).timeZone
        return calendar.startOfDay(for: date).addingTimeInterval(hour * 3600)
    }

    private var chooseCity: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Tile(icon: "mappin.and.ellipse", color: 0x3A86D8)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tr("chooseCity")).font(.headline)
                    Text(tr(locator.denied ? "locationOff" : "chooseCityHint")).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                }
            }
            HStack(spacing: 10) {
                Button { locator.find() } label: {
                    Group { if locator.searching { ProgressView().tint(Color.deepInk) } else { Text(tr("useLocation")) } }
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 46)
                        .background(Color.mintAccent, in: Capsule()).foregroundStyle(Color.deepInk)
                }
                NavigationLink(value: DailyPage.cities) {
                    Text(tr("fromList")).font(.headline).frame(maxWidth: .infinity, minHeight: 46).background(.white.opacity(0.14), in: Capsule())
                }
            }
            .buttonStyle(.plain)
        }
        .padding(16).frame(maxWidth: .infinity).plate(26)
    }

    private func hero(_ now: PrayerNow) -> some View {
        let minutes = max(0, Int((now.nextTime.timeIntervalSince(now.date) / 60).rounded(.up)))
        let hours = minutes >= 60 ? "\(num(minutes / 60)) \(tr("hour1"))" : ""
        let rest = minutes % 60 > 0 || minutes < 60 ? "\(num(minutes % 60)) \(tr("minute1"))" : ""
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label(now.place.name, systemImage: "mappin").labelStyle(CloseLabel())
                Spacer()
                Text(now.hijri)
            }
            .font(.subheadline.weight(.semibold)).opacity(0.95)
            Text(tr(now.next.key)).font(.title3.weight(.semibold)).padding(.top, 14)
            Text(now.nextClock).font(.system(size: 50, weight: .bold)).minimumScaleFactor(0.6)
            Text(say("\(tr("remaining")): \(hours)\(!hours.isEmpty && !rest.isEmpty ? tr("and") : "")\(rest)"))
                .font(.subheadline.weight(.semibold)).foregroundStyle(rgb(0xFFE9BD))
            Spacer(minLength: 26)
        }
        .lineLimit(1)
        .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
        .padding(.horizontal, 20).padding(.top, 16)
        .frame(maxWidth: .infinity, minHeight: 200, alignment: .leading)
        .background { SkyView(now: now) }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.22), lineWidth: 1))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func ramadan(_ now: PrayerNow) -> some View {
        HStack(spacing: 0) {
            half("moon.stars.fill", 0x5B6FD6, tr("suhoor"), now.time(.fajr))
            Rectangle().fill(.white.opacity(0.14)).frame(width: 1, height: 40)
            half("sunset.fill", 0xE39A45, tr("iftar"), now.time(.maghrib))
        }
        .padding(.vertical, 12).plate(26)
    }
    private func half(_ icon: String, _ color: UInt32, _ title: String, _ time: String) -> some View {
        HStack(spacing: 10) {
            Tile(icon: icon, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                Text(time).font(.title3.bold())
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// Small icons side by side. A mint dot shows what is done or on.
    private func group(_ title: String, _ items: [(page: DailyPage, icon: String, color: UInt32, title: String, done: Bool)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr(title)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent).padding(.horizontal, 4)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6, alignment: .top), count: 4), spacing: 12) {
                ForEach(items, id: \.page) { item in
                    NavigationLink(value: item.page) {
                        VStack(spacing: 8) {
                            Tile(icon: item.icon, color: item.color, size: 50)
                                .overlay(alignment: .topTrailing) {
                                    if item.done { Circle().fill(Color.mintAccent).frame(width: 13, height: 13).overlay(Circle().stroke(Color.deepInk, lineWidth: 2)).offset(x: 4, y: -4) }
                                }
                            Text(item.title).font(.caption.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14).plate(26)
    }
}

private struct CloseLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) { configuration.icon.font(.footnote); configuration.title }
    }
}

// MARK: - The city

struct CityPicker: View {
    @EnvironmentObject private var prayer: PrayerStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locator = Locator()
    @State private var query = ""

    var body: some View {
        let text = Search.plain(query), latin = query.lowercased()
        let cities = Place.all.filter {
            query.isEmpty || $0.ku.contains(query) || $0.en.lowercased().hasPrefix(latin) || (!text.isEmpty && Search.plain($0.ar).contains(text))
        }
        ScrollView {
            LazyVStack(spacing: 10) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField(tr("searchCity"), text: $query).autocorrectionDisabled()
                }
                .padding(.horizontal, 16).frame(height: 48).plate(24)
                Button { locator.find() } label: {
                    HStack(spacing: 12) {
                        Tile(icon: "location.fill", color: 0x3A86D8)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tr("useLocation")).font(.headline)
                            if locator.denied { Text(tr("locationOff")).font(.caption).foregroundStyle(.white.opacity(0.75)) }
                        }
                        Spacer()
                        if locator.searching { ProgressView() } else if prayer.place?.id == "here" { check }
                    }
                    .padding(14).plate(20).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                ForEach(cities) { city in
                    let chosen = city.id == prayer.place?.id
                    Button {
                        prayer.place = city
                        dismiss()
                    } label: {
                        HStack {
                            Text(city.name).font(.headline)
                            Spacer()
                            if chosen { check }
                        }
                        .padding(.horizontal, 16).frame(minHeight: 50)
                        .background(chosen ? Color.mintAccent.opacity(0.18) : .white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
                if cities.isEmpty { Text(tr("noResults")).foregroundStyle(.secondary).padding(.top, 20) }
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("city")).navigationBarTitleDisplayMode(.inline)
        .onChange(of: locator.place) { _, new in
            guard let new else { return }
            prayer.place = new
            dismiss()
        }
    }
    private var check: some View { Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(Color.mintAccent) }
}

// MARK: - Reminders

struct RemindersView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var prayer: PrayerStore
    @ObservedObject private var adhan = Adhan.shared
    @AppStorage("adhanOn") private var adhanOn = false
    @AppStorage("adhanBefore") private var early = 0
    @AppStorage("popupOn") private var popupOn = false
    @AppStorage("popupEvery") private var every = 60
    @AppStorage("popupKind") private var kind = "both"
    @State private var refused = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if refused {
                    card {
                        Text(tr("notAllowed")).font(.headline)
                        Button(tr("openSettings")) { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                    }
                }
                card {
                    Toggle(isOn: $adhanOn) { head("bell.fill", 0xDD6F73, "adhan") }
                    if adhanOn {
                        ForEach(Prayer.prayers) { one in
                            line
                            KindRow(prayer: one)
                        }
                        line
                        HStack {
                            Text(tr("before")).font(.headline)
                            Spacer()
                            Picker("", selection: $early) {
                                ForEach([0, 5, 10, 15, 20, 30], id: \.self) { Text($0 == 0 ? tr("none") : say("\(num($0)) \(tr("minutes"))")).tag($0) }
                            }
                            .labelsHidden()
                        }
                        line
                        Button { adhan.playing ? adhan.stop() : adhan.play() } label: {
                            Label(tr(adhan.playing ? "stop" : "hearAdhan"), systemImage: adhan.playing ? "stop.fill" : "play.fill").font(.headline).foregroundStyle(Color.mintAccent)
                        }
                        Text(tr("adhanHint")).font(.footnote).foregroundStyle(.white.opacity(0.7))
                    }
                }
                card {
                    Toggle(isOn: $popupOn) { head("sparkles", 0x1FAE86, "popup") }
                    if popupOn {
                        line
                        HStack {
                            Text(tr("every")).font(.headline)
                            Spacer()
                            Picker("", selection: $every) { ForEach([30, 60, 120, 180, 240], id: \.self) { Text(say(Interval.title($0))).tag($0) } }.labelsHidden()
                        }
                        Segments(items: [("both", tr("both")), ("zikr", tr("zikr")), ("ayah", tr("ayah"))], chosen: $kind)
                        Button { Task { await Notify.sample() } } label: {
                            Label(tr("showSample"), systemImage: "eye.fill").font(.headline).foregroundStyle(Color.mintAccent)
                        }
                    }
                    Text(tr("popupHint")).font(.footnote).foregroundStyle(.white.opacity(0.7))
                }
                LiveCard()
                card {
                    link(.cities, "mappin.and.ellipse", 0x3A86D8, tr("city"), prayer.place?.name ?? "")
                    line
                    link(.minutes, "clock.fill", 0xE39A45, tr("fixMinutes"), "")
                }
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("reminders")).navigationBarTitleDisplayMode(.inline)
        .onChange(of: adhanOn) { _, on in
            if on && prayer.place == nil { router.daily.append(.cities) }
            changed(on)
        }
        .onChange(of: popupOn) { _, on in changed(on) }
        .onChange(of: "\(early)\(every)\(kind)") { Notify.plan() }
        .onDisappear { adhan.stop() }
    }

    private func changed(_ on: Bool) {
        Task { @MainActor in
            if on, await !Notify.ask() {
                refused = true
                adhanOn = false
                popupOn = false
                return
            }
            if on { refused = false }
            Notify.plan()
        }
    }
    private func link(_ page: DailyPage, _ icon: String, _ color: UInt32, _ title: String, _ value: String) -> some View {
        NavigationLink(value: page) {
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
}

/// One prayer with adhan, silent or off.
private struct KindRow: View {
    let prayer: Prayer
    @AppStorage private var kind: Int
    init(prayer: Prayer) {
        self.prayer = prayer
        _kind = AppStorage(wrappedValue: 0, "adhan-\(prayer.key)")
    }
    private let names = ["adhan", "silent", "off"]
    var body: some View {
        HStack {
            Text(tr(prayer.key)).font(.headline)
            Spacer()
            Menu {
                Picker("", selection: $kind) { ForEach(0..<3, id: \.self) { Text(tr(names[$0])).tag($0) } }
            } label: {
                HStack(spacing: 6) {
                    Text(tr(names[min(max(kind, 0), 2)]))
                    Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.bold)).opacity(0.7)
                }
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14).frame(minHeight: 34)
                .foregroundStyle(kind == 0 ? Color.deepInk : .white)
                .background(kind == 0 ? Color.mintAccent : .white.opacity(0.14), in: Capsule())
            }
            .accessibilityLabel(tr(prayer.key))
        }
        .onChange(of: kind) { Notify.plan() }
    }
}

struct MinutesView: View {
    @EnvironmentObject private var prayer: PrayerStore
    var body: some View {
        let now = PrayerNow(date: .now, place: prayer.place ?? .erbil, offsets: prayer.offsets, hijriOffset: 0)
        ScrollView {
            VStack(spacing: 14) {
                card {
                    Text(tr("fixMinutesHint")).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                    ForEach(Prayer.allCases) { one in
                        let extra = prayer.offsets[one.rawValue]
                        line
                        HStack(spacing: 12) {
                            Text(tr(one.key)).font(.headline)
                            Spacer()
                            if extra != 0 {
                                Text("\u{2066}\(extra > 0 ? "+" : "−")\(num(abs(extra)))\u{2069}").font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                            }
                            Text(now.time(one)).font(.headline).monospacedDigit()
                            Stepper(tr(one.key), value: $prayer.offsets[one.rawValue], in: -30...30).labelsHidden()
                        }
                    }
                }
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("fixMinutes")).navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Qibla

struct QiblaView: View {
    @EnvironmentObject private var prayer: PrayerStore
    @StateObject private var locator = Locator()
    /// Goes on past 360, so that the dial never spins the long way round.
    @State private var turn = 0.0
    /// Only for pictures in tests: a pretended direction of the iPhone.
    private let test = UserDefaults.standard.object(forKey: "heading") as? String

    private var qibla: Double { (prayer.place ?? .erbil).qibla }
    private var heading: Double? { test.flatMap(Double.init) ?? (locator.hasCompass ? locator.heading : nil) }
    /// How far to turn: right is more than 0.
    private var off: Double? { heading.map { ((qibla - $0 + 540).truncatingRemainder(dividingBy: 360)) - 180 } }
    private var facing: Bool { off.map { abs($0) <= 4 } ?? false }

    var body: some View {
        VStack(spacing: 30) {
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                Image(systemName: "arrowtriangle.down.fill").font(.title3).foregroundStyle(facing ? Color.mintAccent : .white.opacity(0.6))
                // The glass stays still, only what lies on it turns
                ZStack {
                    Circle().fill(.clear).modifier(Glass(shape: Circle()))
                    dial.rotationEffect(.degrees(turn))
                }
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 330)
            }
            .environment(\.layoutDirection, .leftToRight)
            VStack(spacing: 10) {
                if let off {
                    Text(tr(facing ? "facing" : off > 0 ? "turnRight" : "turnLeft")).font(.title.bold()).foregroundStyle(facing ? Color.mintAccent : .white)
                } else {
                    Text(tr("noCompass")).font(.headline)
                }
                Text("\((prayer.place ?? .erbil).name) · \(num(Int(qibla.rounded())))°").font(.headline).foregroundStyle(.white.opacity(0.8))
                if locator.unsure && heading != nil && test == nil { Label(tr("calibrate"), systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(rgb(0xFFE9BD)) }
                if locator.denied { Text(tr("allowForNorth")).font(.footnote).foregroundStyle(.white.opacity(0.7)) }
            }
            .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { Backdrop() }
        .navigationTitle(tr("qibla")).navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: facing) { _, new in new }
        .onAppear {
            move()
            if test == nil { locator.startCompass() }
        }
        .onDisappear { locator.stopCompass() }
        .onChange(of: locator.heading) { move() }
    }

    private func move() {
        let goal = off ?? qibla
        let step = (goal - turn + 540).truncatingRemainder(dividingBy: 360)
        withAnimation(.easeOut(duration: 0.2)) { turn += (step < 0 ? step + 360 : step) - 180 }
    }

    private var dial: some View {
        Canvas { context, size in
                let r = Double(size.width) / 2, c = CGPoint(x: r, y: r)
                for i in 0..<72 {
                    let a = Double(i) * .pi / 36, long = i % 6 == 0
                    let x = Foundation.sin(a), y = Foundation.cos(a), inner = r * (long ? 0.82 : 0.87)
                    var p = Path()
                    p.move(to: CGPoint(x: r + x * inner, y: r - y * inner))
                    p.addLine(to: CGPoint(x: r + x * r * 0.92, y: r - y * r * 0.92))
                    context.stroke(p, with: .color(.white.opacity(long ? 0.9 : 0.35)), lineWidth: long ? 2.4 : 1.2)
                }
                context.stroke(SkyView.rose(c, CGFloat(r * 0.58)), with: .color(Color.mintAccent.opacity(0.22)), lineWidth: 1)
                for (up, color) in [(1.0, Color.mintAccent), (-1.0, Color.white.opacity(0.2))] {
                    var p = Path()
                    p.move(to: CGPoint(x: c.x, y: c.y - up * r * 0.74))
                    p.addLine(to: CGPoint(x: c.x + r * 0.1, y: c.y))
                    p.addLine(to: CGPoint(x: c.x - r * 0.1, y: c.y))
                    p.closeSubpath()
                    context.fill(p, with: .color(color))
                }
                let hub = Path(ellipseIn: CGRect(x: c.x - 13, y: c.y - 13, width: 26, height: 26))
                context.fill(hub, with: .color(rgb(0x0D3A36)))
                context.stroke(hub, with: .color(.white), lineWidth: 3)
                // The Kaaba at the end of the needle
                let k = CGRect(x: c.x - 16, y: r * 0.02, width: 32, height: 32)
                context.fill(Path(roundedRect: k, cornerRadius: 4), with: .color(rgb(0x111111)))
                context.stroke(Path(roundedRect: k, cornerRadius: 4), with: .color(rgb(0xF1CD83)), lineWidth: 1.5)
                context.fill(Path(CGRect(x: k.minX, y: k.minY + 8, width: 32, height: 4)), with: .color(rgb(0xF1CD83)))
        }
        .accessibilityHidden(true)
    }
}
