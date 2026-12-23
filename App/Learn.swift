import SwiftUI

/// One text in three languages.
func three(_ ku: String, _ ar: String, _ en: String) -> String { Digits.fit(Language.current == .ku ? ku : Language.current == .ar ? ar : en) }

// MARK: - Learning by steps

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

enum Lessons {
    private static func rules(_ shafii: Int, _ hanafi: Int, _ maliki: Int, _ hanbali: Int) -> [Madhhab: String] {
        let names = [three("سوننەت", "سنة", "Sunnah"), three("فەرز", "فرض", "Obligatory"), three("واجب", "واجب", "Required"), three("مەرج", "شرط", "Condition")]
        return [.shafii: names[shafii], .hanafi: names[hanafi], .maliki: names[maliki], .hanbali: names[hanbali]]
    }
    static var wudu: [LearnStep] { [
        LearnStep(title: three("نییەت", "النية", "Intention"), text: three("لە دڵتدا نییەتی دەستنوێژ بهێنە.", "انوِ الوضوء بقلبك.", "Intend wudu in your heart."), icon: "heart.fill", source: "البخاري ١ · مسلم ١٩٠٧", rule: rules(1, 0, 1, 3)),
        LearnStep(title: three("بِسْمِ اللَّه", "التسمية", "Bismillah"), text: three("لە سەرەتادا ناوی خوا بهێنە.", "سمِّ الله في أوله.", "Say the name of Allah at the start."), icon: "text.quote", words: "بِسْمِ اللَّهِ", source: "أبو داود · الترمذي", rule: rules(0, 0, 0, 2)),
        LearnStep(title: three("شوشتنی دەستەکان", "غسل الكفين", "Washing the hands"), text: three("هەردوو دەستت تا مەچەک ٣ جار بشۆ.", "اغسل كفيك إلى الرسغين ٣ مرات.", "Wash both hands to the wrists 3 times."), icon: "hands.sparkles.fill", source: "البخاري ١٥٩ · مسلم ٢٢٦", rule: rules(0, 0, 0, 0)),
        LearnStep(title: three("دەم و لووت", "المضمضة والاستنشاق", "Mouth and nose"), text: three("٣ جار ئاو لە دەمت وەربدە و لە لووتت هەڵمژە و فڕێی بدە.", "تمضمض واستنشق واستنثر ٣ مرات.", "Rinse the mouth and the nose 3 times."), icon: "mouth.fill", source: "البخاري ١٥٩ · مسلم ٢٢٦", rule: rules(0, 0, 0, 1)),
        LearnStep(title: three("شوشتنی دەموچاو", "غسل الوجه", "Washing the face"), text: three("لە سەرەتای مووی سەرەوە تا ژێر چەناگە، و لە گوێیەوە بۆ گوێیەکەی تر، ٣ جار.", "من منابت الشعر إلى أسفل الذقن، ومن الأذن إلى الأذن، ٣ مرات.", "From the hairline to below the chin, and from ear to ear, 3 times."), icon: "face.smiling.inverse", source: "المائدة ٦ · البخاري ١٥٩", rule: rules(1, 1, 1, 1)),
        LearnStep(title: three("دەستەکان تا ئانیشک", "غسل اليدين إلى المرفقين", "Arms to the elbows"), text: three("دەستی ڕاست و پاشان چەپ، لەگەڵ ئانیشکەکان، ٣ جار.", "اليمنى ثم اليسرى مع المرفقين، ٣ مرات.", "The right, then the left, with the elbows, 3 times."), icon: "hand.raised.fill", source: "المائدة ٦ · البخاري ١٥٩", rule: rules(1, 1, 1, 1)),
        LearnStep(title: three("مەسحی سەر", "مسح الرأس", "Wiping the head"), text: three("بە دەستی تەڕ سەرت مەسح بکە، یەک جار. شافیعی: بەشێکی بەسە. حەنەفی: چارەکێکی. مالیکی و حەنبەلی: هەمووی.", "امسح رأسك بيد مبللة مرة. الشافعية: يكفي بعضه. الحنفية: ربعه. المالكية والحنابلة: كله.", "Wipe the head with wet hands, once. Shafi'i: a part is enough. Hanafi: a quarter. Maliki and Hanbali: all of it."), icon: "person.crop.circle.fill", source: "المائدة ٦ · البخاري ١٥٩", rule: rules(1, 1, 1, 1)),
        LearnStep(title: three("مەسحی گوێیەکان", "مسح الأذنين", "Wiping the ears"), text: three("ناوەوە و دەرەوەی گوێیەکانت مەسح بکە.", "امسح باطن الأذنين وظاهرهما.", "Wipe the inside and the outside of the ears."), icon: "ear.fill", source: "الترمذي · النسائي", rule: rules(0, 0, 0, 2)),
        LearnStep(title: three("شوشتنی پێیەکان", "غسل الرجلين", "Washing the feet"), text: three("پێی ڕاست و پاشان چەپ، لەگەڵ قولەپێیەکان و نێوانی پەنجەکان، ٣ جار.", "اليمنى ثم اليسرى مع الكعبين وبين الأصابع، ٣ مرات.", "The right, then the left, with the ankles and between the toes, 3 times."), icon: "shoeprints.fill", source: "المائدة ٦ · البخاري ١٥٩", rule: rules(1, 1, 1, 1)),
        LearnStep(title: three("ڕیزبەندی", "الترتيب", "The order"), text: three("بەم ڕیزە و بەبێ دابڕانی زۆر. لای شافیعی و حەنبەلی ڕیزبەندی فەرزە. لای مالیکی و حەنبەلی بەدوای یەکدابوون فەرزە.", "بهذا الترتيب ومن غير فصل طويل. الترتيب فرض عند الشافعية والحنابلة، والموالاة فرض عند المالكية والحنابلة.", "In this order and without a long break. The order is obligatory for Shafi'is and Hanbalis, and the continuity for Malikis and Hanbalis."), icon: "list.number", source: "المائدة ٦", rule: rules(1, 0, 0, 1)),
        LearnStep(title: three("نزای دوای دەستنوێژ", "الدعاء بعد الوضوء", "The dua after wudu"), text: three("کە تەواو بوویت ئەمە بڵێ:", "قل بعد الفراغ:", "When you are done, say:"), icon: "checkmark.seal.fill", words: "أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ", source: "مسلم ٢٣٤", duas: [9], rule: rules(0, 0, 0, 0))
    ] }
    static var prayer: [LearnStep] { [
        LearnStep(title: three("ئامادەبوون و نییەت", "الاستعداد والنية", "Getting ready"), text: three("بە دەستنوێژەوە، بە جلی پاک، ڕوو لە قیبلە بوەستە و لە دڵتدا نییەتی نوێژەکە بهێنە.", "قف متوضئًا بثياب طاهرة مستقبل القبلة، وانوِ الصلاة بقلبك.", "Stand with wudu and clean clothes towards the qibla, and intend the prayer in your heart."), pose: .standing, source: "البخاري ١"),
        LearnStep(title: three("تەکبیرەی ئیحرام", "تكبيرة الإحرام", "The opening takbir"), text: three("دەستەکانت تا ئاستی شان یان گوێ بەرز بکەرەوە و بڵێ:", "ارفع يديك حذو المنكبين أو الأذنين وقل:", "Raise your hands to the shoulders or ears and say:"), pose: .takbir, words: "اللَّهُ أَكْبَرُ", source: "البخاري ٧٣٥ · مسلم ٣٩٠"),
        LearnStep(title: three("نزای دەستپێک", "دعاء الاستفتاح", "The opening dua"), text: three("دەستی ڕاست لەسەر دەستی چەپ دابنێ. ئەمە سوننەتە:", "ضع اليمنى على اليسرى. وهذا سنة:", "Put the right hand on the left. This is sunnah:"), pose: .folded, words: "سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ، وَتَبَارَكَ اسْمُكَ، وَتَعَالَى جَدُّكَ، وَلَا إِلَهَ غَيْرُكَ", source: "أبو داود · الترمذي", duas: [16]),
        LearnStep(title: three("الفاتحة و سورەتێک", "الفاتحة وسورة", "Al-Fatihah and a surah"), text: three("لە هەموو ڕکاتێکدا الفاتحة بخوێنە. لە دوو ڕکاتی یەکەمدا دوای ئەو سورەتێک یان چەند ئایەتێک.", "اقرأ الفاتحة في كل ركعة، وبعدها سورة أو آيات في الركعتين الأوليين.", "Read Al-Fatihah in each rakah, and after it a surah or some ayat in the first two."), pose: .folded, words: "FATIHA", source: "البخاري ٧٥٦ · مسلم ٣٩٤"),
        LearnStep(title: three("ڕکوع", "الركوع", "Bowing"), text: three("بە «اللَّهُ أَكْبَرُ» داچەمێوە، پشتت ڕاست بێت و دەستەکانت لەسەر ئەژنۆت بن.", "اركع مكبرًا، مستوي الظهر، واضعًا يديك على ركبتيك.", "Bow with a takbir, your back straight and your hands on your knees."), pose: .ruku, words: "سُبْحَانَ رَبِّيَ الْعَظِيمِ", times: 3, source: "مسلم ٧٧٢ · الترمذي", duas: [17]),
        LearnStep(title: three("هەستانەوە لە ڕکوع", "الرفع من الركوع", "Rising"), text: three("ڕاست بوەستەوە تا ئارام دەبیتەوە. لە هەستانەوەدا بڵێ «سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ» و پاشان:", "ارفع حتى تطمئن قائمًا قائلًا «سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ» ثم:", "Stand up until you are still. While rising say «سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ», then:"), pose: .standing, words: "رَبَّنَا وَلَكَ الْحَمْدُ", source: "البخاري ٧٨٩ · مسلم ٣٩٢", duas: [18]),
        LearnStep(title: three("سوجدە", "السجود", "Prostration"), text: three("لەسەر ٧ ئەندام سوجدە ببە: نێوچەوان لەگەڵ لووت، هەردوو دەست، هەردوو ئەژنۆ و سەری پەنجەی پێیەکان.", "اسجد على ٧ أعظم: الجبهة مع الأنف، واليدين، والركبتين، وأطراف القدمين.", "Prostrate on 7 parts: the forehead with the nose, both hands, both knees and the toes."), pose: .sujud, words: "سُبْحَانَ رَبِّيَ الْأَعْلَى", times: 3, source: "البخاري ٨١٢ · مسلم ٤٩٠، ٧٧٢", duas: [19]),
        LearnStep(title: three("دانیشتنی نێوان دوو سوجدە", "الجلوس بين السجدتين", "Sitting between"), text: three("بە تەکبیرەوە دابنیشە تا ئارام دەبیتەوە.", "اجلس مكبرًا حتى تطمئن.", "Sit up with a takbir until you are still."), pose: .sitting, words: "رَبِّ اغْفِرْ لِي، رَبِّ اغْفِرْ لِي", source: "أبو داود · ابن ماجه", duas: [20]),
        LearnStep(title: three("سوجدەی دووەم و ڕکاتی دواتر", "السجدة الثانية والركعة التالية", "Second prostration, next rakah"), text: three("وەک یەکەم سوجدە ببە، پاشان هەستەرەوە بۆ ڕکاتی دووەم و هەمان شت دووبارە بکەرەوە.", "اسجد كالأولى، ثم قم للركعة الثانية وافعل مثل ذلك.", "Prostrate as before, then stand up for the second rakah and do the same."), pose: .sujud, words: "سُبْحَانَ رَبِّيَ الْأَعْلَى", times: 3, source: "البخاري ٧٥٧ · مسلم ٣٩٧"),
        LearnStep(title: three("تەحیات", "التشهد", "Tashahhud"), text: three("دوای دوو ڕکات و لە کۆتایی نوێژدا دابنیشە و بیخوێنە. لە نوێژی ٣ و ٤ ڕکاتیدا دوای یەکەم تەحیات هەستەرەوە.", "اجلس له بعد ركعتين وفي آخر الصلاة. وفي الثلاثية والرباعية تقوم بعد التشهد الأول.", "Sit for it after two rakahs and at the end. In prayers of 3 or 4 rakahs stand up after the first one."), pose: .sitting, words: "التَّحِيَّاتُ لِلَّهِ، وَالصَّلَوَاتُ، وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ", source: "البخاري ٨٣١ · مسلم ٤٠٢", duas: [22]),
        LearnStep(title: three("سەڵاوات", "الصلاة على النبي ﷺ", "Blessings on the Prophet ﷺ"), text: three("لە تەحیاتی کۆتاییدا دوای ئەو بیخوێنە، پاشان نزا بکە.", "في التشهد الأخير بعده، ثم ادعُ.", "In the last tashahhud after it, then make dua."), pose: .sitting, words: "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ", source: "البخاري ٣٣٧٠", duas: [23, 24]),
        LearnStep(title: three("سەلام", "التسليم", "Salam"), text: three("ڕووت بۆ لای ڕاست و پاشان بۆ لای چەپ وەربگێڕە و لە هەر لایەک بڵێ:", "التفت يمينًا ثم يسارًا وقل في كل جهة:", "Turn your face to the right and then to the left, and say each time:"), pose: .salam, words: "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ", times: 2, source: "مسلم ٥٨٢ · أبو داود", duas: [25])
    ] }
    static var washing: [LearnStep] { [
        LearnStep(title: three("کێ دەیشوات", "من يغسله", "Who washes"), text: three("پیاو پیاو دەشوات و ژن ژن. ژن و مێرد دەتوانن یەکتر بشۆن. چاکترە کەسێکی دەستپاک و شارەزا بێت.", "الرجل يغسله الرجال والمرأة تغسلها النساء، ولكل من الزوجين غسل الآخر. والأولى أن يكون أمينًا عارفًا.", "Men wash a man and women a woman. Husband and wife may wash each other. Best is someone trusted who knows how."), source: "ابن ماجه"),
        LearnStep(title: three("داپۆشین", "الستر", "Covering"), text: three("عەورەتی داپۆشرێت و بە نەرمی مامەڵەی لەگەڵدا بکرێت. پیسی بە پەڕۆیەک لاببرێت.", "تستر عورته ويرفق به، وتزال النجاسة بخرقة.", "Cover the body's private parts, be gentle, and remove any impurity with a cloth."), source: "مسلم ٣٣٨"),
        LearnStep(title: three("دەستنوێژ", "الوضوء", "Wudu"), text: three("لە لای ڕاستەوە دەست پێ بکە و وەک دەستنوێژی نوێژ ئەندامەکانی بشۆ.", "يبدأ بالميامن ومواضع الوضوء.", "Begin with the right side and the places of wudu."), source: "البخاري ١٢٥٥ · مسلم ٩٣٩"),
        LearnStep(title: three("شوشتن بە تاک", "الغسل وترًا", "Washing an odd number"), text: three("سەر و پاشان لای ڕاست و لای چەپ، ٣ یان ٥ جار یان زیاتر بە ئاو و سابوون، و لە جاری کۆتاییدا کافوور.", "الرأس ثم الشق الأيمن ثم الأيسر، ٣ أو ٥ أو أكثر بماء وسدر، وفي الأخيرة كافور.", "The head, then the right and the left side, 3, 5 or more times with water and lote leaves or soap, and camphor in the last."), source: "البخاري ١٢٥٣ · مسلم ٩٣٩"),
        LearnStep(title: three("وشککردنەوە", "التنشيف", "Drying"), text: three("بە پارچەیەکی پاک وشک بکرێتەوە. شەهیدی جەنگ ناشۆردرێت.", "ينشف بثوب نظيف. وشهيد المعركة لا يغسل.", "Dry the body with a clean cloth. A martyr of battle is not washed."), source: "البخاري ١٣٤٣")
    ] }
    static var shroud: [LearnStep] { [
        LearnStep(title: three("پیاو", "الرجل", "A man"), text: three("٣ پارچەی سپی کە هەموو لاشەی دابپۆشێت، بەبێ کراس و مێزەر.", "ثلاثة أثواب بيض تستر جميع بدنه، ليس فيها قميص ولا عمامة.", "3 white cloths that cover the whole body, without a shirt or turban."), source: "البخاري ١٢٦٤ · مسلم ٩٤١"),
        LearnStep(title: three("ژن", "المرأة", "A woman"), text: three("٥ پارچە: ئیزار، سەرپۆش، کراس و دوو پارچەی پێچانەوە. یەک پارچە کە هەموو لاشەی دابپۆشێت بەسە.", "خمسة: إزار وخمار وقميص ولفافتان. والواجب ثوب يستر جميع البدن.", "5 pieces: a waist wrap, a head cover, a shirt and two wraps. One cloth that covers the whole body is enough."), source: "أبو داود"),
        LearnStep(title: three("پێچانەوە", "اللف", "Wrapping"), text: three("بۆنی خۆش لە کفنەکە بدرێت. لای ڕاست بەسەر لای چەپدا بپێچرێتەوە و گرێ بدرێت. گرێکان لە گۆڕدا دەکرێنەوە.", "يطيب الكفن ويلف ويعقد، وتحل العقد في القبر.", "Scent the shroud, fold it over and tie it. The ties are opened in the grave."), source: "البخاري ١٢٦٥"),
        LearnStep(title: three("ئیحرام", "المحرم", "In ihram"), text: three("ئەوەی لە ئیحرامدا بمرێت، بە جلی ئیحرامەکەیەوە کفن دەکرێت، بۆنی لێ نادرێت و سەری داناپۆشرێت.", "من مات محرمًا كفن في ثوبيه ولا يطيب ولا يغطى رأسه.", "Who dies in ihram is wrapped in its two cloths, without scent and with the head uncovered."), source: "البخاري ١٢٦٥ · مسلم ١٢٠٦")
    ] }
    static var funeral: [LearnStep] { [
        LearnStep(title: three("تەکبیری یەکەم", "التكبيرة الأولى", "First takbir"), text: three("بە پێوە، بەبێ ڕکوع و سوجدە. دوای تەکبیر سورەتی الفاتحة بخوێنە.", "قائمًا بلا ركوع ولا سجود. بعدها اقرأ الفاتحة.", "Standing, without bowing or prostration. After it read Al-Fatihah."), words: "FATIHA", source: "البخاري ١٣٣٥"),
        LearnStep(title: three("تەکبیری دووەم", "التكبيرة الثانية", "Second takbir"), text: three("سەڵاوات لەسەر پێغەمبەر ﷺ، وەک ناو تەحیات.", "صلِّ على النبي ﷺ كما في التشهد.", "Send blessings on the Prophet ﷺ, as in the tashahhud."), source: "البيهقي", duas: [23]),
        LearnStep(title: three("تەکبیری سێیەم", "التكبيرة الثالثة", "Third takbir"), text: three("نزا بۆ مردووەکە بکە.", "ادعُ للميت.", "Make dua for the dead."), words: "اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ، وَعَافِهِ وَاعْفُ عَنْهُ، وَأَكْرِمْ نُزُلَهُ، وَوَسِّعْ مُدْخَلَهُ", source: "مسلم ٩٦٣", duas: [53, 54]),
        LearnStep(title: three("تەکبیری چوارەم", "التكبيرة الرابعة", "Fourth takbir"), text: three("کەمێک نزا بکە و پاشان سەلام بدەرەوە.", "ادعُ قليلًا ثم سلّم.", "Make a short dua, then say the salam."), words: "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ", source: "البخاري ١٣٣٣ · مسلم ٩٥١")
    ] }
    static var burial: [LearnStep] { [
        LearnStep(title: three("شوێنکەوتنی جەنازە", "اتباع الجنازة", "Following the funeral"), text: three("پەلە بکرێت لە ناشتنی. هەر کەس تا نوێژکردن بمێنێتەوە قیراتێک پاداشتی هەیە و تا ناشتن دوو قیرات.", "يسرع بها. ومن شهدها حتى يصلى عليها فله قيراط، وحتى تدفن قيراطان.", "Do not delay it. Who stays until the prayer has one qirat of reward, and until the burial two."), source: "البخاري ١٣٢٥ · مسلم ٩٤٥"),
        LearnStep(title: three("دانان لە گۆڕ", "الإدخال في القبر", "Placing in the grave"), text: three("لەسەر لای ڕاست، ڕووی لە قیبلە بێت. ئەوەی دایدەنێت بڵێت:", "على جنبه الأيمن مستقبل القبلة، ويقول من يدخله:", "On the right side, facing the qibla. Who places him says:"), words: "بِسْمِ اللَّهِ وَعَلَى سُنَّةِ رَسُولِ اللَّهِ", source: "أبو داود · الترمذي", duas: [56]),
        LearnStep(title: three("خۆڵ", "الحثو", "The earth"), text: three("گۆڕەکە دابخرێت و خۆڵی بەسەردا بکرێت. گۆڕ بستێک لە زەوی بەرزتر بێت، بەبێ بینا لەسەری.", "يسد اللحد ويهال التراب، ويرفع القبر نحو شبر ولا يبنى عليه.", "Close the grave and fill it. It rises about a hand span, and nothing is built on it."), source: "مسلم ٩٧٠ · ابن حبان"),
        LearnStep(title: three("نزای دوای ناشتن", "الدعاء بعد الدفن", "Dua after the burial"), text: three("کەمێک بوەستە و داوای لێخۆشبوون و جێگیری بۆ بکە.", "قف قليلًا واستغفر له واسأل له التثبيت.", "Stay a while, and ask forgiveness and firmness for him."), words: "اللَّهُمَّ اغْفِرْ لَهُ، اللَّهُمَّ ثَبِّتْهُ", source: "أبو داود ٣٢٢١", duas: [57]),
        LearnStep(title: three("پرسە", "التعزية", "Condolence"), text: three("سەرەخۆشی لە کەسوکاری بکە و خواردنیان بۆ ئامادە بکە.", "عزِّ أهله واصنع لهم طعامًا.", "Comfort the family and prepare food for them."), words: "إِنَّ لِلَّهِ مَا أَخَذَ، وَلَهُ مَا أَعْطَى، وَكُلُّ شَيْءٍ عِنْدَهُ بِأَجَلٍ مُسَمًّى، فَلْتَصْبِرْ وَلْتَحْتَسِبْ", source: "البخاري ١٢٨٤ · مسلم ٩٢٣", duas: [55])
    ] }
}

// MARK: - The figure

struct Figure: View {
    let pose: Pose
    var body: some View {
        Canvas { context, size in
            let unit = min(size.width, size.height) / 100, left = (size.width - 100 * unit) / 2, top = (size.height - 100 * unit) / 2
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: left + x * unit, y: top + y * unit) }
            func way(_ points: [(Double, Double)], _ color: Color = .white, _ width: Double = 5.5) {
                var path = Path()
                path.addLines(points.map { p($0.0, $0.1) })
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width * unit, lineCap: .round, lineJoin: .round))
            }
            func head(_ x: Double, _ y: Double) { context.fill(Path(ellipseIn: CGRect(x: left + (x - 8) * unit, y: top + (y - 8) * unit, width: 16 * unit, height: 16 * unit)), with: .color(.white)) }
            way([(8, 96), (92, 96)], .mintAccent, 2.5)
            switch pose {
            case .takbir: head(50, 14); way([(50, 28), (50, 60), (50, 91)]); way([(50, 33), (37, 38), (36, 18)])
            case .folded: head(50, 14); way([(50, 28), (50, 60), (50, 91)]); way([(50, 33), (39, 45), (52, 45)])
            case .standing: head(50, 14); way([(50, 28), (50, 60), (50, 91)]); way([(50, 33), (44, 60)])
            case .ruku: head(20, 40); way([(33, 41), (66, 41), (66, 91)]); way([(38, 42), (62, 66)])
            case .sujud: head(23, 83); way([(34, 76), (62, 55), (68, 88), (86, 91)]); way([(37, 76), (32, 90), (20, 92)])
            case .sitting, .salam:
                head(46, 30); way([(47, 44), (52, 76), (28, 82), (62, 90)]); way([(48, 51), (34, 76)])
                if pose == .salam { way([(24, 20), (14, 30), (24, 40)], .mintAccent, 3.5); way([(70, 20), (80, 30), (70, 40)], .mintAccent, 3.5) }
            case .none: break
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// All of a step as text.
private func shareText(_ step: LearnStep) -> String {
    [step.title, step.text, wordsOf(step), step.source.isEmpty ? "" : "(\(step.source))"].filter { !$0.isEmpty }.joined(separator: "\n")
}
/// The words of a step.
private func wordsOf(_ step: LearnStep) -> String { step.words == "FATIHA" ? Quran.all[0..<7].map(\.text).joined(separator: " ۝ ") : step.words }

private struct WordsBlock: View {
    let step: LearnStep
    var body: some View {
        let words = wordsOf(step)
        if !words.isEmpty {
            HStack(alignment: .top) {
                Group {
                    if step.words == "FATIHA" || words.contains("ٱ") { Text(words).font(AyahFont.quran.font(size: 21)) } else { Text(words).font(.system(size: 21, weight: .medium)).lineSpacing(9) }
                }
                .multilineTextAlignment(.leading).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).environment(\.layoutDirection, .rightToLeft)
                CopyButton("\(words)\n(\(step.source))")
            }
            if step.times > 1 { Text(say("\(num(step.times)) \(tr("timesWord"))")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent) }
        }
    }
}

/// One step after the other, with a picture.
struct LessonView: View {
    let title: String
    let steps: [LearnStep]
    @State private var index = 0
    @AppStorage("madhhab") private var school = Madhhab.shafii
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let step = steps[min(index, steps.count - 1)]
        VStack(spacing: 14) {
            HStack(spacing: 4) { ForEach(steps.indices, id: \.self) { Capsule().fill($0 <= index ? Color.mintAccent : .white.opacity(0.18)).frame(height: 5) } }.padding(.horizontal, 16)
            ScrollView {
                VStack(spacing: 14) {
                    ZStack {
                        LinearGradient(colors: [rgb(0x17685F), rgb(0x173F70)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        if step.pose == .none { Image(systemName: step.icon).font(.system(size: 78, weight: .medium)).foregroundStyle(.white) } else { Figure(pose: step.pose).padding(20) }
                    }
                    .frame(height: 210).clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.2), lineWidth: 1))
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(say("\(num(index + 1)) · \(step.title)")).font(.title3.bold())
                            Spacer()
                            if let rule = step.rule[school] { Text(rule).font(.footnote.bold()).padding(.horizontal, 12).frame(height: 30).background(Color.mintAccent, in: Capsule()).foregroundStyle(Color.deepInk) }
                            CopyButton(shareText(step))
                        }
                        Text(step.text).font(.body).lineSpacing(5).multilineTextAlignment(.leading)
                        WordsBlock(step: step)
                        if !step.source.isEmpty { Text(step.source).font(.caption).foregroundStyle(.white.opacity(0.65)) }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading).plate(24)
                    if !step.duas.isEmpty { StepDuas(ids: step.duas) }
                    if !step.rule.isEmpty {
                        HStack {
                            Text(tr("madhhab")).font(.headline)
                            Spacer()
                            Picker("", selection: $school) { ForEach(Madhhab.allCases, id: \.self) { Text($0.name).tag($0) } }.labelsHidden()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 8).plate(20)
                    } else { Text(tr("askTeacher")).font(.caption).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center) }
                }
                .padding(.horizontal, 16).id(index)
            }
            HStack(spacing: 10) {
                if index > 0 {
                    Button { withAnimation(.snappy) { index -= 1 } } label: { Image(systemName: "chevron.backward").font(.headline).frame(width: 52, height: 52).background(.white.opacity(0.14), in: Circle()) }.buttonStyle(.plain).accessibilityLabel(tr("backOne"))
                }
                Button { if index < steps.count - 1 { withAnimation(.snappy) { index += 1 } } else { dismiss() } } label: { bigLabel(tr(index < steps.count - 1 ? "nextOne" : "done")) }.buttonStyle(.plain)
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
        }
        .padding(.top, 8)
        .studyScreen(title)
        .sensoryFeedback(.selection, trigger: index)
    }
}

/// Opens the duas of Hisn al-Muslim for a step.
struct StepDuas: View {
    let ids: [Int]
    @State private var all: [DuaSituation] = []
    var body: some View {
        VStack(spacing: 8) {
            ForEach(all) { one in
                NavigationLink { SituationPage(one: one) } label: {
                    HStack {
                        Text(one.title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(16).background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 18, style: .continuous)).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .task(id: ids) {
            let ids = ids
            all = await Task.detached { DuaSituation.load().filter { ids.contains($0.id) }.sorted { ids.firstIndex(of: $0.id)! < ids.firstIndex(of: $1.id)! } }.value
        }
    }
}

/// How many rakahs, and what is read aloud.
struct RakahTable: View {
    var body: some View {
        // Sunnah before, obligatory, sunnah after, read aloud
        let rows: [(String, Int, Int, Int, Bool)] = [("fajr", 2, 2, 0, true), ("dhuhr", 4, 4, 2, false), ("asr", 0, 4, 0, false), ("maghrib", 0, 3, 2, true), ("isha", 0, 4, 2, true)]
        VStack(spacing: 12) {
            HStack {
                Text(tr("rakahs")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                Spacer()
                ForEach(["sunnahBefore", "fard", "sunnahAfter"], id: \.self) { Text(tr($0)).font(.caption).foregroundStyle(.white.opacity(0.75)).multilineTextAlignment(.center).frame(width: 66) }
            }
            ForEach(rows, id: \.0) { key, before, fard, after, aloud in
                Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(tr(key)).font(.headline)
                        Text(tr(aloud ? "aloud" : "quietly")).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Text(before == 0 ? "–" : num(before)).frame(width: 66)
                    Text(num(fard)).font(.title2.bold()).foregroundStyle(Color.mintAccent).frame(width: 66)
                    Text(after == 0 ? "–" : num(after)).frame(width: 66)
                }
            }
        }
        .padding(16).plate(24)
    }
}

struct LearnView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                card {
                    row("drop.fill", 0x2AA7B8, tr("wudu")) { LessonView(title: tr("wudu"), steps: Lessons.wudu) }
                    line
                    row("figure.mind.and.body", 0x1FAE86, tr("learnPrayer")) { LessonView(title: tr("learnPrayer"), steps: Lessons.prayer) }
                }
                RakahTable()
                Text(tr("askTeacher")).font(.caption).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .studyScreen(tr("learnPrayer"))
    }
}

// MARK: - Janazah

struct JanazahView: View {
    @State private var part = "pray"
    var body: some View {
        let steps = part == "wash" ? Lessons.washing : part == "shroud" ? Lessons.shroud : part == "pray" ? Lessons.funeral : Lessons.burial
        ScrollView {
            VStack(spacing: 12) {
                Segments(items: [("wash", tr("jWash")), ("shroud", tr("jShroud")), ("pray", tr("jPray")), ("bury", tr("jBury"))], chosen: $part)
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in StepCard(index: index, step: step) }
                Text(tr("askTeacher")).font(.caption).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .studyScreen(tr("janazah"))
    }
}

struct StepCard: View {
    let index: Int
    let step: LearnStep
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(num(index + 1)).font(.headline).frame(width: 38, height: 38).background(Color.mintAccent, in: Circle()).foregroundStyle(Color.deepInk)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(step.title).font(.headline)
                    Spacer(minLength: 6)
                    CopyButton(shareText(step))
                }
                Text(step.text).font(.subheadline).lineSpacing(4).foregroundStyle(.white.opacity(0.88)).multilineTextAlignment(.leading)
                WordsBlock(step: step)
                if !step.source.isEmpty { Text(step.source).font(.caption).foregroundStyle(.white.opacity(0.6)) }
                if !step.duas.isEmpty { StepDuas(ids: step.duas) }
            }
            Spacer(minLength: 0)
        }
        .padding(14).plate(22)
    }
}

// MARK: - Umrah and Hajj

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

struct PilgrimView: View {
    @State private var kind = "umrah"
    @State private var stage = "ihram"
    var body: some View {
        let stages = kind == "umrah" ? PilgrimStage.umrah : PilgrimStage.hajj, now = stages.first { $0.id == stage } ?? stages[0]
        ScrollView {
            VStack(spacing: 14) {
                Segments(items: [("umrah", tr("umrah")), ("hajj", tr("hajj"))], chosen: $kind)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(stages) { one in
                            Button { withAnimation(.snappy) { stage = one.id } } label: {
                                Text(one.title).font(.subheadline.weight(.semibold)).padding(.horizontal, 15).frame(height: 38)
                                    .background(one.id == now.id ? AnyShapeStyle(Color.mintAccent) : AnyShapeStyle(.white.opacity(0.14)), in: Capsule())
                                    .foregroundStyle(one.id == now.id ? Color.deepInk : .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if let counts = now.counts { RoundCounter(kind: counts, key: "round-\(now.id)") }
                ForEach(Array(now.steps.enumerated()), id: \.offset) { index, step in StepCard(index: index, step: step) }
                Text(tr("askTeacher")).font(.caption).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .studyScreen(tr("pilgrim"))
        .onChange(of: kind) { stage = kind == "umrah" ? "ihram" : "d8" }
    }
}

/// Counts to seven, and keeps the number when the app is closed.
private struct RoundCounter: View {
    let kind: String
    @AppStorage private var count: Int
    init(kind: String, key: String) {
        self.kind = kind
        _count = AppStorage(wrappedValue: 0, key)
    }
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().stroke(.white.opacity(0.16), lineWidth: 14)
                Circle().trim(from: 0, to: Double(count) / 7).stroke(Color.mintAccent, style: StrokeStyle(lineWidth: 14, lineCap: .round)).rotationEffect(.degrees(-90))
                if kind == "tawaf" {
                    RoundedRectangle(cornerRadius: 5).fill(rgb(0x14110D)).frame(width: 62, height: 62)
                        .overlay(alignment: .top) { Rectangle().fill(rgb(0xE8C36A)).frame(height: 6).padding(.top, 13) }
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(rgb(0xE8C36A), lineWidth: 1.5))
                } else {
                    Image(systemName: "figure.walk").font(.system(size: 58, weight: .medium))
                }
            }
            .frame(width: 180, height: 180).padding(.top, 6)
            Text(say("\(num(count)) \(tr("of")) \(num(7))")).font(.system(size: 34, weight: .bold)).contentTransition(.numericText())
            if kind == "sai" && count < 7 { Text(tr(count % 2 == 0 ? "toMarwah" : "toSafa")).font(.subheadline).foregroundStyle(.white.opacity(0.8)) }
            Button { withAnimation(.snappy) { count = count >= 7 ? 0 : count + 1 } } label: { bigLabel(tr(count >= 7 ? "again" : "roundDone")) }.buttonStyle(.plain)
            if count > 0 && count < 7 { Button(tr("undoRound")) { withAnimation(.snappy) { count -= 1 } }.font(.subheadline) }
        }
        .padding(16).frame(maxWidth: .infinity).plate(28)
        .sensoryFeedback(.success, trigger: count) { old, new in new > old }
    }
}
