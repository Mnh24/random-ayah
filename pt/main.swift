import Foundation
typealias P = [Heir: Int]
var bad = 0
func t(_ name: String, _ p: P, _ m: Madhhab = .shafii, _ want: [Heir: (Int, Int)]) {
    let d = Inheritance.divide(p, madhhab: m)
    for (h, w) in want { let got = d.shares.first { $0.heir == h }?.part ?? Part(-1); if got != Part(w.0, w.1) { bad += 1; print("WRONG", name, m, h, got, "want", w) } }
}
t("wife2s1d", [.wife: 1, .son: 2, .daughter: 1, .fullBrother: 1], .shafii, [.wife: (1,8), .son: (7,10), .daughter: (7,40), .fullBrother: (0,1)])
t("umariyya1", [.husband: 1, .father: 1, .mother: 1], .hanafi, [.husband: (1,2), .mother: (1,6), .father: (1,3)])
t("umariyya2", [.wife: 1, .father: 1, .mother: 1], .maliki, [.wife: (1,4), .mother: (1,4), .father: (1,2)])
t("minbariyya", [.wife: 1, .daughter: 2, .father: 1, .mother: 1], .shafii, [.wife: (3,27), .daughter: (16,27), .father: (4,27), .mother: (4,27)])
t("awl7", [.husband: 1, .fullSister: 2], .shafii, [.husband: (3,7), .fullSister: (4,7)])
t("awl8", [.husband: 1, .fullSister: 1, .mother: 1], .shafii, [.husband: (3,8), .fullSister: (3,8), .mother: (2,8)])
t("awl10", [.husband: 1, .fullSister: 2, .motherSibling: 2, .mother: 1], .shafii, [.husband: (3,10), .fullSister: (4,10), .motherSibling: (2,10), .mother: (1,10)])
t("awl13", [.wife: 1, .fullSister: 2, .mother: 1], .shafii, [.wife: (3,13), .fullSister: (8,13), .mother: (2,13)])
for m in Madhhab.allCases {
    let shared = m == .shafii || m == .maliki
    t("mushtaraka", [.husband: 1, .mother: 1, .motherSibling: 2, .fullBrother: 1, .fullSister: 1], m, [.husband: (1,2), .mother: (1,6), .motherSibling: shared ? (1,6) : (1,3), .fullBrother: shared ? (1,12) : (0,1), .fullSister: shared ? (1,12) : (0,1)])
    t("akdariyya", [.husband: 1, .mother: 1, .grandfather: 1, .fullSister: 1], m, m == .hanafi ? [.husband: (1,2), .mother: (1,3), .grandfather: (1,6), .fullSister: (0,1)] : [.husband: (9,27), .mother: (6,27), .grandfather: (8,27), .fullSister: (4,27)])
    t("kharqa", [.mother: 1, .grandfather: 1, .fullSister: 1], m, m == .hanafi ? [.mother: (1,3), .grandfather: (2,3)] : [.mother: (1,3), .grandfather: (4,9), .fullSister: (2,9)])
    t("malikiyya", [.husband: 1, .mother: 1, .grandfather: 1, .motherSibling: 2, .halfBrother: 1], m, m == .hanafi || m == .maliki ? [.grandfather: (1,3), .halfBrother: (0,1), .motherSibling: (0,1)] : [.grandfather: (1,6), .halfBrother: (1,6)])
    t("gm with father", [.father: 1, .fatherMother: 1], m, m == .hanbali ? [.fatherMother: (1,6), .father: (5,6)] : [.fatherMother: (0,1), .father: (1,1)])
}
t("sister with daughters", [.daughter: 1, .sonDaughter: 1, .fullSister: 1, .halfBrother: 1], .shafii, [.daughter: (1,2), .sonDaughter: (1,6), .fullSister: (1,3), .halfBrother: (0,1)])
t("radd", [.mother: 1, .daughter: 1], .shafii, [.mother: (1,4), .daughter: (3,4)])
t("radd wife", [.wife: 1, .mother: 1, .motherSibling: 2], .shafii, [.wife: (1,4), .mother: (1,4), .motherSibling: (1,2)])
t("muadda", [.grandfather: 1, .fullBrother: 1, .halfBrother: 1], .shafii, [.grandfather: (1,3), .fullBrother: (2,3), .halfBrother: (0,1)])
t("ashriyya", [.grandfather: 1, .fullSister: 1, .halfBrother: 1], .shafii, [.grandfather: (2,5), .fullSister: (1,2), .halfBrother: (1,10)])
t("ishriniyya", [.grandfather: 1, .fullSister: 1, .halfSister: 2], .shafii, [.grandfather: (2,5), .fullSister: (1,2), .halfSister: (1,10)])
t("mukhtasara", [.mother: 1, .grandfather: 1, .fullSister: 1, .halfBrother: 1, .halfSister: 1], .shafii, [.mother: (1,6), .grandfather: (5,18), .fullSister: (1,2), .halfBrother: (1,27), .halfSister: (1,54)])
t("tisiniyya", [.mother: 1, .grandfather: 1, .fullSister: 1, .halfBrother: 2, .halfSister: 1], .hanbali, [.mother: (1,6), .grandfather: (5,18), .fullSister: (1,2), .halfBrother: (4,90), .halfSister: (1,90)])
t("2 full 1 half bro", [.fullSister: 2, .halfBrother: 1, .halfSister: 1], .shafii, [.fullSister: (2,3), .halfBrother: (2,9), .halfSister: (1,9)])
t("half sis blocked", [.fullSister: 2, .halfSister: 1, .fullUncle: 1], .shafii, [.fullSister: (2,3), .halfSister: (0,1), .fullUncle: (1,3)])
t("1 full 1 half", [.fullSister: 1, .halfSister: 1, .fullUncle: 1], .shafii, [.fullSister: (1,2), .halfSister: (1,6), .fullUncle: (1,3)])
t("two daughters, son's children", [.daughter: 2, .sonSon: 1, .sonDaughter: 1], .shafii, [.daughter: (2,3), .sonSon: (2,9), .sonDaughter: (1,9)])
t("daughter father", [.daughter: 1, .father: 1], .shafii, [.daughter: (1,2), .father: (1,2)])
t("daughter gf", [.daughter: 1, .grandfather: 1, .motherSibling: 1], .shafii, [.daughter: (1,2), .grandfather: (1,2), .motherSibling: (0,1)])
t("two grandmothers", [.motherMother: 1, .fatherMother: 1, .fullBrother: 1], .shafii, [.motherMother: (1,12), .fatherMother: (1,12), .fullBrother: (5,6)])
t("husband only", [.husband: 1], .shafii, [.husband: (1,2)])
t("mother sixth by blocked siblings", [.mother: 1, .father: 1, .fullBrother: 2], .shafii, [.mother: (1,6), .father: (5,6), .fullBrother: (0,1)])
t("daughter gf sister", [.daughter: 1, .grandfather: 1, .fullSister: 1], .shafii, [.daughter: (1,2), .grandfather: (1,3), .fullSister: (1,6)])
t("gf awl", [.husband: 1, .daughter: 2, .mother: 1, .grandfather: 1, .fullBrother: 1], .shafii, [.husband: (3,15), .daughter: (8,15), .mother: (2,15), .grandfather: (2,15), .fullBrother: (0,1)])
t("umm al-furukh", [.husband: 1, .mother: 1, .fullSister: 1, .halfSister: 1, .motherSibling: 2], .shafii, [.husband: (3,10), .mother: (1,10), .fullSister: (3,10), .halfSister: (1,10), .motherSibling: (2,10)])
var g = SystemRandomNumberGenerator(), runs = 0
for _ in 0..<300000 {
    var p: P = [:]
    for h in Heir.allCases where Int.random(in: 0..<3, using: &g) == 0 { p[h] = h.single ? 1 : Int.random(in: 1...4, using: &g) }
    if p[.husband] != nil { p[.wife] = nil }
    for m in Madhhab.allCases {
        let d = Inheritance.divide(p, madhhab: m); runs += 1
        let s = d.shares.reduce(d.left) { $0 + $1.part }
        if !p.isEmpty && (s != Part(1) || d.shares.contains { $0.part < .zero } || d.shares.count != p.count) { bad += 1; if bad < 15 { print("SUM", m, p.map { "\($0.key)\($0.value)" }, s, d.shares.map { "\($0.heir)=\($0.part)" }) } }
    }
}
print("runs", runs, "bad", bad)
