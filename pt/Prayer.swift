import Foundation

/// The times of a day in their order. Sunrise is not a prayer, but it ends the time of Fajr.
enum Prayer: Int, CaseIterable, Identifiable, Codable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha
    var id: Int { rawValue }
    var key: String { ["fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha"][rawValue] }
    static let prayers: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
}

/// A way to work out the times, for places without a table.
struct Method {
    var fajr = 18.0, isha = 17.0
    /// Isha a number of minutes after Maghrib, in place of an angle.
    var ishaMinutes = 0.0, ramadanIsha = 0.0
    var maghrib = 0.833, shadow = 1.0
    var add: [Double] = [0, 0, 0, 0, 0, 0]

    static func named(_ name: String) -> Method {
        switch name {
        case "makkah": return Method(fajr: 18.5, ishaMinutes: 90, ramadanIsha: 120)
        case "qatar": return Method(ishaMinutes: 90)
        case "turkey": return Method(add: [0, -7, 5, 4, 7, 0])
        case "tehran": return Method(fajr: 17.7, isha: 14, maghrib: 4.5)
        case "jordan": return Method(isha: 18, add: [0, 0, 0, 0, 5, 0])
        case "egypt": return Method(fajr: 19.5, isha: 17.5)
        case "dubai": return Method(fajr: 18.2, isha: 18.2, add: [0, -3, 3, 3, 3, 0])
        case "kuwait": return Method(isha: 17.5)
        case "karachi": return Method(isha: 18, shadow: 2)
        case "malaysia": return Method(isha: 18)
        case "indonesia": return Method(fajr: 20, isha: 18)
        case "france": return Method(fajr: 12, isha: 12)
        case "america": return Method(fajr: 15, isha: 15)
        default: return Method()
        }
    }
}

struct Place: Codable, Equatable, Identifiable {
    var id: String
    var ku: String, ar: String, en: String
    var lat: Double, lng: Double
    var zone: String
    var method: String
    /// The number of its table in prayer.bin, or -1.
    var table: Int
    /// Minutes that the sun comes later here than in the city of the table.
    var later = 0.0

    var timeZone: TimeZone { TimeZone(identifier: zone) ?? .current }

    static let all: [Place] = {
        guard let url = Bundle.main.url(forResource: "cities", withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return read(text)
    }()
    static func read(_ text: String) -> [Place] {
        text.split(separator: "\n").compactMap { line in
            let p = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard p.count == 9, let lat = Double(p[4]), let lng = Double(p[5]), let table = Int(p[8]) else { return nil }
            return Place(id: p[0], ku: p[1], ar: p[2], en: p[3], lat: lat, lng: lng, zone: p[6], method: p[7], table: table)
        }
    }
    static let erbil = Place(id: "erbil", ku: "هەولێر", ar: "أربيل", en: "Erbil", lat: 36.1911, lng: 44.0092, zone: "Asia/Baghdad", method: "table", table: 1)

    /// In kilometres.
    func distance(lat: Double, lng: Double) -> Double {
        let r = Double.pi / 180
        let a = pow(sin((lat - self.lat) * r / 2), 2) + cos(self.lat * r) * cos(lat * r) * pow(sin((lng - self.lng) * r / 2), 2)
        return 12742 * asin(min(1, sqrt(a)))
    }

    /// The place of an iPhone. In a city of the list and around it, it is that city.
    static func near(lat: Double, lng: Double, in all: [Place] = Place.all) -> Place? {
        guard let city = all.min(by: { $0.distance(lat: lat, lng: lng) < $1.distance(lat: lat, lng: lng) }) else { return nil }
        let away = city.distance(lat: lat, lng: lng)
        if away <= 12 { return city }
        var here = city
        here.id = "here"
        here.lat = lat
        here.lng = lng
        if city.table >= 0 && away <= 60 {
            here.later = (city.lng - lng) * 4
        } else {
            here.table = -1
            here.zone = TimeZone.current.identifier
            here.method = away <= 500 && city.method != "table" ? city.method : "mwl"
        }
        return here
    }

    /// Degrees from north to the Kaaba, clockwise.
    var qibla: Double {
        let r = Double.pi / 180, d = (39.8262 - lng) * r
        let angle = atan2(sin(d), cos(lat * r) * tan(21.4225 * r) - sin(lat * r) * cos(d)) / r
        return (angle + 360).truncatingRemainder(dividingBy: 360)
    }
}

enum PrayerTimes {
    static let tables: Data? = Bundle.main.url(forResource: "prayer", withExtension: "bin").flatMap { try? Data(contentsOf: $0, options: .mappedIfSafe) }

    /// The six times of the day that holds this moment at the place.
    static func times(on date: Date, at place: Place, offsets: [Int] = [], tables: Data? = tables) -> [Date] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone
        let day = calendar.startOfDay(for: date)
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        var minutes: [Double]
        if let row = row(parts.month ?? 1, parts.day ?? 1, table: place.table, tables) {
            minutes = row.map { $0 + place.later.rounded() }
        } else {
            // The offset at noon, since clocks change in the night
            let zone = Double(place.timeZone.secondsFromGMT(for: day.addingTimeInterval(43_200))) / 3600
            minutes = calculate(year: parts.year ?? 2027, month: parts.month ?? 1, day: parts.day ?? 1, zone: zone, place: place, ramadan: isRamadan(date))
        }
        for i in minutes.indices where i < offsets.count { minutes[i] += Double(offsets[i]) }
        return minutes.map { m in
            let whole = Int(m.rounded())
            let wall = DateComponents(year: parts.year, month: parts.month, day: parts.day, hour: 0, minute: 0)
            // Hours by the clock, so that the days on which it changes are right
            if whole >= 0 && whole < 1440, let time = calendar.date(from: DateComponents(year: parts.year, month: parts.month, day: parts.day, hour: whole / 60, minute: whole % 60)) { return time }
            return (calendar.date(from: wall) ?? day).addingTimeInterval(Double(whole) * 60)
        }
    }

    /// The next prayer after this moment, and the time that came before it.
    static func next(after date: Date, at place: Place, offsets: [Int] = []) -> (prayer: Prayer, time: Date, previous: Date) {
        let day = 86_400.0
        let list = [-day, 0, day].flatMap { shift -> [(Prayer, Date)] in
            let t = times(on: date.addingTimeInterval(shift), at: place, offsets: offsets)
            return Prayer.prayers.map { ($0, t[$0.rawValue]) }
        }
        let index = list.firstIndex { $0.1 > date } ?? list.count - 1
        return (list[index].0, list[index].1, list[max(index - 1, 0)].1)
    }

    static func isRamadan(_ date: Date, offset: Int = 0) -> Bool {
        Calendar(identifier: .islamicUmmAlQura).component(.month, from: date.addingTimeInterval(Double(offset) * 86_400)) == 9
    }

    private static func row(_ month: Int, _ day: Int, table: Int, _ data: Data?) -> [Double]? {
        guard table >= 0, let data else { return nil }
        let before = [0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335][month - 1]
        let start = (table * 366 + before + day - 1) * 12
        guard start + 12 <= data.count else { return nil }
        return (0..<6).map { Double(Int(data[data.startIndex + start + $0 * 2]) | Int(data[data.startIndex + start + $0 * 2 + 1]) << 8) }
    }

    /// Minutes after midnight, worked out from the place of the sun.
    static func calculate(year: Int, month: Int, day: Int, zone: Double, place: Place, ramadan: Bool) -> [Double] {
        let method = Method.named(place.method), r = Double.pi / 180
        let a = (14 - month) / 12, y = year + 4800 - a, m = month + 12 * a - 3
        let number = Double(day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045)
        let d = number - place.lng / 360 - 2_451_545
        let g = (357.529 + 0.98560028 * d) * r, q = 280.459 + 0.98564736 * d
        let l = (q + 1.915 * sin(g) + 0.020 * sin(2 * g)) * r, e = (23.439 - 0.00000036 * d) * r
        let high = asin(sin(e) * sin(l))
        var equation = (q / 15 - atan2(cos(e) * sin(l), cos(l)) / r / 15).truncatingRemainder(dividingBy: 24)
        if equation > 12 { equation -= 24 }
        if equation < -12 { equation += 24 }
        let p = place.lat * r
        let noon = 12 + zone - place.lng / 15 - equation
        /// Hours from noon until the sun is this many degrees under the horizon.
        func hours(_ angle: Double) -> Double? {
            let x = (-sin(angle * r) - sin(high) * sin(p)) / (cos(high) * cos(p))
            return abs(x) > 1 ? nil : acos(x) / r / 15
        }
        let half = hours(0.833) ?? 6
        let night = 24 - 2 * half
        // In the north the night can be too light for the angle: then a share of the night, as is usual there
        func dusk(_ angle: Double) -> Double {
            let limit = half + night * angle / 60
            return min(hours(angle) ?? limit, place.lat.magnitude > 46 ? limit : .infinity)
        }
        let asr = hours(-atan(1 / (method.shadow + tan(abs(p - high)))) / r) ?? half / 2
        let sunset = method.maghrib > 1 ? dusk(method.maghrib) : half
        let after = ramadan && method.ramadanIsha > 0 ? method.ramadanIsha : method.ishaMinutes
        let isha = after > 0 ? sunset + after / 60 : dusk(method.isha)
        return zip([noon - dusk(method.fajr), noon - half, noon, noon + asr, noon + sunset, noon + isha], method.add).map { $0 * 60 + $1 }
    }
}
