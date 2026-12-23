enum Madhhab: String, CaseIterable { case shafii, hanafi, maliki, hanbali }
func three(_ ku: String, _ ar: String, _ en: String) -> String { ku }
enum Pose { case takbir, folded, ruku, standing, sujud, sitting, salam, none }
struct LearnStep {
    let title: String, text: String
    var icon = "", pose = Pose.none
    /// Words to say, how often, and where they come from.
    var words = "", times = 1, source = ""
    /// Situations of Hisn al-Muslim with more duas for this step.
    var duas: [Int] = []
    /// What the step is in the school that was chosen.
    var rule: [Madhhab: String] = [:]
}

struct PilgrimStage: Identifiable {
    let id: String, title: String, steps: [LearnStep]
    /// Rounds that are counted, "tawaf" or "sai".
    var counts: String?

    static var umrah: [PilgrimStage] { [
        PilgrimStage(id: "ihram", title: three("ئیحرام", "الإحرام", "Ihram"), steps: [
            LearnStep(title: three("ئامادەبوون", "الاستعداد", "Getting ready"), text: three("پێش میقات خۆت بشۆ و بۆنی خۆش لە لاشەت بدە. پیاو دوو پارچەی سپی نەدووراو دەپۆشێت، ژن جلی ئاسایی خۆی بەبێ نیقاب و دەستکێش.", "اغتسل وتطيب في بدنك قبل الميقات. الرجل يلبس إزارًا ورداءً، والمرأة ثيابها بلا نقاب ولا قفازين.", "Before the miqat take a bath and scent the body. A man wears two unsewn cloths, a woman her usual clothes without a face veil or gloves."), source: "البخاري ١٥٣٩ · ١٨٣٨"),
            LearnStep(title: three("نییەت لە میقات", "النية من الميقات", "Intention at the miqat"), text: three("لە میقاتەوە نییەت بهێنە و بڵێ:", "انوِ من الميقات وقل:", "At the miqat intend it and say:"), words: "لَبَّيْكَ اللَّهُمَّ عُمْرَةً", source: "مسلم"),
            LearnStep(title: three("تەلبیە", "التلبية", "Talbiyah"), text: three("تا دەگەیتە تەواف زۆر دووبارەی بکەرەوە.", "أكثر منها حتى تبدأ الطواف.", "Say it often until the tawaf begins."), words: "لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ وَالنِّعْمَةَ لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ", source: "البخاري ١٥٤٩ · مسلم ١١٨٤", duas: [113]),
            LearnStep(title: three("قەدەغەکراوەکان", "المحظورات", "What is not allowed"), text: three("لە ئیحرامدا: تاشین و کورتکردنەوەی مو و نینۆک، بۆنی خۆش، ڕاوکردن، مارەکردن و چوونە لای هاوسەر. بۆ پیاو: جلی دووراو و داپۆشینی سەر.", "حلق الشعر وتقليم الأظفار، والطيب، والصيد، وعقد النكاح، والجماع، وللرجل: المخيط وتغطية الرأس.", "In ihram: cutting hair or nails, scent, hunting, marriage contracts and relations. For men: sewn clothes and covering the head."), source: "البخاري ١٥٤٢ · مسلم ١١٧٧")
        ]),
        PilgrimStage(id: "tawaf", title: three("تەواف", "الطواف", "Tawaf"), steps: [
            LearnStep(title: three("لە بەردە ڕەشەکەوە", "من الحجر الأسود", "From the Black Stone"), text: three("بە دەستنوێژەوە، کەعبە لە لای چەپتەوە بێت. هەر سووڕێک لە بەردە ڕەشەکەوە دەست پێ دەکات و هەر لەوێ تەواو دەبێت. ئاماژەی بۆ بکە و بڵێ:", "على طهارة والكعبة عن يسارك. يبدأ كل شوط من الحجر الأسود وينتهي إليه. أشر إليه وقل:", "With wudu and the Kaaba on your left. Each round begins and ends at the Black Stone. Point to it and say:"), words: "اللَّهُ أَكْبَرُ", source: "البخاري ١٦١٣", duas: [114]),
            LearnStep(title: three("نێوان ڕوکنی یەمانی و بەردە ڕەشەکە", "بين الركن اليماني والحجر الأسود", "Between the two corners"), text: three("لەو نێوانەدا ئەم ئایەتە بخوێنە. لە شوێنەکانی تردا چۆن دەتەوێت نزا بکە.", "تقرأ هذه الآية بينهما، وتدعو في سائر الطواف بما شئت.", "Read this ayah there. Elsewhere make any dua you wish."), words: "رَبَّنَآ ءَاتِنَا فِى ٱلدُّنْيَا حَسَنَةً وَفِى ٱلْـَٔاخِرَةِ حَسَنَةً وَقِنَا عَذَابَ ٱلنَّارِ", source: "البقرة ٢٠١ · أبو داود", duas: [115]),
            LearnStep(title: three("دوو ڕکات و زەمزەم", "ركعتان وزمزم", "Two rakahs and Zamzam"), text: three("دوای ٧ سووڕ دوو ڕکات لە پشت مەقامی ئیبراهیم بکە، ئەگەر جێگا نەبوو لە هەر شوێنێکی مزگەوتەکە. پاشان ئاوی زەمزەم بخۆرەوە.", "بعد ٧ أشواط صلِّ ركعتين خلف مقام إبراهيم، أو حيث تيسر، ثم اشرب من زمزم.", "After 7 rounds pray two rakahs behind the station of Ibrahim, or anywhere in the mosque. Then drink Zamzam."), source: "مسلم ١٢١٨")
        ], counts: "tawaf"),
        PilgrimStage(id: "sai", title: three("سەعی", "السعي", "Sa'i"), steps: [
            LearnStep(title: three("لە سەفاوە", "من الصفا", "From Safa"), text: three("لە سەفاوە دەست پێ بکە. چوون بۆ مەڕوە یەک جارە و گەڕانەوە بۆ سەفا جارێکی تر. حەوتەم لە مەڕوە تەواو دەبێت.", "ابدأ بالصفا. الذهاب إلى المروة شوط والرجوع شوط، والسابع ينتهي بالمروة.", "Begin at Safa. To Marwah is one and back to Safa another. The seventh ends at Marwah."), words: "إِنَّ ٱلصَّفَا وَٱلْمَرْوَةَ مِن شَعَآئِرِ ٱللَّهِ", source: "البقرة ١٥٨ · مسلم ١٢١٨", duas: [116]),
            LearnStep(title: three("نێوان دوو نیشانە سەوزەکە", "بين العلمين الأخضرين", "Between the green lights"), text: three("پیاو لەو نێوانەدا خێرا دەڕوات، ژن بە ئاسایی.", "يسرع الرجل بينهما، وتمشي المرأة.", "Men walk fast there, women as usual."), source: "البخاري ١٦١٧")
        ], counts: "sai"),
        PilgrimStage(id: "shave", title: three("تاشین", "الحلق", "Shaving"), steps: [
            LearnStep(title: three("تاشین یان کورتکردنەوە", "الحلق أو التقصير", "Shaving or cutting"), text: three("پیاو سەری دەتاشێت یان لە هەموو لایەک کورتی دەکاتەوە، تاشین چاکترە. ژن بە ئەندازەی سەری پەنجەیەک لە قژی دەبڕێت. بەمە عومرەکە تەواو دەبێت.", "الرجل يحلق أو يقصر من جميع رأسه، والحلق أفضل. والمرأة تقص قدر أنملة. وبذلك تمت العمرة.", "A man shaves or cuts all around, shaving is better. A woman cuts a fingertip's length. With that the umrah is complete."), source: "البخاري ١٧٢٧ · أبو داود")
        ])
    ] }
    static var hajj: [PilgrimStage] { [
        PilgrimStage(id: "d8", title: three("٨ی ذو الحجة", "٨ ذو الحجة", "8 Dhul Hijjah"), steps: [
            LearnStep(title: three("ئیحرام بۆ حەج", "الإحرام بالحج", "Ihram for Hajj"), text: three("لە شوێنی خۆتەوە ئیحرام ببەستە و بڵێ «لَبَّيْكَ حَجًّا»، پاشان تەلبیە.", "أحرم من مكانك وقل «لَبَّيْكَ حَجًّا» ثم لبِّ.", "Enter ihram where you stay, say «لَبَّيْكَ حَجًّا», then the talbiyah."), source: "مسلم ١٢١٨", duas: [113]),
            LearnStep(title: three("مینا", "منى", "Mina"), text: three("بڕۆ بۆ مینا. نیوەڕۆ، عەسر، ئێوارە، خەوتنان و بەیانی لەوێ بکە، چوار ڕکاتییەکان بە دوو ڕکات. شەوەکە لەوێ بمێنەرەوە.", "اذهب إلى منى وصلِّ بها الظهر والعصر والمغرب والعشاء والفجر، قصرًا بلا جمع، وبت بها.", "Go to Mina and pray Dhuhr to Fajr there, the prayers of 4 as 2. Stay the night."), source: "مسلم ١٢١٨")
        ]),
        PilgrimStage(id: "d9", title: three("٩ی ذو الحجة", "٩ ذو الحجة", "9 Dhul Hijjah"), steps: [
            LearnStep(title: three("عەرەفە", "عرفة", "Arafah"), text: three("گەورەترین ڕوکنی حەج. دوای خۆرهەڵاتن بڕۆ. نیوەڕۆ و عەسر پێکەوە و بە کورتی بکە. تا خۆرئاوابوون نزا و زیکر بکە.", "ركن الحج الأعظم. اذهب بعد طلوع الشمس، واجمع الظهر والعصر قصرًا، وادعُ حتى تغرب الشمس.", "The greatest pillar of Hajj. Go after sunrise. Pray Dhuhr and Asr together and shortened. Make dua until sunset."), words: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", source: "الترمذي ٣٥٨٥", duas: [117]),
            LearnStep(title: three("موزدەلیفە", "مزدلفة", "Muzdalifah"), text: three("دوای خۆرئاوابوون بڕۆ. ئێوارە و خەوتنان پێکەوە لەوێ بکە و شەوەکە بمێنەرەوە.", "ادفع بعد الغروب، واجمع بها المغرب والعشاء، وبت بها.", "Leave after sunset. Pray Maghrib and Isha together there and stay the night."), source: "مسلم ١٢١٨", duas: [118])
        ]),
        PilgrimStage(id: "d10", title: three("ڕۆژی جەژن", "يوم النحر", "Day of Eid"), steps: [
            LearnStep(title: three("جەمرەی عەقەبە", "رمي جمرة العقبة", "The large Jamrah"), text: three("٧ بەردی بچووک یەک یەک بهاوێژە و لەگەڵ هەر یەکێکدا بڵێ «اللَّهُ أَكْبَرُ». تەلبیە لێرە دەوەستێت.", "ارمها بسبع حصيات وكبر مع كل حصاة، وتقطع التلبية.", "Throw 7 small stones one by one, saying «اللَّهُ أَكْبَرُ» with each. The talbiyah ends here."), source: "مسلم ١٢١٨", duas: [119]),
            LearnStep(title: three("قوربانی و تاشین", "النحر والحلق", "Sacrifice and shaving"), text: three("ئەوەی تەمەتتوع یان قیرانی کردووە قوربانی دەکات. پاشان سەری دەتاشێت یان کورتی دەکاتەوە.", "ينحر المتمتع والقارن هديه، ثم يحلق أو يقصر.", "Who does tamattu or qiran offers a sacrifice, then shaves or cuts the hair."), source: "البقرة ١٩٦", duas: [124]),
            LearnStep(title: three("تەوافی ئیفاضە و سەعی", "طواف الإفاضة والسعي", "Tawaf al-Ifadah and sa'i"), text: three("ڕوکنێکی حەجە: ٧ سووڕ، پاشان سەعی.", "ركن من أركان الحج: ٧ أشواط، ثم السعي.", "A pillar of Hajj: 7 rounds, then the sa'i."), source: "الحج ٢٩")
        ], counts: "tawaf"),
        PilgrimStage(id: "d11", title: three("١١ تا ١٣", "١١ إلى ١٣", "11 to 13"), steps: [
            LearnStep(title: three("سێ جەمرەکە", "الجمرات الثلاث", "The three Jamarat"), text: three("شەوەکان لە مینا بمێنەرەوە. هەموو ڕۆژێک دوای نیوەڕۆ ٧ بەرد بهاوێژە بۆ بچووک، ناوەڕاست و گەورە. دوای یەکەم و دووەم نزا بکە.", "بت بمنى، وارم بعد الزوال كل يوم الصغرى ثم الوسطى ثم الكبرى بسبع سبع، وادعُ بعد الأولى والثانية.", "Stay the nights in Mina. Each day after noon throw 7 stones at the small, the middle and the large one. Make dua after the first two."), source: "البخاري ١٧٥١"),
            LearnStep(title: three("زوو ڕۆیشتن", "التعجل", "Leaving early"), text: three("دەتوانیت لە ڕۆژی ١٢ پێش خۆرئاوابوون بڕۆیت.", "لك أن تتعجل في اليوم ١٢ قبل الغروب.", "You may leave on the 12th before sunset."), source: "البقرة ٢٠٣")
        ]),
        PilgrimStage(id: "bye", title: three("ماڵئاوایی", "الوداع", "Farewell"), steps: [
            LearnStep(title: three("تەوافی ماڵئاوایی", "طواف الوداع", "Farewell tawaf"), text: three("کۆتا شت پێش گەڕانەوە ٧ سووڕە. ژنێک کە لە حەیز یان نیفاسدا بێت لێی خۆش بووە.", "آخر عهدك بالبيت ٧ أشواط، وخفف عن الحائض والنفساء.", "The last thing before leaving is 7 rounds. A woman in menses or after childbirth is excused."), source: "البخاري ١٧٥٥ · مسلم ١٣٢٨")
        ], counts: "tawaf")
    ] }
}

print(2)
