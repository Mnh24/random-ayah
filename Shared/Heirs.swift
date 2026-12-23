import Foundation

/// An exact fraction.
struct Part: Equatable, Comparable, CustomStringConvertible {
    let top: Int, bottom: Int
    init(_ top: Int, _ bottom: Int = 1) {
        func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? abs(a) : gcd(b, a % b) }
        let g = max(gcd(top, bottom), 1)
        self.top = top / g
        self.bottom = bottom / g
    }
    static let zero = Part(0)
    static func + (a: Part, b: Part) -> Part { Part(a.top * b.bottom + b.top * a.bottom, a.bottom * b.bottom) }
    static func - (a: Part, b: Part) -> Part { Part(a.top * b.bottom - b.top * a.bottom, a.bottom * b.bottom) }
    static func * (a: Part, b: Part) -> Part { Part(a.top * b.top, a.bottom * b.bottom) }
    static func / (a: Part, b: Part) -> Part { Part(a.top * b.bottom, a.bottom * b.top) }
    static func < (a: Part, b: Part) -> Bool { a.top * b.bottom < b.top * a.bottom }
    var value: Double { Double(top) / Double(bottom) }
    var description: String { bottom == 1 ? "\(top)" : "\(top)/\(bottom)" }
}

enum Madhhab: String, CaseIterable, Identifiable { case shafii, hanafi, maliki, hanbali; var id: String { rawValue } }

enum Heir: String, CaseIterable, Identifiable {
    case husband, wife, son, daughter, sonSon, sonDaughter, father, mother, grandfather, motherMother, fatherMother
    case fullBrother, fullSister, halfBrother, halfSister, motherSibling
    case fullNephew, halfNephew, fullUncle, halfUncle, fullCousin, halfCousin
    var id: String { rawValue }
    /// Of these there is one at most.
    var single: Bool { [.husband, .father, .mother, .grandfather, .motherMother, .fatherMother].contains(self) }
}

/// Why an heir gets this share, or none.
enum Reason: String, CaseIterable {
    case husbandHalf, husbandQuarter, wifeQuarter, wifeEighth
    case daughterHalf, daughtersTwoThirds, children, sonOnly
    case sonDaughterHalf, sonDaughtersTwoThirds, sonDaughterSixth, sonChildren, sonSonOnly
    case parentSixth, fatherSixthRest, rest, motherThird, motherThirdRest, motherSixthSiblings
    case grandmother, grandfatherAsFather, grandfatherSharing, withGrandfather
    case sisterHalf, sistersTwoThirds, siblings, sisterWithDaughters, halfSisterSixth
    case motherSiblingSixth, motherSiblingsThird, sharedThird, akdariyya
    case blocked, nothingLeft
}

struct Share: Equatable, Identifiable {
    let heir: Heir
    let count: Int
    /// Of all heirs of this kind together.
    var part: Part
    var reason: Reason
    /// The nearer heir that leaves this one without a share.
    var by: Heir?
    var id: String { heir.rawValue }
    var each: Part { part / Part(max(count, 1)) }
}

struct Division {
    var shares: [Share]
    /// The shares were more than the whole, and all became smaller.
    var awl = false
    /// The shares were less than the whole, and the rest went back to the heirs.
    var radd = false
    /// What no heir of the list takes.
    var left = Part.zero
}

/// Shares an inheritance by the Quran (4:11, 4:12 and 4:176) and the fiqh of the four schools.
/// A grandfather with siblings follows Zayd ibn Thabit, but Abu Hanifa, for whom he takes the place of the father.
enum Inheritance {
    static func divide(_ people: [Heir: Int], madhhab: Madhhab = .shafii) -> Division {
        func n(_ heir: Heir) -> Int { max(people[heir] ?? 0, 0) }
        func has(_ heir: Heir) -> Bool { n(heir) > 0 }
        var out: [Heir: Share] = [:]
        var order: [Heir] = []
        func give(_ heir: Heir, _ part: Part, _ reason: Reason) {
            if !order.contains(heir) { order.append(heir) }
            out[heir] = Share(heir: heir, count: n(heir), part: part, reason: reason)
        }
        func block(_ heir: Heir, by other: Heir) {
            guard has(heir), out[heir] == nil else { return }
            order.append(heir)
            out[heir] = Share(heir: heir, count: n(heir), part: .zero, reason: .blocked, by: other)
        }
        let maleChild = has(.son) || has(.sonSon), child = maleChild || has(.daughter) || has(.sonDaughter)
        let siblings = n(.fullBrother) + n(.fullSister) + n(.halfBrother) + n(.halfSister) + n(.motherSibling)

        // Who stands behind whom
        if has(.son) { for h in [Heir.sonSon, .sonDaughter] { block(h, by: .son) } }
        if n(.daughter) >= 2 && !has(.sonSon) { block(.sonDaughter, by: .daughter) }
        if has(.father) { block(.grandfather, by: .father) }
        if has(.mother) { block(.motherMother, by: .mother); block(.fatherMother, by: .mother) }
        if has(.father) && madhhab != .hanbali { block(.fatherMother, by: .father) }
        let near: Heir? = has(.son) ? .son : has(.sonSon) ? .sonSon : has(.father) ? .father : nil
        let elder: Heir? = near ?? (has(.grandfather) ? .grandfather : nil)
        if let near { for h in [Heir.fullBrother, .fullSister, .halfBrother, .halfSister] { block(h, by: near) } }
        if has(.grandfather) && madhhab == .hanafi { for h in [Heir.fullBrother, .fullSister, .halfBrother, .halfSister] { block(h, by: .grandfather) } }
        if let by = elder ?? (has(.daughter) ? .daughter : has(.sonDaughter) ? .sonDaughter : nil) { block(.motherSibling, by: by) }
        func open(_ heir: Heir) -> Int { out[heir] == nil ? n(heir) : 0 }
        let withGrandfather = open(.grandfather) > 0 && open(.fullBrother) + open(.fullSister) + open(.halfBrother) + open(.halfSister) > 0

        // The fixed shares
        if has(.husband) { child ? give(.husband, Part(1, 4), .husbandQuarter) : give(.husband, Part(1, 2), .husbandHalf) }
        if has(.wife) { child ? give(.wife, Part(1, 8), .wifeEighth) : give(.wife, Part(1, 4), .wifeQuarter) }
        if has(.daughter) && !has(.son) {
            n(.daughter) == 1 ? give(.daughter, Part(1, 2), .daughterHalf) : give(.daughter, Part(2, 3), .daughtersTwoThirds)
        }
        if open(.sonDaughter) > 0 && !has(.sonSon) {
            if has(.daughter) { give(.sonDaughter, Part(1, 6), .sonDaughterSixth) }
            else if n(.sonDaughter) == 1 { give(.sonDaughter, Part(1, 2), .sonDaughterHalf) }
            else { give(.sonDaughter, Part(2, 3), .sonDaughtersTwoThirds) }
        }
        if has(.mother) {
            if child { give(.mother, Part(1, 6), .parentSixth) }
            else if siblings >= 2 { give(.mother, Part(1, 6), .motherSixthSiblings) }
            else if has(.father) && (has(.husband) || has(.wife)) { give(.mother, (Part(1) - (has(.husband) ? Part(1, 2) : Part(1, 4))) * Part(1, 3), .motherThirdRest) }
            else { give(.mother, Part(1, 3), .motherThird) }
        }
        let grandmothers = [Heir.motherMother, .fatherMother].filter { open($0) > 0 }
        for one in grandmothers { give(one, Part(1, 6 * grandmothers.count), .grandmother) }
        if open(.motherSibling) == 1 { give(.motherSibling, Part(1, 6), .motherSiblingSixth) }
        if open(.motherSibling) > 1 { give(.motherSibling, Part(1, 3), .motherSiblingsThird) }
        if child {
            if has(.father) { give(.father, Part(1, 6), .parentSixth) }
            else if open(.grandfather) > 0 && !withGrandfather { give(.grandfather, Part(1, 6), .grandfatherAsFather) }
        }
        let daughters = has(.daughter) || has(.sonDaughter)
        if !withGrandfather && !daughters {
            if open(.fullSister) > 0 && !has(.fullBrother) {
                n(.fullSister) == 1 ? give(.fullSister, Part(1, 2), .sisterHalf) : give(.fullSister, Part(2, 3), .sistersTwoThirds)
            }
            if open(.halfSister) > 0 && !has(.halfBrother) {
                if has(.fullBrother) { block(.halfSister, by: .fullBrother) }
                else if n(.fullSister) >= 2 { block(.halfSister, by: .fullSister) }
                else if n(.fullSister) == 1 { give(.halfSister, Part(1, 6), .halfSisterSixth) }
                else { n(.halfSister) == 1 ? give(.halfSister, Part(1, 2), .sisterHalf) : give(.halfSister, Part(2, 3), .sistersTwoThirds) }
            }
        }

        func fixed() -> Part { out.values.reduce(.zero) { $0 + $1.part } }
        /// Men take twice the share of women.
        func pair(_ man: Heir, _ woman: Heir, _ part: Part, _ reason: Reason, alone: Reason) {
            let men = open(man), women = open(woman), all = 2 * men + women
            guard all > 0 else { return }
            if men > 0 { give(man, part * Part(2 * men, all), women > 0 ? reason : part == .zero ? .nothingLeft : alone) }
            if women > 0 { give(woman, part * Part(women, all), part == .zero ? .nothingLeft : reason) }
        }

        var division = Division(shares: [])
        var closed = false
        if withGrandfather {
            closed = true
            let taken = fixed(), rest = Part(1) - taken
            let fullMen = open(.fullBrother), fullWomen = open(.fullSister), halfMen = open(.halfBrother), halfWomen = open(.halfSister)
            let heads = 2 * (fullMen + halfMen) + fullWomen + halfWomen, women = fullWomen + halfWomen
            if has(.husband), has(.mother), !daughters, fullMen + halfMen == 0, women == 1 {
                // Al-Akdariyya: half, third, sixth and half; then the grandfather and the sister share theirs
                let sister: Heir = fullWomen == 1 ? .fullSister : .halfSister
                give(.husband, Part(9, 27), .husbandHalf)
                give(.mother, Part(6, 27), .motherThird)
                give(.grandfather, Part(8, 27), .akdariyya)
                give(sister, Part(4, 27), .akdariyya)
                division.awl = true
            } else if !(rest > Part(1, 6)) {
                give(.grandfather, Part(1, 6), .grandfatherSharing)
                for h in [Heir.fullBrother, .fullSister, .halfBrother, .halfSister] where open(h) > 0 { give(h, .zero, .nothingLeft) }
            } else if madhhab == .maliki, has(.husband), n(.motherSibling) > 1, fullMen + halfMen > 0, !daughters, has(.mother) || !grandmothers.isEmpty {
                // Al-Malikiyya: without the grandfather these brothers would have had nothing
                give(.grandfather, rest, .grandfatherSharing)
                for h in [Heir.fullBrother, .fullSister, .halfBrother, .halfSister] where open(h) > 0 { block(h, by: .grandfather) }
            } else {
                var best = max(rest * Part(2, 2 + heads), rest * Part(1, 3))
                if taken > .zero { best = max(best, Part(1, 6)) }
                give(.grandfather, best, .grandfatherSharing)
                var left = rest - best
                if fullMen > 0 {
                    pair(.fullBrother, .fullSister, left, .withGrandfather, alone: .withGrandfather)
                    left = .zero
                } else if fullWomen > 0 {
                    let most = halfMen + halfWomen == 0 ? left : fullWomen == 1 ? Part(1, 2) : Part(2, 3), part = min(left, most)
                    give(.fullSister, part, .withGrandfather)
                    left = left - part
                }
                pair(.halfBrother, .halfSister, left, .withGrandfather, alone: .withGrandfather)
            }
        }

        // Those who take the rest, the nearest first
        var rest = Part(1) - fixed()
        if rest < .zero { rest = .zero }
        func take(_ heir: Heir, _ reason: Reason = .rest) {
            guard !closed, open(heir) > 0 else { return }
            closed = true
            last = heir
            give(heir, rest, rest == .zero ? .nothingLeft : reason)
        }
        var last: Heir = .son
        if !closed {
            if has(.son) {
                closed = true
                pair(.son, .daughter, rest, .children, alone: .sonOnly)
            } else if has(.sonSon) {
                closed = true
                last = .sonSon
                pair(.sonSon, .sonDaughter, rest, .sonChildren, alone: .sonSonOnly)
            } else if has(.father) {
                closed = true
                last = .father
                if child { give(.father, Part(1, 6) + rest, rest > .zero ? .fatherSixthRest : .parentSixth) } else { give(.father, rest, .rest) }
            } else if open(.grandfather) > 0 || out[.grandfather]?.reason == .grandfatherAsFather {
                closed = true
                last = .grandfather
                give(.grandfather, (child ? Part(1, 6) : .zero) + rest, .grandfatherAsFather)
            } else if has(.fullBrother) {
                closed = true
                last = .fullBrother
                if rest == .zero, n(.motherSibling) > 1, madhhab == .shafii || madhhab == .maliki {
                    // Al-Mushtaraka: children of one mother share the third alike
                    let full = n(.fullBrother) + n(.fullSister), all = full + n(.motherSibling)
                    for h in [Heir.motherSibling, .fullBrother, .fullSister] where has(h) { give(h, Part(1, 3) * Part(n(h), all), .sharedThird) }
                } else {
                    pair(.fullBrother, .fullSister, rest, .siblings, alone: .rest)
                }
            } else if open(.fullSister) > 0 && daughters {
                take(.fullSister, .sisterWithDaughters)
            } else if has(.halfBrother) {
                closed = true
                last = .halfBrother
                pair(.halfBrother, .halfSister, rest, .siblings, alone: .rest)
            } else if open(.halfSister) > 0 && daughters {
                take(.halfSister, .sisterWithDaughters)
            } else {
                for h in [Heir.fullNephew, .halfNephew, .fullUncle, .halfUncle, .fullCousin, .halfCousin] { take(h) }
            }
        } else {
            last = .grandfather
        }
        for heir in Heir.allCases where has(heir) && out[heir] == nil { block(heir, by: last) }

        // Too much or too little
        let sum = fixed()
        if sum > Part(1) {
            division.awl = true
            for h in order { let part = out[h]?.part ?? .zero; out[h]?.part = part / sum }
        } else if sum < Part(1) {
            let kin = order.filter { $0 != .husband && $0 != .wife && (out[$0]?.part ?? .zero) > .zero }
            let share = kin.reduce(Part.zero) { $0 + (out[$1]?.part ?? .zero) }
            if share > .zero {
                division.radd = true
                let whole = share + Part(1) - sum
                for h in kin { let part = out[h]?.part ?? .zero; out[h]?.part = part / share * whole }
            } else {
                division.left = Part(1) - sum
            }
        }
        division.shares = Heir.allCases.compactMap { out[$0] }.sorted { ($0.part > .zero ? 0 : 1) < ($1.part > .zero ? 0 : 1) }
        return division
    }
}
