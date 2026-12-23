import SwiftUI
import UserNotifications

// MARK: - The night and the forenoon

/// The times of voluntary prayers around a moment.
struct NightTimes {
    let duhaFrom: Date, duhaTo: Date, isha: Date, middle: Date, lastThird: Date, fajr: Date
    init(_ date: Date, place: Place, offsets: [Int]) {
        func times(_ days: Double) -> [Date] { PrayerTimes.times(on: date.addingTimeInterval(days * 86_400), at: place, offsets: offsets) }
        let today = times(0)
        // Before Fajr it is still the night of yesterday
        let early = date < today[0]
        let evening = early ? times(-1) : today
        fajr = early ? today[0] : times(1)[0]
        isha = evening[5]
        let night = fajr.timeIntervalSince(evening[4])
        middle = evening[4].addingTimeInterval(night / 2)
        lastThird = evening[4].addingTimeInterval(night * 2 / 3)
        duhaFrom = today[1].addingTimeInterval(15 * 60)
        duhaTo = today[2].addingTimeInterval(-10 * 60)
    }
}

struct NightView: View {
    @EnvironmentObject private var prayer: PrayerStore
    @AppStorage("nightOn") private var on = false
    @State private var refused = false
    var body: some View {
        let place = prayer.place ?? .erbil
        ScrollView {
            TimelineView(.everyMinute) { context in
                let t = NightTimes(context.date, place: place, offsets: prayer.offsets)
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tr("lastThird")).font(.headline)
                        Text(clock(t.lastThird, place.timeZone)).font(.system(size: 48, weight: .bold))
                        Text(tr(context.date >= t.lastThird && context.date < t.fajr ? "lastThirdNow" : "lastThirdHint")).font(.subheadline.weight(.semibold)).foregroundStyle(rgb(0xFFE9BD))
                    }
                    .padding(20).frame(maxWidth: .infinity, minHeight: 170, alignment: .leading)
                    .background { NightSky() }
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.2), lineWidth: 1))
                    card {
                        item("sun.max.fill", 0xE39A45, tr("duha"), tr("duhaHint"), "\(clock(t.duhaFrom, place.timeZone)) – \(clock(t.duhaTo, place.timeZone))")
                        line
                        item("moon.fill", 0x5B6FD6, tr("midnight"), tr("midnightHint"), clock(t.middle, place.timeZone))
                        line
                        item("sparkles", 0x3A86D8, tr("lastThird"), "", clock(t.lastThird, place.timeZone))
                        line
                        item("checkmark.seal.fill", 0x1FAE86, tr("witr"), tr("witrHint"), "\(clock(t.isha, place.timeZone)) – \(clock(t.fajr, place.timeZone))")
                    }
                }
            }
            card {
                Toggle(isOn: $on) { Text(tr("nightRemind")).font(.headline) }
                Text(tr(refused ? "notAllowed" : "nightRemindHint")).font(.footnote).foregroundStyle(.white.opacity(0.75))
            }
            .padding(.top, 14)
            Text(tr("nightSource")).font(.caption).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center).padding(.top, 8)
        }
        .contentMargins(16, for: .scrollContent)
        .studyScreen(tr("nightPrayer"))
        .onChange(of: on) { _, new in Reminders.changed(new) { refused = true; on = false } }
    }
    private func item(_ icon: String, _ color: UInt32, _ title: String, _ hint: String, _ time: String) -> some View {
        HStack(spacing: 12) {
            Tile(icon: icon, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                if !hint.isEmpty { Text(hint).font(.caption).foregroundStyle(.white.opacity(0.7)) }
            }
            Spacer(minLength: 6)
            Text(time).font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Color.mintAccent).lineLimit(1).minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct NightSky: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [rgb(0x050B1F), rgb(0x1D3B63)], startPoint: .top, endPoint: .bottom)
            Canvas { context, size in
                context.stroke(SkyView.rose(CGPoint(x: size.width * 0.26, y: size.height * 0.45), size.height * 0.75), with: .color(.white.opacity(0.1)), lineWidth: 1)
                for i in 0..<30 {
                    let x = Double((i * 73 + 19) % 101) / 101, y = Double((i * 47 + 11) % 89) / 89
                    context.fill(Path(ellipseIn: CGRect(x: size.width * x, y: size.height * y, width: 2, height: 2)), with: .color(.white.opacity(i % 3 == 0 ? 0.8 : 0.4)))
                }
            }
            HStack { Spacer(); Image(systemName: "moon.fill").font(.system(size: 50)).foregroundStyle(rgb(0xFFE9BD)).padding(.trailing, 50) }
        }
    }
}

// MARK: - The Hijri calendar

enum HijriDay {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .islamicUmmAlQura)
        c.timeZone = .current
        return c
    }()
    static func parts(_ date: Date, offset: Int) -> (year: Int, month: Int, day: Int) {
        let noon = Calendar.current.startOfDay(for: date).addingTimeInterval(43_200)
        let p = calendar.dateComponents([.year, .month, .day], from: Calendar.current.date(byAdding: .day, value: offset, to: noon) ?? noon)
        return (p.year ?? 1448, p.month ?? 1, p.day ?? 1)
    }
    static func monthName(_ month: Int) -> String {
        let ar = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
        let en = ["Muharram", "Safar", "Rabi I", "Rabi II", "Jumada I", "Jumada II", "Rajab", "Shaaban", "Ramadan", "Shawwal", "Dhul Qadah", "Dhul Hijjah"]
        return (Language.current == .en ? en : ar)[max(0, min(11, month - 1))]
    }
    /// Why a day is good for fasting, as keys of texts. Empty when it is not, or when fasting is forbidden or due anyway.
    static func fasts(_ date: Date, offset: Int) -> [String] {
        let p = parts(date, offset: offset), weekday = Calendar.current.component(.weekday, from: date)
        if p.month == 9 || (p.month == 10 && p.day == 1) || (p.month == 12 && (10...13).contains(p.day)) { return [] }
        var out: [String] = []
        if p.month == 12 && p.day == 9 { out.append("fastArafah") }
        if p.month == 1 && (p.day == 9 || p.day == 10) { out.append("fastAshura") }
        if (13...15).contains(p.day) { out.append("fastWhite") }
        if p.month == 10 && (2...7).contains(p.day) { out.append("fastShawwal") }
        if weekday == 2 || weekday == 5 { out.append("fastWeek") }
        return out
    }
    /// The next beginning of a Hijri date.
    static func next(month: Int, day: Int, offset: Int) -> Date? {
        let start = Calendar.current.startOfDay(for: .now)
        return (0..<390).lazy.compactMap { Calendar.current.date(byAdding: .day, value: $0, to: start) }.first { let p = parts($0, offset: offset); return p.month == month && p.day == day }
    }
}

struct HijriView: View {
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var offset = 0
    /// Months from this one.
    @State private var shift = 0
    private let calendar = Calendar.current

    /// All days of the month.
    private var days: [Date] {
        var day = calendar.startOfDay(for: .now)
        func back() { day = calendar.date(byAdding: .day, value: 1 - HijriDay.parts(day, offset: offset).day, to: day) ?? day }
        back()
        for _ in 0..<abs(shift) {
            day = calendar.date(byAdding: .day, value: shift > 0 ? 31 : -1, to: day) ?? day
            back()
        }
        let month = HijriDay.parts(day, offset: offset).month
        return (0..<30).compactMap { calendar.date(byAdding: .day, value: $0, to: day) }.filter { HijriDay.parts($0, offset: offset).month == month }
    }
    var body: some View {
        let days = days, first = days.first ?? .now, head = HijriDay.parts(first, offset: offset)
        let letters = Language.current == .ku ? ["ش", "ی", "د", "س", "چ", "پ", "ه"] : Language.current == .ar ? ["س", "ح", "ن", "ث", "ر", "خ", "ج"] : ["Sa", "Su", "Mo", "Tu", "We", "Th", "Fr"]
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 14) {
                    HStack {
                        arrow("chevron.backward") { shift -= 1 }
                        Spacer()
                        VStack(spacing: 3) {
                            Text(say("\(HijriDay.monthName(head.month)) \(num(head.year))")).font(.title3.bold())
                            Text("\(gregorian(first)) – \(gregorian(days.last ?? first))").font(.caption).foregroundStyle(.white.opacity(0.7))
                        }
                        Spacer()
                        arrow("chevron.forward") { shift += 1 }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                        ForEach(letters, id: \.self) { Text($0).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.7)) }
                        ForEach(0..<(calendar.component(.weekday, from: first) % 7), id: \.self) { _ in Color.clear.frame(height: 46) }
                        ForEach(days, id: \.self) { cell($0) }
                    }
                    HStack(spacing: 16) {
                        Label(tr("whiteDays"), systemImage: "circle.fill").foregroundStyle(rgb(0x8E9BF5))
                        Label(tr("monThu"), systemImage: "circle.fill").foregroundStyle(rgb(0xF0B25E))
                    }
                    .font(.caption)
                }
                .padding(14).plate(28)
                if shift != 0 { Button(tr("today")) { withAnimation { shift = 0 } }.font(.headline) }
                card {
                    ForEach(Array(coming.enumerated()), id: \.offset) { index, one in
                        if index > 0 { line }
                        HStack(spacing: 12) {
                            Tile(icon: one.icon, color: one.color)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(one.title).font(.headline)
                                Text(say("\(tr("about1")) \(gregorian(one.date, year: true))")).font(.caption).foregroundStyle(.white.opacity(0.75))
                            }
                            Spacer()
                            Text(one.days == 0 ? tr("today") : say("\(num(one.days)) \(tr("daysWord"))")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                        }
                    }
                }
                card {
                    HStack {
                        Text(tr("hijriFix")).font(.subheadline.weight(.semibold))
                        Spacer()
                        Stepper("", value: $offset, in: -2...2).labelsHidden()
                    }
                    Text(tr("hijriNote")).font(.footnote).foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(16)
        }
        .studyScreen(tr("hijriCalendar"))
        .onChange(of: offset) { Notify.plan() }
    }
    private var coming: [(title: String, icon: String, color: UInt32, date: Date, days: Int)] {
        let list: [(String, String, UInt32, Int, Int)] = [("eventRamadan", "moon.stars.fill", 0x5B6FD6, 9, 1), ("eventFitr", "gift.fill", 0x1FAE86, 10, 1), ("eventArafah", "mountain.2.fill", 0xE39A45, 12, 9), ("eventAdha", "star.fill", 0xDD6F73, 12, 10),
                                                         ("eventYear", "calendar", 0x3A86D8, 1, 1), ("eventAshura", "drop.fill", 0x2AA7B8, 1, 10)]
        return list.compactMap { key, icon, color, month, day in
            guard let date = HijriDay.next(month: month, day: day, offset: offset) else { return nil }
            return (tr(key), icon, color, date, calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: date).day ?? 0)
        }
        .sorted { $0.days < $1.days }
    }
    private func cell(_ date: Date) -> some View {
        let p = HijriDay.parts(date, offset: offset), today = calendar.isDateInToday(date), weekday = calendar.component(.weekday, from: date)
        let fasts = HijriDay.fasts(date, offset: offset)
        return VStack(spacing: 2) {
            Text(num(p.day)).font(.callout.weight(.semibold))
            Text(num(calendar.component(.day, from: date))).font(.system(size: 9)).opacity(0.65)
            Circle().fill(rgb(0xF0B25E)).frame(width: 4, height: 4).opacity(fasts.contains("fastWeek") && (weekday == 2 || weekday == 5) ? 1 : 0)
        }
        .frame(maxWidth: .infinity, minHeight: 46)
        .foregroundStyle(today ? Color.deepInk : .white)
        .background(today ? AnyShapeStyle(Color.mintAccent) : fasts.contains("fastWhite") ? AnyShapeStyle(rgb(0x5B6FD6).opacity(0.65)) : AnyShapeStyle(.clear), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .accessibilityElement(children: .combine)
    }
    private func gregorian(_ date: Date, year: Bool = false) -> String {
        let p = calendar.dateComponents([.day, .month, .year], from: date)
        return "\(num(p.day ?? 1))/\(num(p.month ?? 1))" + (year ? "/\(num(p.year ?? 0))" : "")
    }
    private func arrow(_ icon: String, _ run: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { run() } } label: { Image(systemName: icon).font(.headline).frame(width: 42, height: 42).background(.white.opacity(0.12), in: Circle()) }.buttonStyle(.plain)
    }
}

// MARK: - Voluntary fasting

struct FastingView: View {
    @AppStorage(Key.hijriOffset, store: SharedStore.defaults) private var offset = 0
    @AppStorage("fastHour") private var hour = 20
    @AppStorage("fastWeek") private var week = false
    @AppStorage("fastWhite") private var white = false
    @AppStorage("fastAshura") private var ashura = false
    @AppStorage("fastArafah") private var arafah = false
    @AppStorage("fastShawwal") private var shawwal = false
    @State private var refused = false
    var body: some View {
        let calendar = Calendar.current
        let next = (1..<60).lazy.compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: .now)) }.first { !HijriDay.fasts($0, offset: offset).isEmpty }
        ScrollView {
            VStack(spacing: 14) {
                if let next {
                    let p = HijriDay.parts(next, offset: offset), days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: next).day ?? 0
                    card {
                        HStack(spacing: 12) {
                            Tile(icon: "calendar", color: 0x5B6FD6)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(days == 1 ? tr("tomorrow") : say("\(num(days)) \(tr("daysWord"))")).font(.headline)
                                Text(say("\(num(p.day)) \(HijriDay.monthName(p.month)) · \(HijriDay.fasts(next, offset: offset).map { tr($0) }.joined(separator: "، "))")).font(.subheadline).foregroundStyle(.white.opacity(0.8))
                            }
                        }
                    }
                }
                card {
                    Text(tr("remindMe")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                    toggle("fastWeek", "البخاري ومسلم · الترمذي", $week); line
                    toggle("fastWhite", "البخاري ومسلم", $white); line
                    toggle("fastAshura", "مسلم", $ashura); line
                    toggle("fastArafah", "مسلم", $arafah); line
                    toggle("fastShawwal", "مسلم", $shawwal)
                    if refused { Text(tr("notAllowed")).font(.footnote).foregroundStyle(.white.opacity(0.8)) }
                }
                card {
                    HStack {
                        Text(tr("remindAt")).font(.headline)
                        Spacer()
                        Picker("", selection: $hour) { ForEach(17..<24, id: \.self) { Text(say("\(tr("eveBefore")) \(num($0 - 12)):\(num(0))\(num(0))")).tag($0) } }.labelsHidden()
                    }
                }
                Text(tr("fastNote")).font(.caption).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .studyScreen(tr("fasting"))
        .onChange(of: hour) { Notify.plan() }
    }
    private func toggle(_ key: String, _ source: String, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: Binding(get: { value.wrappedValue }, set: { new in
            value.wrappedValue = new
            Reminders.changed(new) { refused = true; value.wrappedValue = false }
        })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(tr(key)).font(.headline)
                Text(source).font(.caption).foregroundStyle(.white.opacity(0.65))
            }
        }
    }
}

// MARK: - The notifications of these parts

enum Reminders {
    /// Asks when something is turned on, then plans anew.
    static func changed(_ on: Bool, refused: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            if on, await !Notify.ask() { return refused() }
            Notify.plan()
        }
    }
    static func requests() -> [UNNotificationRequest] {
        let store = UserDefaults.standard, settings = AppSettings.load(), calendar = Calendar.current, now = Date()
        var out: [UNNotificationRequest] = []
        func add(_ id: String, _ title: String, _ body: String, _ date: Date, _ zone: TimeZone = .current) {
            guard date > now else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            content.threadIdentifier = "day"
            var c = Calendar(identifier: .gregorian)
            c.timeZone = zone
            var parts = c.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            parts.timeZone = zone
            out.append(UNNotificationRequest(identifier: "day-\(id)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
        if store.bool(forKey: "nightOn"), let place = settings.place {
            for day in 0..<6 {
                let t = NightTimes(now.addingTimeInterval(Double(day) * 86_400), place: place, offsets: settings.offsets)
                add("night\(day)", tr("lastThird"), say("\(tr("lastThirdHint")) · \(tr("fajr")) \(clock(t.fajr, place.timeZone))"), t.lastThird, place.timeZone)
            }
        }
        let wanted = ["fastWeek", "fastWhite", "fastAshura", "fastArafah", "fastShawwal"].filter { store.bool(forKey: $0) }
        if !wanted.isEmpty {
            let hour = store.object(forKey: "fastHour") as? Int ?? 20
            var count = 0
            for day in 1..<60 where count < 6 {
                guard let date = calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: now)), let eve = calendar.date(byAdding: .day, value: -1, to: date) else { continue }
                let why = HijriDay.fasts(date, offset: settings.hijriOffset).filter(wanted.contains)
                guard !why.isEmpty else { continue }
                add("fast\(day)", tr("fastTomorrow"), why.map { tr($0) }.joined(separator: "، "), eve.addingTimeInterval(Double(hour) * 3600))
                count += 1
            }
        }
        if store.bool(forKey: "hadithOn") {
            for day in 0..<6 {
                guard let date = calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: now)), let hadith = Hadith.load(Hadith.ofDay(date)) else { continue }
                add("hadith\(day)", tr("hadithOfDay"), hadith.text, date.addingTimeInterval(8 * 3600))
            }
        }
        return out
    }
}

// MARK: - Zakat

struct ZakatSum {
    var cash = 0, gold = 0, silver = 0, goods = 0, lent = 0, debts = 0, goldPrice = 0, silverPrice = 0
    var bySilver = false, minusDebts = true
    /// 85 grams of gold or 595 of silver.
    var nisab: Int { bySilver ? silverPrice * 595 : goldPrice * 85 }
    var total: Int { max(0, cash + gold * goldPrice + silver * silverPrice + goods + lent - (minusDebts ? debts : 0)) }
    /// A fortieth.
    var due: Int { nisab > 0 && total >= nisab ? Int((Double(total) / 40).rounded()) : 0 }
}

struct ZakatView: View {
    @State private var sum = ZakatSum()
    @State private var yearPassed = true
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                card {
                    AmountField(title: tr("zCash"), value: $sum.cash); line
                    AmountField(title: tr("zGold"), note: tr("zGoldNote"), value: $sum.gold); line
                    AmountField(title: tr("zSilver"), value: $sum.silver); line
                    AmountField(title: tr("zGoods"), note: tr("zGoodsNote"), value: $sum.goods); line
                    AmountField(title: tr("zLent"), note: tr("zLentNote"), value: $sum.lent); line
                    AmountField(title: tr("zDebts"), value: $sum.debts)
                }
                card {
                    AmountField(title: tr("zGoldPrice"), note: tr("zPriceNote"), value: $sum.goldPrice); line
                    AmountField(title: tr("zSilverPrice"), value: $sum.silverPrice)
                }
                card {
                    Text(tr("nisab")).font(.headline)
                    Segments(items: [("gold", tr("nisabGold")), ("silver", tr("nisabSilver"))], chosen: Binding(get: { sum.bySilver ? "silver" : "gold" }, set: { sum.bySilver = $0 == "silver" }))
                    HStack {
                        Text(tr("nisabIs")).font(.subheadline)
                        Spacer()
                        Text(sum.nisab == 0 ? tr("writePrice") : money(sum.nisab)).font(.headline).foregroundStyle(Color.mintAccent)
                    }
                    line
                    Toggle(isOn: $sum.minusDebts) { VStack(alignment: .leading, spacing: 2) { Text(tr("zMinus")).font(.headline); Text(tr("zMinusNote")).font(.caption).foregroundStyle(.white.opacity(0.7)) } }
                    line
                    Toggle(isOn: $yearPassed) { VStack(alignment: .leading, spacing: 2) { Text(tr("zYear")).font(.headline); Text(tr("zYearNote")).font(.caption).foregroundStyle(.white.opacity(0.7)) } }
                }
                VStack(spacing: 8) {
                    Text(tr("yourZakat")).font(.subheadline.weight(.semibold))
                    Text(money(yearPassed ? sum.due : 0)).font(.system(size: 42, weight: .bold)).foregroundStyle(Color.mintAccent).lineLimit(1).minimumScaleFactor(0.5).contentTransition(.numericText())
                    Text(tr(sum.nisab == 0 ? "writePrice" : sum.total < sum.nisab ? "underNisab" : yearPassed ? "overNisab" : "waitYear")).font(.footnote).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center)
                    if sum.due > 0 && yearPassed { CopyButton("\(tr("yourZakat")): \(money(sum.due))\n\(tr("zTotal")): \(money(sum.total))\n\(tr("nisabIs")): \(money(sum.nisab))", titled: true).padding(.top, 6) }
                }
                .frame(maxWidth: .infinity).padding(20).plate(28)
                AyahCard(id: 1295) { _ in }
                Text(tr("zakatAsk")).font(.caption).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .studyScreen(tr("zakat"))
    }
}
