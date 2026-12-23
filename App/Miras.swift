import SwiftUI

extension Heir {
    var name: String {
        let names: (String, String, String)
        switch self {
        case .husband: names = ("مێرد", "الزوج", "Husband")
        case .wife: names = ("ژن", "الزوجة", "Wife")
        case .son: names = ("کوڕ", "الابن", "Son")
        case .daughter: names = ("کچ", "البنت", "Daughter")
        case .sonSon: names = ("کوڕی کوڕ", "ابن الابن", "Son's son")
        case .sonDaughter: names = ("کچی کوڕ", "بنت الابن", "Son's daughter")
        case .father: names = ("باوک", "الأب", "Father")
        case .mother: names = ("دایک", "الأم", "Mother")
        case .grandfather: names = ("باپیر (باوکی باوک)", "الجد (أبو الأب)", "Grandfather (father's father)")
        case .motherMother: names = ("داپیر (دایکی دایک)", "الجدة (أم الأم)", "Grandmother (mother's mother)")
        case .fatherMother: names = ("داپیر (دایکی باوک)", "الجدة (أم الأب)", "Grandmother (father's mother)")
        case .fullBrother: names = ("برای دایک و باوکی", "الأخ الشقيق", "Full brother")
        case .fullSister: names = ("خوشکی دایک و باوکی", "الأخت الشقيقة", "Full sister")
        case .halfBrother: names = ("برای باوکی", "الأخ لأب", "Brother by the father")
        case .halfSister: names = ("خوشکی باوکی", "الأخت لأب", "Sister by the father")
        case .motherSibling: names = ("خوشک و برای دایکی", "الإخوة لأم", "Siblings by the mother")
        case .fullNephew: names = ("کوڕی برای دایک و باوکی", "ابن الأخ الشقيق", "Full brother's son")
        case .halfNephew: names = ("کوڕی برای باوکی", "ابن الأخ لأب", "Son of a brother by the father")
        case .fullUncle: names = ("مام", "العم الشقيق", "Father's full brother")
        case .halfUncle: names = ("مام (لە باوکەوە)", "العم لأب", "Father's brother by his father")
        case .fullCousin: names = ("کوڕی مام", "ابن العم الشقيق", "Son of a father's full brother")
        case .halfCousin: names = ("کوڕی مام (لە باوکەوە)", "ابن العم لأب", "Son of a father's half brother")
        }
        return pick(names)
    }
    var color: Color {
        let colors: [UInt32] = [0xE39A45, 0x3A86D8, 0xDD6F73, 0x1FAE86, 0x8B7BE0, 0x29A6B8, 0xC9A24A, 0xB0679F]
        return rgb(colors[(Heir.allCases.firstIndex(of: self) ?? 0) % colors.count])
    }
}

private func pick(_ t: (String, String, String)) -> String { Language.current == .ku ? t.0 : Language.current == .ar ? t.1 : t.2 }

extension Madhhab {
    var name: String {
        switch self {
        case .shafii: return pick(("شافیعی", "الشافعي", "Shafi'i"))
        case .hanafi: return pick(("حەنەفی", "الحنفي", "Hanafi"))
        case .maliki: return pick(("مالیکی", "المالكي", "Maliki"))
        case .hanbali: return pick(("حەنبەلی", "الحنبلي", "Hanbali"))
        }
    }
}

extension Reason {
    /// Why, and where that comes from.
    var words: (text: String, source: String) {
        let verse11 = "النساء ١١", verse12 = "النساء ١٢", verse176 = "النساء ١٧٦", sunnah = "البخاري ومسلم"
        switch self {
        case .husbandHalf: return (pick(("نیوە، چونکە منداڵ نییە", "النصف لعدم الفرع الوارث", "Half, as there are no children")), verse12)
        case .husbandQuarter: return (pick(("چارەک، چونکە منداڵ هەیە", "الربع لوجود الفرع الوارث", "A quarter, as there are children")), verse12)
        case .wifeQuarter: return (pick(("چارەک، چونکە منداڵ نییە", "الربع لعدم الفرع الوارث", "A quarter, as there are no children")), verse12)
        case .wifeEighth: return (pick(("هەشت یەک، چونکە منداڵ هەیە", "الثمن لوجود الفرع الوارث", "An eighth, as there are children")), verse12)
        case .daughterHalf: return (pick(("نیوە، بۆ یەک کچ", "النصف للبنت الواحدة", "Half, for one daughter")), verse11)
        case .daughtersTwoThirds: return (pick(("دوو لەسەر سێ، بۆ دوو کچ یان زیاتر", "الثلثان للبنتين فأكثر", "Two thirds, for two daughters or more")), verse11)
        case .children: return (pick(("کوڕ دوو ئەوەندەی کچ", "للذكر مثل حظ الأنثيين", "A son twice as much as a daughter")), verse11)
        case .sonOnly: return (pick(("ئەوەی دەمێنێتەوە", "الباقي تعصيبًا", "What remains")), verse11)
        case .sonDaughterHalf: return (pick(("نیوە، وەک کچ", "النصف كالبنت عند عدمها", "Half, like a daughter")), verse11)
        case .sonDaughtersTwoThirds: return (pick(("دوو لەسەر سێ، وەک کچان", "الثلثان كالبنات عند عدمهن", "Two thirds, like daughters")), verse11)
        case .sonDaughterSixth: return (pick(("شەش یەک، بۆ تەواوکردنی دوو لەسەر سێ", "السدس تكملة الثلثين", "A sixth, to complete two thirds")), "البخاري")
        case .sonChildren: return (pick(("کوڕ دوو ئەوەندەی کچ", "للذكر مثل حظ الأنثيين", "A man twice as much as a woman")), verse11)
        case .sonSonOnly: return (pick(("ئەوەی دەمێنێتەوە، وەک کوڕ", "الباقي تعصيبًا كالابن", "What remains, like a son")), sunnah)
        case .parentSixth: return (pick(("شەش یەک، چونکە منداڵ هەیە", "السدس لوجود الفرع الوارث", "A sixth, as there are children")), verse11)
        case .fatherSixthRest: return (pick(("شەش یەک و ئەوەی دەمێنێتەوە", "السدس فرضًا والباقي تعصيبًا", "A sixth, and what remains")), verse11)
        case .rest: return (pick(("ئەوەی دەمێنێتەوە بۆ نزیکترین پیاو", "الباقي لأولى رجل ذكر", "What remains, for the nearest man")), sunnah)
        case .motherThird: return (pick(("سێ یەک، چونکە منداڵ و کۆمەڵێک خوشک و برا نییە", "الثلث لعدم الفرع والجمع من الإخوة", "A third, as there are no children or several siblings")), verse11)
        case .motherThirdRest: return (pick(("سێ یەکی ئەوەی دوای هاوسەر دەمێنێتەوە", "ثلث الباقي (العمريتان)", "A third of what the spouse leaves")), "قضاء عمر")
        case .motherSixthSiblings: return (pick(("شەش یەک، چونکە دوو خوشک و برا یان زیاتر هەیە", "السدس لوجود جمع من الإخوة", "A sixth, as there are two siblings or more")), verse11)
        case .grandmother: return (pick(("شەش یەک بۆ داپیر", "السدس للجدة أو الجدتين", "A sixth, for one or both grandmothers")), "أبو داود والترمذي")
        case .grandfatherAsFather: return (pick(("وەک باوک، چونکە باوک نییە", "كالأب عند عدمه", "Like the father, who is not there")), "الإجماع")
        case .grandfatherSharing: return (pick(("باشترین بەش بۆ باپیر لەگەڵ خوشک و برا", "الأحظ للجد مع الإخوة", "The best share for him beside siblings")), "زيد بن ثابت")
        case .withGrandfather: return (pick(("ئەوەی دوای باپیر دەمێنێتەوە", "الباقي بعد الجد", "What the grandfather leaves")), "زيد بن ثابت")
        case .sisterHalf: return (pick(("نیوە، بۆ یەک خوشک", "النصف للأخت الواحدة", "Half, for one sister")), verse176)
        case .sistersTwoThirds: return (pick(("دوو لەسەر سێ، بۆ دوو خوشک یان زیاتر", "الثلثان للأختين فأكثر", "Two thirds, for two sisters or more")), verse176)
        case .siblings: return (pick(("برا دوو ئەوەندەی خوشک", "للذكر مثل حظ الأنثيين", "A brother twice as much as a sister")), verse176)
        case .sisterWithDaughters: return (pick(("ئەوەی دوای کچان دەمێنێتەوە", "الباقي عصبةً مع البنات", "What the daughters leave")), "البخاري")
        case .halfSisterSixth: return (pick(("شەش یەک، بۆ تەواوکردنی دوو لەسەر سێ", "السدس تكملة الثلثين", "A sixth, to complete two thirds")), "الإجماع")
        case .motherSiblingSixth: return (pick(("شەش یەک، بۆ یەک کەس", "السدس للواحد", "A sixth, for one")), verse12)
        case .motherSiblingsThird: return (pick(("سێ یەک، ژن و پیاو وەک یەک", "الثلث بالسوية بين الذكر والأنثى", "A third, men and women alike")), verse12)
        case .sharedThird: return (pick(("هەموو لە سێ یەکدا هاوبەشن (المشتركة)", "يشتركون في الثلث (المشتركة)", "All share the third (al-Mushtaraka)")), "قضاء عمر")
        case .akdariyya: return (pick(("بەشی باپیر و خوشک کۆ دەکرێتەوە (الأكدرية)", "يجمع نصيب الجد والأخت (الأكدرية)", "Grandfather and sister share theirs (al-Akdariyya)")), "زيد بن ثابت")
        case .blocked: return ("", "")
        case .nothingLeft: return (pick(("هیچ نەماوەتەوە", "استغرقت الفروض التركة", "Nothing remains")), sunnah)
        }
    }
}

func money(_ value: Int) -> String {
    let digits = String(abs(value))
    var out = ""
    for (i, c) in digits.enumerated() {
        if i > 0 && (digits.count - i) % 3 == 0 { out += "," }
        out.append(c)
    }
    let sign = value < 0 ? "-" : ""
    return sign + (Language.current == .en ? out : String(out.map { c in c == "," ? "٬" : (c.wholeNumberValue.flatMap { arabicDigits($0).first } ?? c) }))
}

/// A whole amount that is written with groups of three, in any digits.
struct AmountField: View {
    let title: String
    var note = ""
    @Binding var value: Int
    @State private var text = ""
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                if !note.isEmpty { Text(note).font(.caption).foregroundStyle(.white.opacity(0.7)) }
            }
            Spacer(minLength: 8)
            TextField(money(0), text: $text)
                .keyboardType(.numberPad).multilineTextAlignment(.trailing).font(.headline.monospacedDigit())
                .environment(\.layoutDirection, .leftToRight)
                .focused($focused)
                .padding(.horizontal, 12).frame(maxWidth: 170, minHeight: 40)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
        .onAppear { text = value == 0 ? "" : money(value) }
        .onChange(of: text) { _, new in
            value = Int(new.compactMap(\.wholeNumberValue).prefix(15).map(String.init).joined()) ?? 0
            let tidy = value == 0 ? "" : money(value)
            if tidy != new { text = tidy }
        }
    }
}

final class MirasModel: ObservableObject {
    @Published var man = true { didSet { people[man ? .husband : .wife] = nil } }
    @Published var estate = 0
    @Published var funeral = 0
    @Published var debts = 0
    @Published var will = 0
    @Published var people: [Heir: Int] = [:]

    var afterDebts: Int { max(0, estate - funeral - debts) }
    /// At most a third of what the debts leave.
    var paidWill: Int { min(will, afterDebts / 3) }
    var net: Int { afterDebts - paidWill }
}

struct MirasView: View {
    @EnvironmentObject private var model: MirasModel
    @AppStorage("madhhab") private var madhhab = Madhhab.shafii.rawValue
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                card {
                    Text(tr("deceased")).font(.headline)
                    Segments(items: [("man", tr("man")), ("woman", tr("woman"))], chosen: Binding(get: { model.man ? "man" : "woman" }, set: { model.man = $0 == "man" }))
                }
                card {
                    AmountField(title: tr("estate"), value: $model.estate)
                    line
                    AmountField(title: tr("funeral"), value: $model.funeral)
                    line
                    AmountField(title: tr("debts"), value: $model.debts)
                    line
                    AmountField(title: tr("will"), note: tr("willNote"), value: $model.will)
                    line
                    HStack {
                        Text(tr("net")).font(.headline)
                        Spacer()
                        Text(money(model.net)).font(.title3.bold()).foregroundStyle(Color.mintAccent)
                    }
                    if model.will > model.paidWill { Text(tr("willCut")).font(.footnote).foregroundStyle(rgb(0xFFE9BD)) }
                }
                card {
                    Text(tr("madhhab")).font(.headline)
                    Segments(items: Madhhab.allCases.map { ($0.rawValue, $0.name) }, chosen: $madhhab)
                }
                NavigationLink(value: DailyPage.heirs) { bigLabel(tr("nextHeirs")) }.buttonStyle(.plain)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("miras")).navigationBarTitleDisplayMode(.inline)
    }
}

/// Looks like the main button, for links.
func bigLabel(_ title: String) -> some View {
    Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 52).background(Color.mintAccent, in: Capsule()).foregroundStyle(Color.deepInk)
}

/// Less, a number and more, on glass.
struct Counter: View {
    @Binding var value: Int
    var range = 0...99
    var label = ""
    var body: some View {
        HStack(spacing: 2) {
            button("minus", value > range.lowerBound) { value -= 1 }
            Text(num(value)).font(.headline.monospacedDigit()).frame(minWidth: 34).contentTransition(.numericText())
            button("plus", value < range.upperBound) { value += 1 }
        }
        .background(.white.opacity(0.12), in: Capsule())
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label).accessibilityValue(num(value))
        .accessibilityAdjustableAction { direction in
            if direction == .increment, value < range.upperBound { value += 1 }
            if direction == .decrement, value > range.lowerBound { value -= 1 }
        }
    }
    private func button(_ icon: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { action() } } label: { Image(systemName: icon).font(.subheadline.bold()).frame(width: 40, height: 38).contentShape(Rectangle()) }
            .buttonStyle(.plain).disabled(!on).opacity(on ? 1 : 0.35)
    }
}

struct HeirsView: View {
    @EnvironmentObject private var model: MirasModel
    @State private var more = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                group([model.man ? .wife : .husband, .son, .daughter])
                group([.father, .mother])
                group([.fullBrother, .fullSister])
                Button { withAnimation { more.toggle() } } label: {
                    HStack {
                        Text(tr("moreHeirs")).font(.headline)
                        Spacer()
                        Image(systemName: more ? "chevron.up" : "chevron.down").font(.footnote.bold())
                    }
                    .padding(16).plate(26).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if more {
                    group([.sonSon, .sonDaughter])
                    group([.grandfather, .motherMother, .fatherMother])
                    group([.halfBrother, .halfSister, .motherSibling])
                    group([.fullNephew, .halfNephew, .fullUncle, .halfUncle, .fullCousin, .halfCousin])
                }
                Text(tr("heirsHint")).font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                NavigationLink(value: DailyPage.shares) { bigLabel(tr("showShares")) }
                    .buttonStyle(.plain).disabled(model.people.isEmpty).opacity(model.people.isEmpty ? 0.45 : 1)
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("whoLives")).navigationBarTitleDisplayMode(.inline)
        .onAppear { more = model.people.keys.contains { ![.wife, .husband, .son, .daughter, .father, .mother, .fullBrother, .fullSister].contains($0) } }
    }

    private func group(_ heirs: [Heir]) -> some View {
        card {
            ForEach(heirs) { heir in
                if heir != heirs.first { line }
                let count = Binding(get: { model.people[heir] ?? 0 }, set: { model.people[heir] = $0 > 0 ? $0 : nil })
                if heir.single {
                    Toggle(isOn: Binding(get: { count.wrappedValue > 0 }, set: { count.wrappedValue = $0 ? 1 : 0 })) { Text(heir.name).font(.headline) }
                } else {
                    HStack {
                        Text(heir.name).font(.headline)
                        Spacer(minLength: 8)
                        Counter(value: count, range: 0...(heir == .wife ? 4 : 50), label: heir.name)
                    }
                }
            }
        }
    }
}

struct SharesView: View {
    @EnvironmentObject private var model: MirasModel
    @AppStorage("madhhab") private var madhhab = Madhhab.shafii.rawValue

    private func percent(_ part: Part) -> String {
        let tenths = Int((part.value * 1000).rounded())
        let text = tenths % 10 == 0 ? num(tenths / 10) : "\(num(tenths / 10))\(Language.current == .en ? "." : "٫")\(num(tenths % 10))"
        return text + (Language.current == .en ? "%" : "٪")
    }
    private func amount(_ part: Part) -> Int { Int((Double(model.net) * part.value).rounded()) }
    private func fraction(_ part: Part) -> String { "\u{2066}\(num(part.top))/\(num(part.bottom))\u{2069}" }

    var body: some View {
        let school = Madhhab(rawValue: madhhab) ?? .shafii
        let result = Inheritance.divide(model.people, madhhab: school)
        ScrollView {
            VStack(spacing: 12) {
                ring(result)
                ForEach(result.shares) { share in share.part > .zero ? AnyView(row(share)) : AnyView(without(share)) }
                if result.left > .zero {
                    note("tray.full.fill", "\(tr("leftOver")): \(fraction(result.left))\(model.net > 0 ? " · \(money(amount(result.left)))" : "")", tr("leftOverHint"))
                }
                if result.awl { note("arrow.down.right.and.arrow.up.left", "العول", tr("awlHint")) }
                if result.radd { note("arrow.uturn.backward", "الرد", tr("raddHint")) }
                note("exclamationmark.triangle.fill", tr("askScholar"), tr("askScholarHint"))
                CopyButton(text(result, school), titled: true).padding(.top, 4)
            }
            .padding(16)
        }
        .foregroundStyle(.white)
        .background { Backdrop() }
        .navigationTitle(tr("shares")).navigationBarTitleDisplayMode(.inline)
    }

    private func ring(_ result: Division) -> some View {
        var start = 0.0
        let arcs: [(Heir, Double, Double)] = result.shares.filter { $0.part > .zero }.map { share in
            defer { start += share.part.value }
            return (share.heir, start, start + share.part.value)
        }
        return ZStack {
            Circle().stroke(.white.opacity(0.14), lineWidth: 24)
            ForEach(arcs, id: \.0) { arc in
                Circle().trim(from: arc.1 + 0.002, to: max(arc.2 - 0.002, arc.1 + 0.003)).stroke(arc.0.color, lineWidth: 24).rotationEffect(.degrees(-90))
            }
            if model.net > 0 { Text(money(model.net)).font(.headline).minimumScaleFactor(0.5).lineLimit(1).padding(34) }
        }
        .frame(width: 150, height: 150).padding(.vertical, 14)
        .accessibilityHidden(true)
    }

    private func row(_ share: Share) -> some View {
        let words = share.reason.words
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Circle().fill(share.heir.color).frame(width: 11, height: 11)
                Text(say(share.count > 1 ? "\(share.heir.name) × \(num(share.count))" : share.heir.name)).font(.headline)
                Spacer(minLength: 6)
                Text(model.net > 0 ? money(amount(share.part)) : percent(share.part)).font(.title3.bold())
            }
            HStack(spacing: 10) {
                Text(fraction(share.part)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                if model.net > 0 { Text(percent(share.part)).font(.subheadline).foregroundStyle(.white.opacity(0.75)) }
                Spacer(minLength: 6)
                if share.count > 1 {
                    Text(say("\(tr("each")): \(model.net > 0 ? money(amount(share.each)) : percent(share.each))")).font(.subheadline.weight(.semibold))
                }
            }
            line
            HStack(alignment: .firstTextBaseline) {
                Text(words.text).font(.subheadline)
                Spacer(minLength: 8)
                Text(words.source).font(.caption.weight(.semibold)).foregroundStyle(Color.mintAccent)
            }
        }
        .padding(15).plate(24)
        .accessibilityElement(children: .combine)
    }
    private func why(_ share: Share) -> String { share.by.map { "\(tr("blockedBy")) \($0.name)" } ?? share.reason.words.text }
    private func without(_ share: Share) -> some View {
        HStack {
            Text(share.heir.name).font(.headline)
            Spacer(minLength: 8)
            Text(why(share)).font(.subheadline).multilineTextAlignment(.trailing)
        }
        .foregroundStyle(.white.opacity(0.75))
        .padding(15).plate(24)
    }
    private func note(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.headline).foregroundStyle(rgb(0xFFE9BD)).frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(text).font(.footnote).foregroundStyle(.white.opacity(0.8))
            }
            Spacer(minLength: 0)
        }
        .padding(15).plate(24)
    }

    private func text(_ result: Division, _ school: Madhhab) -> String {
        var lines = ["\(tr("miras")) (\(school.name))"]
        if model.net > 0 { lines.append("\(tr("net")): \(money(model.net))") }
        for share in result.shares {
            if share.part > .zero {
                var line = "• \(share.heir.name)\(share.count > 1 ? " × \(num(share.count))" : ""): \(fraction(share.part)) = \(percent(share.part))"
                if model.net > 0 { line += " = \(money(amount(share.part)))" }
                if share.count > 1 { line += " (\(tr("each")): \(model.net > 0 ? money(amount(share.each)) : percent(share.each)))" }
                lines.append(line + " (\(share.reason.words.text)، \(share.reason.words.source))")
            } else {
                lines.append("• \(share.heir.name): \(why(share))")
            }
        }
        if result.left > .zero { lines.append("• \(tr("leftOver")): \(fraction(result.left))") }
        lines.append(tr("askScholar"))
        return lines.joined(separator: "\n")
    }
}
