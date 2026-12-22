import Foundation
import SwiftUI

/// Hours and minutes in the digits of the app's language.
func clock(_ date: Date, _ zone: TimeZone) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    let hour = calendar.component(.hour, from: date), minute = calendar.component(.minute, from: date)
    return "\(num((hour + 11) % 12 + 1)):\(minute < 10 ? num(0) : "")\(num(minute))"
}

extension Place {
    var name: String { Language.current == .ku ? ku : Language.current == .ar ? ar : en }
}

/// All that the pictures of a prayer need.
struct PrayerNow {
    let date: Date
    let place: Place
    let times: [Date]
    /// The times to show: after Isha those of tomorrow.
    let shown: [Date]
    let next: Prayer
    let nextTime: Date
    let hijri: String

    init(date: Date, place: Place, offsets: [Int], hijriOffset: Int) {
        self.date = date
        self.place = place
        times = PrayerTimes.times(on: date, at: place, offsets: offsets)
        let next = PrayerTimes.next(after: date, at: place, offsets: offsets)
        self.next = next.prayer
        nextTime = next.time
        shown = date >= times[5] ? PrayerTimes.times(on: next.time, at: place, offsets: offsets) : times
        hijri = Hijri.text(for: date, offset: hijriOffset)
    }
    func time(_ prayer: Prayer) -> String { clock(shown[prayer.rawValue], place.timeZone) }
    var nextClock: String { clock(nextTime, place.timeZone) }
}

/// The sky of the hour over a small mosque, with the sun on its way. Drawn, so that it needs little memory in a widget.
struct SkyView: View {
    let now: PrayerNow
    var showsArc = true

    private enum Hour { case night, dawn, day, afternoon, dusk }
    private var hour: Hour {
        let t = now.times, d = now.date
        if d < t[0] || d >= t[5] { return .night }
        if d < t[1].addingTimeInterval(1200) { return .dawn }
        if d < t[3] { return .day }
        return d < t[4].addingTimeInterval(-2400) ? .afternoon : .dusk
    }
    private var colors: [Color] {
        switch hour {
        case .night: return [rgb(0x050B1F), rgb(0x0E2142), rgb(0x1D3B63)]
        case .dawn: return [rgb(0x14244F), rgb(0x5B4C86), rgb(0xF0A27C)]
        case .day: return [rgb(0x0D4A80), rgb(0x2F7FAE), rgb(0x8FC6CF)]
        case .afternoon: return [rgb(0x0D2D57), rgb(0x3D6F9B), rgb(0xF0B77C)]
        case .dusk: return [rgb(0x1B2150), rgb(0x7A4470), rgb(0xEF8B5C)]
        }
    }

    var body: some View {
        let hour = hour, progress = now.date.timeIntervalSince(now.times[1]) / max(now.times[4].timeIntervalSince(now.times[1]), 1)
        ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            Canvas { context, size in
                let w = size.width, h = size.height, unit = min(h / 196, w / 200)
                context.stroke(Self.rose(CGPoint(x: 60 * unit, y: 40 * unit), 120 * unit), with: .color(.white.opacity(0.12)), lineWidth: 1)
                let ground = h - 18 * unit
                let left = w * 0.04, right = w * 0.60, top = h * 0.30
                func way(_ p: Double) -> CGPoint { CGPoint(x: right + (left - right) * p, y: ground - sin(.pi * p) * (ground - top)) }
                if hour == .night {
                    for i in 0..<34 {
                        let x = Double((i * 73 + 19) % 101) / 101, y = Double((i * 47 + 11) % 89) / 89, r = i % 5 == 0 ? 1.3 : 0.8
                        context.fill(Path(ellipseIn: CGRect(x: x * w, y: y * h * 0.72, width: r * 2 * unit, height: r * 2 * unit)), with: .color(.white.opacity(i % 3 == 0 ? 0.8 : 0.45)))
                    }
                    let c = CGPoint(x: w * 0.25, y: h * 0.42), r = 17 * unit
                    var moon = context
                    moon.addFilter(.shadow(color: rgb(0xFFF1C9).opacity(0.7), radius: 9 * unit))
                    let whole = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                    moon.fill(whole.subtracting(whole.offsetBy(dx: r * 0.55, dy: -r * 0.25)), with: .color(rgb(0xFFF1C9)))
                } else {
                    if showsArc {
                        var arc = Path()
                        for i in 0...40 { let q = way(Double(i) / 40); if i == 0 { arc.move(to: q) } else { arc.addLine(to: q) } }
                        context.stroke(arc, with: .color(.white.opacity(0.5)), style: StrokeStyle(lineWidth: 1, dash: [2, 6]))
                    }
                    let c = way(min(max(progress, 0), 1)), glow = 42 * unit, r = 9 * unit
                    context.fill(Path(ellipseIn: CGRect(x: c.x - glow, y: c.y - glow, width: glow * 2, height: glow * 2)),
                                 with: .radialGradient(Gradient(stops: [.init(color: rgb(0xFFF6D8), location: 0), .init(color: rgb(0xFFE3A3).opacity(0.75), location: 0.3), .init(color: rgb(0xFFD38A).opacity(0), location: 1)]), center: c, startRadius: 0, endRadius: glow))
                    context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(rgb(0xFFF3CF)))
                }
                context.fill(Self.mosque(unit, ground: ground, size: size), with: .color(rgb(0x0B2434)))
            }
            // The canvas is drawn for right to left
            .environment(\.layoutDirection, .leftToRight)
            .scaleEffect(x: Language.current.isRTL ? 1 : -1)
        }
        .accessibilityHidden(true)
    }

    private static func mosque(_ u: CGFloat, ground: CGFloat, size: CGSize) -> Path {
        var p = Path()
        p.addRect(CGRect(x: 0, y: ground, width: size.width, height: size.height - ground + 1))
        for x in [36.0, 106.0] {
            p.addRect(CGRect(x: x * u, y: ground - 28 * u, width: 6 * u, height: 29 * u))
            p.move(to: CGPoint(x: x * u, y: ground - 28 * u))
            p.addLine(to: CGPoint(x: (x + 3) * u, y: ground - 38 * u))
            p.addLine(to: CGPoint(x: (x + 6) * u, y: ground - 28 * u))
        }
        p.addRect(CGRect(x: 60 * u, y: ground - 6 * u, width: 28 * u, height: 7 * u))
        p.move(to: CGPoint(x: 60 * u, y: ground - 5 * u))
        p.addQuadCurve(to: CGPoint(x: 74 * u, y: ground - 24 * u), control: CGPoint(x: 60 * u, y: ground - 18 * u))
        p.addQuadCurve(to: CGPoint(x: 88 * u, y: ground - 5 * u), control: CGPoint(x: 88 * u, y: ground - 18 * u))
        return p
    }
    /// Lines of a twelve-pointed star, as on old tiles.
    static func rose(_ c: CGPoint, _ radius: CGFloat) -> Path {
        var p = Path()
        for step in [5, 4, 2] {
            let r = step == 5 ? radius : step == 4 ? radius * 0.72 : radius * 0.4
            for i in 0..<12 {
                let a = Double(i) * .pi / 6, b = Double(i + step) * .pi / 6, size = Double(r)
                p.move(to: CGPoint(x: Double(c.x) + Foundation.cos(a) * size, y: Double(c.y) + Foundation.sin(a) * size))
                p.addLine(to: CGPoint(x: Double(c.x) + Foundation.cos(b) * size, y: Double(c.y) + Foundation.sin(b) * size))
            }
        }
        return p
    }
}

/// The names and times side by side, the next one in mint.
struct TimesRow: View {
    let now: PrayerNow
    var prayers = Prayer.allCases
    var body: some View {
        HStack(spacing: 0) {
            ForEach(prayers) { prayer in
                let next = prayer == now.next
                VStack(spacing: 5) {
                    Text(tr(prayer.key)).font(.system(size: 11, weight: .semibold)).opacity(0.92)
                    Text(now.time(prayer)).font(.system(size: 15.5, weight: .bold))
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8).padding(.horizontal, 1)
                .foregroundStyle(next ? rgb(0x06382B) : .white)
                .background(next ? rgb(0x7CF0C9) : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The prayer widget of the Home Screen, also shown in the app.
struct PrayerCard: View {
    let now: PrayerNow
    var wide = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(now.place.name)
                if wide {
                    Spacer()
                    Text(now.hijri)
                }
            }
            .font(.system(size: 13, weight: .semibold)).opacity(0.9)
            Spacer(minLength: 2)
            if wide {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(tr(now.next.key)).font(.system(size: 18, weight: .semibold))
                    Text(now.nextClock).font(.system(size: 34, weight: .bold))
                    countdown
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 4)
                TimesRow(now: now)
                    .padding(4)
                    .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.horizontal, -6)
            } else {
                Text(tr(now.next.key)).font(.system(size: 16, weight: .semibold))
                Text(now.nextClock).font(.system(size: 36, weight: .bold))
                countdown
                Spacer(minLength: 16)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
        .padding(wide ? 14 : 15)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
    }
    private var countdown: some View {
        Text(timerInterval: now.date...max(now.nextTime, now.date.addingTimeInterval(1)), countsDown: true)
            .font(.system(size: 14, weight: .semibold)).monospacedDigit()
            .foregroundStyle(rgb(0xFFE9BD))
            .multilineTextAlignment(.leading)
            .frame(maxWidth: 80, alignment: .leading)
            .environment(\.locale, Locale(identifier: Language.current == .en ? "en_US" : "ar_IQ@numbers=arab"))
    }
}

/// The prayer widget of the Lock Screen, also shown in the app.
struct LockPrayer: View {
    let now: PrayerNow
    var body: some View {
        HStack(spacing: 10) {
            Image("lock-dome").resizable().renderingMode(.template).scaledToFit().frame(width: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text("\(tr(now.next.key)) \(now.nextClock)").font(.system(size: 19, weight: .bold))
                Text(timerInterval: now.date...max(now.nextTime, now.date.addingTimeInterval(1)), countsDown: true)
                    .font(.system(size: 14, weight: .semibold)).monospacedDigit().multilineTextAlignment(.leading)
                    .environment(\.locale, Locale(identifier: Language.current == .en ? "en_US" : "ar_IQ@numbers=arab"))
                Text(now.place.name).font(.system(size: 11, weight: .medium)).opacity(0.8)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, Language.current.isRTL ? .rightToLeft : .leftToRight)
    }
}
