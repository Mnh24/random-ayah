import Foundation

enum Language: String, CaseIterable, Identifiable {
    case ku, ar, en
    var id: String { rawValue }
    var title: String { self == .ku ? "کوردی" : self == .ar ? "العربية" : "English" }
    var isRTL: Bool { self != .en }

    static var current: Language {
        SharedStore.defaults.string(forKey: Key.language).flatMap(Language.init) ?? .ku
    }
}

/// Which digits the app writes: those of its language, or always one kind.
enum Digits: String, CaseIterable {
    case auto, kurdish, latin
    static var areLatin: Bool {
        switch SharedStore.defaults.string(forKey: Key.digits) {
        case "latin": return true
        case "kurdish": return false
        default: return Language.current == .en
        }
    }
    /// For times and dates that iOS writes.
    static var locale: Locale { Locale(identifier: areLatin ? (Language.current == .en ? "en_US" : "ar_IQ@numbers=latn") : "ar_IQ@numbers=arab") }

    /// Writes the digits of a text in the chosen kind.
    static func fit(_ text: String) -> String {
        guard text.contains(where: { $0.isNumber }) else { return text }
        let latin = areLatin
        return String(text.map { c in
            guard let n = c.wholeNumberValue, (0...9).contains(n), c.unicodeScalars.count == 1 else { return c }
            return Character(latin ? String(n) : arabicDigits(n))
        })
    }
}

/// A number in the digits of the app.
func num(_ value: Int) -> String { Digits.areLatin ? String(value) : arabicDigits(value) }

var percentSign: String { Digits.areLatin ? "%" : "٪" }

/// Keeps numbers and words of one sentence in the order of the language.
func say(_ text: String) -> String { Language.current.isRTL ? "\u{2067}\(text)\u{2069}" : text }

func tr(_ key: String) -> String {
    guard let row = texts[key] else { return key }
    switch Language.current {
    case .ku: return Digits.fit(row.0)
    case .ar: return Digits.fit(row.1)
    case .en: return Digits.fit(row.2)
    }
}

private let texts: [String: (String, String, String)] = [
    // Tabs
    "quran": ("قورئان", "القرآن", "Quran"),
    "khatm": ("خەتم", "الختمة", "Khatm"),
    "dictionary": ("قاموس", "القاموس", "Dictionary"),
    "ayah": ("ئایەت", "آية", "Ayah"),
    "more": ("زیاتر", "المزيد", "More"),
    // Index
    "search": ("گەڕان لە قورئان", "ابحث في القرآن", "Search the Quran"),
    "surah": ("سورەت", "السور", "Surah"),
    "juz": ("جوز", "الأجزاء", "Juz"),
    "juzOne": ("جوزی", "الجزء", "Juz"),
    "saved": ("پاشەکەوتکراو", "المحفوظات", "Saved"),
    "continue": ("بەردەوامبوون لە خوێندنەوە", "متابعة القراءة", "Continue reading"),
    "page": ("لاپەڕە", "صفحة", "Page"),
    "ayat": ("ئایەت", "آية", "ayat"),
    "meccan": ("مەککی", "مكية", "Meccan"),
    "medinan": ("مەدینی", "مدنية", "Medinan"),
    "noSaved": ("هێشتا هیچ ئایەتێکت پاشەکەوت نەکردووە", "لا توجد آيات محفوظة بعد", "No saved ayat yet"),
    "noResults": ("هیچ نەدۆزرایەوە", "لا توجد نتائج", "Nothing found"),
    // Reader
    "copy": ("کۆپی", "نسخ", "Copy"),
    "copied": ("کۆپی کرا", "تم النسخ", "Copied"),
    "save": ("پاشەکەوت", "حفظ", "Save"),
    "share": ("هاوبەشکردن", "مشاركة", "Share"),
    "close": ("داخستن", "إغلاق", "Close"),
    "root": ("ڕەگ", "الجذر", "Root"),
    "allBooks": ("بینین لە هەموو قاموسەکان", "عرض في كل القواميس", "See all dictionaries"),
    "noRoot": ("ئەم وشەیە لە قاموسەکاندا نییە", "هذه الكلمة ليست في القواميس", "This word is not in the dictionaries"),
    "test": ("تاقیکردنەوەی لەبەرکردن", "اختبار الحفظ", "Memorizing test"),
    "testHint": ("دەست لە ئایەتێک بدە بۆ بینینی", "المس الآية لإظهارها", "Tap an ayah to show it"),
    // Khatm
    "of": ("لە", "من", "of"),
    "pages": ("لاپەڕە", "صفحة", "pages"),
    "day": ("ڕۆژی", "اليوم", "Day"),
    "days": ("ڕۆژ", "يومًا", "days"),
    "today": ("ئەمڕۆ", "اليوم", "Today"),
    "to": ("تا", "إلى", "to"),
    "left": ("ماوە", "متبقية", "left"),
    "doneToday": ("بەشی ئەمڕۆ تەواو بوو", "أتممت ورد اليوم", "Today's part is done"),
    "continueFrom": ("بەردەوام بە لە لاپەڕە", "تابع من صفحة", "Continue from page"),
    "readUpTo": ("خوێندراوە تا لاپەڕە", "قرأت حتى صفحة", "Read up to page"),
    "newKhatm": ("خەتمی نوێ", "ختمة جديدة", "New khatm"),
    "newKhatmAsk": ("خەتمی ئێستا دەسڕێتەوە", "سيتم حذف الختمة الحالية", "This replaces your current khatm"),
    "finished": ("خەتمە تەواوکراوەکان", "الختمات المكتملة", "Finished khatms"),
    "finish": ("خەتم تەواو بوو", "تمت الختمة", "Khatm finished"),
    "aboutPages": ("نزیکەی", "حوالي", "About"),
    "perDay": ("لاپەڕە لە ڕۆژێکدا", "صفحة في اليوم", "pages a day"),
    "reminder": ("بیرخستنەوەی ڕۆژانە", "تذكير يومي", "Daily reminder"),
    "kahf": ("سورەتی کەهف لە ڕۆژی هەینی", "سورة الكهف يوم الجمعة", "Surah Al-Kahf on Friday"),
    "reminderBody": ("کاتی خوێندنی قورئانە", "حان وقت قراءة القرآن", "It is time to read the Quran"),
    "kahfBody": ("ئەمڕۆ هەینییە، سورەتی کەهف بخوێنە", "اليوم الجمعة، اقرأ سورة الكهف", "It is Friday: read Surah Al-Kahf"),
    // Dictionary
    "searchWord": ("گەڕان بۆ وشەیەکی قورئان", "ابحث عن كلمة من القرآن", "Search a word of the Quran"),
    "all": ("هەموو", "الكل", "All"),
    "readMore": ("زیاتر بخوێنەوە", "اقرأ المزيد", "Read more"),
    "inQuran": ("لە قورئاندا", "في القرآن", "In the Quran"),
    "books": ("قاموسەکان", "القواميس", "Dictionaries"),
    "booksHint": ("کام قاموسانە پیشان بدرێن؟ هەموویان بەبێ ئینتەرنێت کار دەکەن", "ما القواميس التي تظهر؟ كلها تعمل دون إنترنت", "Which dictionaries should show? They all work offline"),
    "someWords": ("چەند وشەیەک", "بعض الكلمات", "Some words"),
    // Ayah tab
    "another": ("ئایەتێکی تر", "آية أخرى", "Another ayah"),
    "word": ("وشە", "كلمة", "Word"),
    // More
    "language": ("زمان", "اللغة", "Language"),
    "pageStyle": ("دیزاینی لاپەڕەکان", "شكل الصفحات", "Page style"),
    "widgets": ("ویجێتەکان", "الويدجت", "Widgets"),
    "homeScreen": ("شاشەی سەرەکی", "الشاشة الرئيسية", "Home Screen"),
    "lockScreen": ("شاشەی قوفڵ", "شاشة القفل", "Lock Screen"),
    "timer": ("گۆڕان هەر", "التغيير كل", "Change every"),
    "textSize": ("قەبارەی نووسین", "حجم النص", "Text size"),
    "small": ("بچووک", "صغير", "Small"),
    "normal": ("ئاسایی", "عادي", "Normal"),
    "large": ("گەورە", "كبير", "Large"),
    "font": ("فۆنت", "الخط", "Font"),
    "fontSimple": ("سادە", "بسيط", "Simple"),
    "fontQuran": ("قورئانی", "قرآني", "Quran"),
    "hijri": ("بەرواری کۆچی", "التاريخ الهجري", "Hijri date"),
    "adjust": ("ڕێکخستن", "تعديل", "Adjust"),
    "tasbih": ("تەسبیح", "التسبيح", "Tasbih"),
    "reset": ("سفرکردنەوە", "تصفير", "Reset"),
    "about": ("دەربارە", "حول التطبيق", "About"),
    "widgetHint": ("ئەگەر ویجێتێک بە خۆڵەمێشی مایەوە، لایبە و دووبارە زیادی بکە", "إذا بقي الويدجت رماديًا فاحذفه ثم أضفه من جديد", "If a widget stays gray, remove it and add it again"),
    "noSharing": ("کاتەکە بۆ بەشی ئایەت لە ئەپەکەدا کار دەکات. ئەگەر ویجێتەکان وەرینەگرن، هەر ٢ خولەک دەگۆڕێن", "يعمل المؤقت في صفحة آية داخل التطبيق. وإذا لم يصل إلى الويدجت فإنها تتغير كل دقيقتين", "The timer works on the Ayah page of the app. If it does not reach the widgets, they change every 2 minutes"),
    "minutes": ("خولەک", "دقيقة", "minutes"),
    "hours": ("کاتژمێر", "ساعة", "hours"),
    "everyDay": ("ڕۆژێک", "يوم", "Day"),
    // First open
    "welcome": ("بەخێربێیت", "أهلًا بك", "Welcome"),
    "chooseLanguage": ("زمانی ئەپەکە هەڵبژێرە", "اختر لغة التطبيق", "Choose the app's language"),
    "whichPage": ("کام لاپەڕەت بەدڵە؟", "أي صفحة تعجبك؟", "Which page do you like?"),
    "choosePage": ("شێوازێک بۆ خوێندنەوە هەڵبژێرە", "اختر شكل القراءة", "Choose a style for reading"),
    "whichWidget": ("ویجێتەکان", "الويدجت", "Widgets"),
    "startKhatm": ("خەتمێک دەستپێبکەین؟", "هل نبدأ ختمة؟", "Shall we start a khatm?"),
    "chooseTime": ("ماوەیەک هەڵبژێرە", "اختر المدة", "Choose how long"),
    "next": ("بەردەوامبە", "متابعة", "Continue"),
    "start": ("دەستپێکردن", "ابدأ", "Start"),
    "notNow": ("ئێستا نا", "ليس الآن", "Not now"),
    "changeLater": ("دەتوانیت دواتر بیگۆڕیت", "يمكنك تغييره لاحقًا", "You can change this later"),
    // Reading place, pages and colors
    "place": ("شوێنی خوێندنەوە", "موضع القراءة", "Reading place"),
    "setPlace": ("دانانی نیشانە لێرە", "ضع العلامة هنا", "Mark this page"),
    "removePlace": ("لابردنی نیشانە", "أزل العلامة", "Remove the mark"),
    "turning": ("هەڵدانەوەی لاپەڕە", "تقليب الصفحات", "Turning pages"),
    "book": ("وەک کتێب", "مثل الكتاب", "Like a book"),
    "slide": ("خلیسکان", "انزلاق", "Slide"),
    "look": ("ڕووکار", "المظهر", "Appearance"),
    "auto": ("خۆکار", "تلقائي", "Automatic"),
    "light": ("ڕووناک", "فاتح", "Light"),
    "dark": ("تاریک", "داكن", "Dark"),
    "reading": ("خوێندنەوە", "القراءة", "Reading"),
    // Audio
    "listen": ("گوێگرتن", "استماع", "Listen"),
    "audio": ("دەنگ", "الصوت", "Audio"),
    "pause": ("وەستان", "إيقاف مؤقت", "Pause"),
    "previous": ("ئایەتی پێشوو", "الآية السابقة", "Previous ayah"),
    "following": ("ئایەتی دواتر", "الآية التالية", "Next ayah"),
    "reciter": ("قورئانخوێن", "القارئ", "Reciter"),
    "murattal": ("مرتّل", "مرتّل", "Murattal"),
    "mujawwad": ("مجوّد", "مجوّد", "Mujawwad"),
    "muallim": ("مصحف معلّم", "المصحف المعلّم", "Teaching"),
    "playback": ("لێدان", "التشغيل", "Playback"),
    "repeat": ("دووبارەکردنەوەی هەر ئایەتێک", "تكرار كل آية", "Repeat each ayah"),
    "stopAt": ("وەستان لە", "التوقف عند", "Stop at"),
    "endSurah": ("کۆتایی سورەت", "نهاية السورة", "End of the surah"),
    "endJuz": ("کۆتایی جوز", "نهاية الجزء", "End of the juz"),
    "noStop": ("مەوەستە", "لا يتوقف", "Don't stop"),
    "speed": ("خێرایی", "السرعة", "Speed"),
    "sleep": ("کاتی خەوتن", "مؤقت النوم", "Sleep timer"),
    "off": ("کوژاوە", "مطفأ", "Off"),
    "stop": ("وەستاندن", "إيقاف", "Stop"),
    "download": ("داگرتن بۆ بێ ئینتەرنێت", "تنزيل للاستماع دون إنترنت", "Download for offline"),
    "downloadHint": ("تا داگرتن تەواو دەبێت ئەپەکە بە کراوەیی بهێڵەرەوە. دەنگەکان لە everyayah.com ـەوەن", "أبقِ التطبيق مفتوحًا حتى يكتمل التنزيل. الصوت من everyayah.com", "Keep the app open until the download is done. Audio from everyayah.com"),
    "downloadFailed": ("هەندێک ئایەت دانەگیران، دووبارە هەوڵبدەوە", "لم تُنزَّل بعض الآيات، حاول مرة أخرى", "Some ayat were not downloaded. Try again"),
    "wholeQuran": ("هەموو قورئان", "القرآن كاملًا", "The whole Quran"),
    "deleteAudio": ("سڕینەوەی دەنگەکان", "حذف الملفات الصوتية", "Delete the audio"),
    "noInternet": ("ئینتەرنێت نییە", "لا يوجد اتصال بالإنترنت", "No internet connection"),
    // Daily
    "daily": ("ڕۆژانە", "اليومي", "Daily"),
    "fajr": ("بەیانی", "الفجر", "Fajr"), "sunrise": ("خۆرهەڵاتن", "الشروق", "Sunrise"), "dhuhr": ("نیوەڕۆ", "الظهر", "Dhuhr"),
    "asr": ("عەسر", "العصر", "Asr"), "maghrib": ("ئێوارە", "المغرب", "Maghrib"), "isha": ("خەوتنان", "العشاء", "Isha"),
    "remaining": ("ماوە", "المتبقي", "In"),
    "hour1": ("کاتژمێر", "س", "h"), "minute1": ("خولەک", "د", "min"), "and": (" و ", " و ", " "),
    "chooseCity": ("شارەکەت هەڵبژێرە", "اختر مدينتك", "Choose your city"),
    "chooseCityHint": ("بۆ ئەوەی کاتی بانگ و قیبلە ڕاست بن", "لتكون أوقات الصلاة والقبلة صحيحة", "So that prayer times and the qibla are right"),
    "useLocation": ("شوێنی ئێستام", "موقعي الحالي", "Use my location"),
    "fromList": ("لە لیست", "من القائمة", "From the list"),
    "myPlace": ("شوێنی من", "موقعي", "My location"),
    "city": ("شار", "المدينة", "City"),
    "searchCity": ("گەڕان بۆ شار", "ابحث عن مدينة", "Search a city"),
    "locationOff": ("ڕێگە بە شوێن نەدراوە. شارەکەت لە لیستەکە هەڵبژێرە", "لم يُسمح بالموقع. اختر مدينتك من القائمة", "Location is not allowed. Choose your city from the list"),
    "suhoor": ("کۆتایی پارشێو", "نهاية السحور", "Suhoor ends"), "iftar": ("بەربانگ", "الإفطار", "Iftar"),
    // Adhkar
    "morning": ("زیکری بەیانیان", "أذكار الصباح", "Morning adhkar"),
    "evening": ("زیکری ئێواران", "أذكار المساء", "Evening adhkar"),
    "afterPrayer": ("زیکری دوای نوێژ", "أذكار بعد الصلاة", "After prayer"),
    "sleepZikr": ("زیکری خەوتن", "أذكار النوم", "Before sleep"),
    "begin": ("دەست پێبکە", "ابدأ", "Start"),
    "done": ("تەواو بوو", "اكتملت", "Done"),
    "accepted": ("خوا لێت قبوڵ بکات", "تقبّل الله منك", "May Allah accept it"),
    "again": ("دووبارە", "من جديد", "Again"),
    "tapToCount": ("دەست لێبدە بۆ ژماردن", "المس للعدّ", "Tap to count"),
    "backOne": ("پێشوو", "السابق", "Previous"), "nextOne": ("دواتر", "التالي", "Next"),
    // Qibla
    "qibla": ("قیبلە", "القبلة", "Qibla"),
    "toMakkah": ("بەرەو مەککە", "نحو مكة", "Towards Makkah"),
    "facing": ("ڕووت لە قیبلەیە", "أنت باتجاه القبلة", "You face the qibla"),
    "turnRight": ("بسووڕێ بۆ لای ڕاست", "استدر إلى اليمين", "Turn right"),
    "turnLeft": ("بسووڕێ بۆ لای چەپ", "استدر إلى اليسار", "Turn left"),
    "noCompass": ("ئەم ئامێرە قیبلەنمای نییە. قیبلە لە باکوورەوە:", "لا توجد بوصلة في هذا الجهاز. القبلة من الشمال:", "This device has no compass. The qibla from north:"),
    "calibrate": ("مۆبایلەکە بە شێوەی ژمارە 8 بجووڵێنە و لە ئاسن دووری بخەرەوە", "حرّك الهاتف على شكل الرقم 8 وأبعده عن المعادن", "Move the iPhone in a figure 8, away from metal"),
    "allowForNorth": ("بۆ وردی زیاتر ڕێگە بە شوێن بدە", "اسمح بالموقع لدقة أكبر", "Allow location for a more exact direction"),
    // Reminders
    "reminders": ("ئاگادارکردنەوە", "التنبيهات", "Reminders"),
    "adhan": ("بانگ", "الأذان", "Adhan"),
    "silent": ("بێدەنگ", "صامت", "Silent"),
    "before": ("پێش بانگ", "قبل الأذان", "Before the adhan"),
    "none": ("نا", "لا", "No"),
    "hearAdhan": ("گوێگرتن لە بانگ", "استمع إلى الأذان", "Listen to the adhan"),
    "adhanHint": ("لە ئاگادارکردنەوەدا بەشی یەکەمی بانگ لێدەدرێت (سنووری ئایفۆنە). دەستی لێبدە بۆ هەموو بانگەکە", "يُسمع في التنبيه أول الأذان فقط (حد الآيفون). المس التنبيه لسماعه كاملًا", "A notification plays the first part of the adhan (a limit of the iPhone). Tap it to hear it whole"),
    "popup": ("زیکری بچووک لەسەر شاشە", "أذكار قصيرة على الشاشة", "Short adhkar on screen"),
    "every": ("هەر", "كل", "Every"),
    "popupHint": ("لە ٨ی بەیانی تا ١٠ی شەو، چەند چرکەیەک لە سەرەوە دەردەکەوێت و خۆی دەڕوات", "من ٨ صباحًا إلى ١٠ مساءً، يظهر في الأعلى ثوانيَ ثم يختفي", "From 8 in the morning to 10 at night it shows at the top for a few seconds and goes away"),
    "showSample": ("نموونەیەک پیشان بدە", "اعرض مثالًا", "Show an example"),
    "zikr": ("زیکر", "ذكر", "Zikr"), "both": ("هەردوو", "كلاهما", "Both"),
    "prayerTimeOf": ("کاتی بانگی", "حان وقت صلاة", "It is time for"),
    "toAdhanOf": ("ماوە بۆ بانگی", "على صلاة", "until"),
    "openToGoOn": ("ئەپەکە بکەرەوە بۆ ئەوەی ئاگادارکردنەوەی بانگ بەردەوام بێت", "افتح التطبيق لتستمر تنبيهات الصلاة", "Open the app to keep the prayer reminders going"),
    "notAllowed": ("ئاگادارکردنەوە بۆ ئەم ئەپە کوژاوەیە", "التنبيهات مطفأة لهذا التطبيق", "Notifications are off for this app"),
    "openSettings": ("کردنەوەی ڕێکخستنەکان", "افتح الإعدادات", "Open Settings"),
    "fixMinutes": ("ڕێکخستنی خولەکەکان", "ضبط الدقائق", "Adjust the minutes"),
    "fixMinutesHint": ("ئەگەر کاتەکان لەگەڵ مزگەوتەکەت جیاواز بوون", "إذا اختلفت الأوقات عن مسجدك", "If the times differ from your mosque"),
    "prayerWidget": ("کاتی بانگ", "أوقات الصلاة", "Prayer times"),
    "prayerWidgetHint": ("ویجێتەکە نازانێت کام شارت هەڵبژاردووە، بۆیە کاتی هەولێر پیشان دەدات", "لا يعرف الويدجت مدينتك، لذلك يعرض أوقات أربيل", "The widget can't learn your city, so it shows the times of Erbil"),
    // Meaning
    "meaning": ("واتای ئایەتەکە بە کوردی", "التفسير الميسر", "Meaning of the ayah"),
    "ayahForYou": ("ئایەتێک بۆ تۆ", "آية لك", "An ayah for you"),
    // Reading by touch
    "meaningShort": ("واتا", "المعنى", "Meaning"),
    "holdHint": ("بۆ واتای وشە، دەستی لەسەر ڕابگرە", "لمعنى كلمة اضغط عليها مطولًا", "Hold a word for its meaning"),
    // Daily groups
    "prayerWord": ("نوێژ", "الصلاة", "Prayer"), "zikrGroup": ("زیکر", "الأذكار", "Adhkar"), "toolsGroup": ("ژمێرکاری", "الحساب", "Tools"),
    "morningShort": ("بەیانیان", "الصباح", "Morning"), "eveningShort": ("ئێواران", "المساء", "Evening"),
    "afterPrayerShort": ("دوای نوێژ", "بعد الصلاة", "After prayer"), "sleepShort": ("خەوتن", "النوم", "Sleep"),
    // Prayer tracker and missed prayers
    "myPrayers": ("نوێژەکانم", "صلواتي", "My prayers"),
    "thisWeek": ("ئەم هەفتەیە", "هذا الأسبوع", "This week"),
    "excused": ("ڕۆژی عوزر", "يوم عذر", "Excused day"),
    "excusedHint": ("بۆ ژنان لە کاتی عوزردا. ناچێتە ناو قەزا", "للنساء وقت العذر. لا يُحسب في القضاء", "For women in their period. Nothing is owed"),
    "unmarked": ("نوێژی نیشانەنەکراو", "صلوات بلا علامة", "prayers not marked"),
    "unmarkedHint": ("ئەگەر نەتکردوون، بیانخە ناو قەزا", "إن لم تصلّها فأضفها إلى القضاء", "If you did not pray them, add them to the missed ones"),
    "toMissed": ("بیخە ناو قەزا", "إلى القضاء", "Add"),
    "staysHere": ("تەنها لەسەر مۆبایلەکەت دەمێنێتەوە", "يبقى على هاتفك فقط", "It stays only on your iPhone"),
    "missed": ("قەزا", "القضاء", "Missed"),
    "missedHint": ("ژمارەکە بنووسە، و هەر جارێک یەکێکت گێڕایەوە دەست لە ✓ بدە", "اكتب العدد، والمس ✓ كلما قضيت واحدة", "Write the number, and tap ✓ each time you make one up"),
    "ramadanFast": ("ڕۆژووی ڕەمەزان", "صيام رمضان", "Ramadan fasts"),
    "left2": ("ماوە", "المتبقي", "Left"),
    "prayersWord": ("نوێژ", "صلاة", "prayers"), "fastsWord": ("ڕۆژوو", "يوم صيام", "fasts"), "daysWord": ("ڕۆژدا", "يومًا", "days"),
    "ifFive": ("ئەگەر ڕۆژی ٥ نوێژ بگێڕیتەوە، تەواو دەبێت لە", "إذا قضيت ٥ صلوات يوميًا تنتهي في", "With 5 a day you finish in"),
    "madeOne": ("یەکێکم گێڕایەوە", "قضيت واحدة", "Made one up"), "edit": ("گۆڕین", "تعديل", "Edit"),
    // Miras
    "miras": ("میرات", "الميراث", "Inheritance"),
    "deceased": ("کۆچکردوو", "المتوفّى", "The deceased"), "man": ("پیاو", "رجل", "Man"), "woman": ("ژن", "امرأة", "Woman"),
    "estate": ("هەموو ماڵەکە", "التركة كلها", "The whole estate"), "funeral": ("خەرجی ناشتن", "تكاليف الدفن", "Funeral costs"),
    "debts": ("قەرز", "الديون", "Debts"), "will": ("وەسیەت", "الوصية", "Will"),
    "willNote": ("تا سێیەک، بۆ کەسێک کە میراتگر نییە", "حتى الثلث، لغير وارث", "Up to a third, for one who does not inherit"),
    "willCut": ("وەسیەت لە سێیەک زیاترە. تەنها سێیەکەکە حیساب کراوە", "الوصية أكثر من الثلث، فحُسب الثلث فقط", "The will is over a third. Only a third is counted"),
    "net": ("ماوە بۆ میرات", "الباقي للورثة", "Left for the heirs"), "madhhab": ("مەزهەب", "المذهب", "School"),
    "nextHeirs": ("دواتر: میراتگران", "التالي: الورثة", "Next: the heirs"),
    "whoLives": ("کێ لە ژیاندایە؟", "من هم الأحياء؟", "Who is alive?"),
    "moreHeirs": ("خزمی تر", "أقارب آخرون", "Other relatives"),
    "heirsHint": ("تەنها ئەوانە بنووسە کە لە کاتی مردنەکەدا لە ژیاندا بوون", "اكتب من كان حيًّا وقت الوفاة فقط", "Only those who were alive at the time of death"),
    "showShares": ("بەشەکان ببینە", "اعرض الأنصبة", "Show the shares"), "shares": ("بەشەکان", "الأنصبة", "The shares"),
    "each": ("هەریەک", "لكل واحد", "Each"), "blockedBy": ("بەش نابات بەهۆی", "محجوب بـ", "No share because of the"),
    "leftOver": ("ماوەتەوە", "الباقي", "Left over"),
    "leftOverHint": ("هیچ خزمێکی نزیک لە لیستەکەدا نییە بۆ ئەم بەشە. بۆ خزمە دوورەکان لە زانایەک بپرسە", "لا يوجد في القائمة وارث لهذا الباقي. اسأل عالمًا عن ذوي الأرحام", "No heir of the list takes this. Ask a scholar about distant relatives"),
    "awlHint": ("بەشەکان لە هەموو ماڵەکە زیاتر بوون، بۆیە هەموویان بە ڕێژە کەم کراونەتەوە", "زادت الفروض على التركة فنقصت الأنصبة كلها بنسبتها", "The shares were more than the whole, so all became smaller in proportion"),
    "raddHint": ("ئەوەی مابووەوە گەڕێنرایەوە بۆ میراتگران، جگە لە مێرد و ژن. لە مەزهەبی مالیکی و شافیعیدا ڕای کۆنتر دەڵێت بۆ بەیتولمالە", "رُدّ الباقي على الورثة إلا الزوجين. والقول القديم عند المالكية والشافعية أنه لبيت المال", "The rest went back to the heirs, but not to the spouse. In the older Maliki and Shafi'i view it goes to the public treasury"),
    "askScholar": ("پێش دابەشکردن لە زانایەکی ئایینی یان دادگا بپرسە", "راجع عالمًا أو المحكمة قبل القسمة", "Ask a scholar or the court before you divide"),
    "askScholarHint": ("یاسای وڵات دەکرێت جیاواز بێت لە فیقهـ. هەروەها منداڵی لە سکدا و کەسی ونبوو حوکمی تایبەتیان هەیە", "قد يختلف قانون البلد عن الفقه. وللحمل والمفقود أحكام خاصة", "The law of the country can differ. An unborn child or a missing person has rules of its own"),
    // About
    "developer": ("گەشەپێدەر", "المطوّر", "Developer"), "portfolio": ("پۆرتفۆلیۆ", "معرض أعمالي", "Portfolio"),
    "email": ("ئیمەیڵ", "البريد الإلكتروني", "Email"), "sources": ("سەرچاوەکان", "المصادر", "Sources"), "version": ("وەشانی", "الإصدار", "Version"),
    // Backup
    "backup": ("پاراستنی زانیارییەکان", "نسخة احتياطية", "Backup"),
    "backupHint": ("نیشانەکان، خەتم، نوێژەکانم، قەزا و ڕێکخستنەکان لە یەک فایلدا", "العلامات والختمة وصلواتي والقضاء والإعدادات في ملف واحد", "Saved ayat, khatm, prayers, missed prayers and settings in one file"),
    "backupSave": ("پاشەکەوتکردنی فایل", "حفظ ملف", "Save a file"), "backupSaveHint": ("بۆ Files یان iCloud Drive", "في الملفات أو iCloud Drive", "To Files or iCloud Drive"),
    "backupOpen": ("گەڕاندنەوە لە فایل", "استعادة من ملف", "Restore from a file"), "backupOpenHint": ("لە مۆبایلێکی نوێ یان دوای دامەزراندنەوە", "على هاتف جديد أو بعد إعادة التثبيت", "On a new iPhone or after installing again"),
    "lastBackup": ("دوا پاشەکەوت", "آخر نسخة", "Last backup"), "backupDone": ("پاشەکەوت کرا", "تم الحفظ", "Saved"),
    "backupBack": ("هەموو شتێک گەڕێنرایەوە", "تمت الاستعادة", "Everything is back"), "backupBad": ("ئەم فایلە ناکرێتەوە", "تعذّر فتح هذا الملف", "This file can't be opened"),
    "backupAsk": ("شوێنی ئێستا بگرێتەوە؟", "استبدال الحالي؟", "Replace what is here?"),
    "backupAskHint": ("ئەوەی ئێستا لە ئەپەکەدایە دەسڕێتەوە و ئەوەی ناو فایلەکە دادەنرێت", "سيُحذف ما في التطبيق الآن ويوضع ما في الملف", "What is in the app now is removed, and the file takes its place"),
    "backupReplace": ("بیگەڕێنەوە", "استعادة", "Restore"),
    // Numbers
    "digits": ("ژمارەکان", "الأرقام", "Numbers"), "digitsKurdish": ("کوردی", "عربية", "Kurdish"), "digitsLatin": ("ئینگلیزی", "إنجليزية", "English"),
    // Notes
    "note": ("تێبینی", "ملاحظة", "Note"), "noteAndColor": ("تێبینی و ڕەنگ", "ملاحظة ولون", "Note and color"), "noteColor": ("ڕەنگی", "اللون", "Color"),
    "writeNote": ("تێبینییەکەت لێرە بنووسە…", "اكتب ملاحظتك هنا…", "Write your note here…"), "myNotes": ("تێبینییەکانم", "ملاحظاتي", "My notes"),
    // Pictures
    "asText": ("وەک نووسین", "كنص", "As text"), "asPicture": ("ناردنی ئایەت وەک وێنە", "إرسال الآية كصورة", "Send the ayah as a picture"),
    "withMeaning": ("لەگەڵ واتا", "مع المعنى", "With the meaning"), "square": ("چوارگۆشە", "مربع", "Square"), "story": ("ستۆری", "قصة", "Story"), "send": ("ناردن", "إرسال", "Send"),
    // Search
    "inText": ("لە ئایەت", "في الآيات", "In the ayat"), "inMeaning": ("لە واتا", "في المعنى", "In the meaning"),
    // Quiet reading
    "quiet": ("خوێندنەوەی بێدەنگ", "قراءة هادئة", "Quiet reading"),
    // Reading goal
    "todayPages": ("خوێندنەوەی ئەمڕۆ", "قراءة اليوم", "Read today"), "daysInRow": ("ڕۆژ بەدوای یەکدا", "أيام متتالية", "days in a row"),
    "bestRow": ("باشترین", "الأفضل", "Best"), "dailyGoal": ("ئامانجی ڕۆژانە", "الهدف اليومي", "Daily goal"),
    // Memorizing
    "memorize": ("لەبەرکردن", "الحفظ", "Memorize"), "repeatToday": ("پێداچوونەوەی ئەمڕۆ", "مراجعة اليوم", "To repeat today"),
    "showAll": ("هەموو دیار", "إظهار", "Show"), "hideSome": ("هەندێک", "إخفاء بعض", "Hide some"), "hideAll": ("هەموو شاراوە", "إخفاء الكل", "Hide all"),
    "tapHidden": ("دەست لە وشەیەکی شاراوە بدە بۆ بینینی", "المس كلمة مخفية لإظهارها", "Tap a hidden word to see it"), "hiddenWord": ("وشەی شاراوە", "كلمة مخفية", "Hidden word"),
    "listenRepeat": ("گوێ بگرە و دووبارەی بکەرەوە", "استمع وكرّر", "Listen and repeat"),
    "fromAyah": ("لە ئایەتی", "من الآية", "From ayah"), "toAyah": ("تا ئایەتی", "إلى الآية", "To ayah"),
    "eachAyah": ("دووبارەکردنەوەی هەر ئایەتێک", "تكرار كل آية", "Times for each ayah"), "restBetween": ("وچان لە نێوانیاندا", "وقفة بينها", "Rest between"), "seconds": ("چرکە", "ث", "sec"),
    "knowIt": ("لەبەرم کرد", "حفظتها", "I know it"), "repeatedWell": ("باش لەبیرمە", "أتذكرها جيدًا", "I still know it"), "repeatAgain": ("لەبیرم چووە", "نسيتها", "I forgot"),
    "memorized": ("لەبەرکراو", "المحفوظ", "Memorized"), "removeFromList": ("لە لیستی لەبەرکراو دەریبهێنە", "أزلها من المحفوظ", "Remove from the list"),
    // Lock Screen
    "tapToOpen": ("دەست لێبدە بۆ کردنەوە", "المس للفتح", "Tap to open"),
    "daysToRamadan": ("ڕۆژ ماوە بۆ ڕەمەزان", "يومًا على رمضان", "days until Ramadan"), "ramadanNow": ("ڕەمەزانتان پیرۆز بێت", "رمضان مبارك", "Ramadan Mubarak"),
    "names": ("ناوە جوانەکانی خوا", "أسماء الله الحسنى", "Names of Allah"), "searchShort": ("گەڕان", "بحث", "Search"), "namesSource": ("ڕیزبەندی بەپێی گێڕانەوەی ترمذی. مانای کوردی: imanikurd (MIT). مانای عەرەبی: ویکیپیدیا (CC BY-SA)", "الترتيب بحسب رواية الترمذي. المعاني: ويكيبيديا العربية (CC BY-SA)", "Order as narrated by al-Tirmidhi. Meanings: imanikurd (MIT)"),
    "nameOfDay": ("ناوی ئەمڕۆ", "اسم اليوم", "Name of the day"),
    "allTimes": ("هەر ٥ بانگەکە", "كل الأوقات", "All times"), "zikrNow": ("زیکری ئەم کاتە", "ذكر هذا الوقت", "Adhkar now"), "hijriRamadan": ("کۆچی و ڕەمەزان", "الهجري ورمضان", "Hijri and Ramadan"),
    "howControls": ("دوگمەکانی خوارەوەی شاشەی قوفڵ (فلاش و کامێرا) دەتوانیت بگۆڕیت: دەست لەسەر شاشەی قوفڵ ڕابگرە، Customize، پاشان دوگمەکە لابە و + دابگرە. قورئان، قیبلە و تەسبیح هەن", "يمكنك تغيير زرّي أسفل شاشة القفل (المصباح والكاميرا): اضغط مطولًا على الشاشة، ثم Customize، أزل الزر واضغط +. ستجد القرآن والقبلة والتسبيح", "You can change the two buttons at the bottom of the Lock Screen: hold it, tap Customize, remove a button and tap +. You find Quran, qibla and tasbih"),
    // Understanding
    "tafsir": ("تەفسیر", "تفسير", "Tafsir"), "irab": ("إعراب", "إعراب", "Grammar"), "wordByWord": ("وشە بە وشە", "كلمة كلمة", "Word by word"), "allWords": ("هەموو وشەکان", "كل الكلمات", "All words"),
    "bookSilent": ("ئەم کتێبە لەسەر ئەم ئایەتە شتێکی نەنووسیوە.", "لم يذكر هذا الكتاب شيئًا عن هذه الآية.", "This book says nothing about this ayah."),
    "kashshafNote": ("بۆ زمان و ڕەوانبێژی بەناوبانگە. دانەرەکەی موعتەزیلی بووە، بۆیە لە باوەڕدا هەندێک قسەی جێی ڕەخنەیە.", "مشهور في اللغة والبلاغة. مؤلفه معتزلي، فلا يؤخذ منه في مسائل العقيدة.", "Known for language and rhetoric. Its author was a Mu'tazili, so scholars do not follow him in matters of creed."),
    "asbabNote": ("هەموو گێڕانەوەکانی ناو ئەم کتێبە سەحیح نین.", "ليست كل روايات هذا الكتاب صحيحة.", "Not all narrations in this book are authentic."),
    "naskhNote": ("زانایان لە زۆربەی ئەم ئایەتانەدا ڕایان جیاوازە. ئەمە ڕای مەککی کوڕی ئەبی تالیبە و ئەوانەی باسی کردوون.", "اختلف العلماء في أكثر هذه الآيات. وهذا كلام مكي بن أبي طالب وما نقله.", "Scholars differ about most of these ayat. These are the words of Makki ibn Abi Talib and those he quotes."),
    "asbab": ("هۆی دابەزین", "أسباب النزول", "Why it was revealed"), "similar": ("ئایەتە لێکچووەکان", "المتشابهات", "Similar ayat"), "qiraat": ("خوێندنەوەکان", "القراءات", "Readings"),
    "naskh": ("الناسخ والمنسوخ", "الناسخ والمنسوخ", "Abrogation"), "topics": ("بابەتەکان", "الموضوعات", "Topics"), "aboutSurah": ("دەربارەی سورەت", "عن السورة", "About the surah"),
    "similarHint": ("جیاوازییەکان بە سەوز دیاری کراون.", "الفروق ملوّنة بالأخضر.", "The differences are green."),
    "qiraatNote": ("دە خوێندنەوە متەواتیرەکە. سەرچاوە: الموسوعة القرآنية · Quranpedia.net", "القراءات العشر المتواترة. المصدر: الموسوعة القرآنية · Quranpedia.net", "The ten readings. Source: Quranpedia.net"),
    "kind": ("جۆر", "النوع", "Kind"), "order": ("ڕیزی دابەزین", "ترتيب النزول", "Order revealed"),
    "info-introduction": ("پێناسە", "نبذة", "Introduction"), "info-asmaoha": ("ناوەکانی", "أسماؤها", "Names"), "info-grace": ("گەورەیی", "فضلها", "Virtue"), "info-purposes": ("مەبەستەکانی", "مقاصدها", "Aims"),
    "info-topics": ("بابەتە سەرەکییەکان", "موضوعاتها", "Main topics"), "info-revelation": ("هۆی دابەزین", "أسباب النزول", "Why it was revealed"), "info-prophet": ("سوننەتی پێغەمبەر ﷺ تێیدا", "هدي النبي ﷺ فيها", "The Prophet's ﷺ practice"),
    "searchTopic": ("گەڕان بە ناوی عەرەبی", "ابحث عن موضوع", "Search in Arabic"),
    "topicAllah": ("خوای گەورە", "الله جل جلاله", "Allah"), "topicPatience": ("ئارامگری", "الصبر", "Patience"), "topicPrayer": ("نوێژ", "الصلاة", "Prayer"), "topicDua": ("نزا", "الدعاء", "Dua"),
    "topicRepentance": ("تۆبە", "التوبة", "Repentance"), "topicThanks": ("سوپاسگوزاری", "الشكر", "Thankfulness"), "topicParents": ("چاکە لەگەڵ دایک و باوک", "بر الوالدين", "Kindness to parents"), "topicFamily": ("خێزان", "الأسرة", "Family"),
    "topicJustice": ("دادپەروەری", "العدل", "Justice"), "topicTrade": ("بازرگانی", "التجارة", "Trade"), "topicProvision": ("ڕزق", "الرزق", "Provision"), "topicKnowledge": ("زانست", "العلم", "Knowledge"),
    "topicParadise": ("بەهەشت", "الجنة", "Paradise"), "topicFire": ("دۆزەخ", "النار", "The Fire"), "topicJudgement": ("ڕۆژی قیامەت", "يوم القيامة", "Judgement Day"), "topicDeath": ("مردن", "الموت", "Death"),
    "topicBelievers": ("سیفاتی باوەڕداران", "صفات المؤمنين", "The believers"), "topicTruth": ("ڕاستگۆیی", "الصدق", "Truthfulness"), "topicOrphan": ("هەتیو", "اليتيم", "Orphans"), "topicIbrahim": ("ئیبراهیم سەلامی لێ بێت", "إبراهيم عليه السلام", "Ibrahim, peace be upon him"),
    "timesInQuran": ("جار لە قورئاندا", "مرة في القرآن", "times in the Quran"), "formsHint": ("دەست لە وشەیەک بدە بۆ بینینی ئایەتەکانی", "المس كلمة لترى آياتها", "Tap a word to see its ayat"),
    "tajweed": ("ڕەنگی تەجوید", "ألوان التجويد", "Tajweed colors"), "tajGhunnah": ("غوننە و ئیدغام", "غنة وإدغام", "Ghunnah, idgham"), "tajIkhfa": ("ئیخفا", "إخفاء", "Ikhfa"), "tajIqlab": ("ئیقلاب", "إقلاب", "Iqlab"), "tajQalqalah": ("قەلقەلە", "قلقلة", "Qalqalah"),
    "tajMadd": ("مەد ٤-٥", "مد ٤-٥", "Madd 4-5"), "tajArid": ("مەد ٢-٤-٦", "مد ٢-٤-٦", "Madd 2-4-6"), "tajLazim": ("مەد ٦", "مد لازم ٦", "Madd 6"), "tajSilent": ("ناخوێندرێتەوە", "لا يُلفظ", "Not pronounced"),
    // Days and nights
    "daysGroup": ("ڕۆژ و شەو", "الأيام والليالي", "Days and nights"), "readGroup": ("فەرموودە و نزا", "حديث ودعاء", "Hadith and duas"),
    "nightPrayer": ("شەونوێژ", "قيام الليل", "Night prayer"), "lastThird": ("سێیەکی کۆتایی شەو", "الثلث الأخير من الليل", "Last third of the night"), "lastThirdHint": ("کاتی شەونوێژ و نزا", "وقت القيام والدعاء", "Time for night prayer and dua"), "lastThirdNow": ("ئێستا کاتیەتی", "حان وقته الآن", "It is now"),
    "duha": ("چێشتەنگاو (الضحى)", "صلاة الضحى", "Duha"), "duhaHint": ("لە ٢ ڕکات بەرەو سەر", "ركعتان فأكثر", "2 rakahs or more"), "midnight": ("نیوەی شەو", "منتصف الليل", "Middle of the night"), "midnightHint": ("کۆتایی کاتی خوێندنی خەوتنان", "نهاية وقت العشاء الاختياري", "End of the preferred time of Isha"),
    "witr": ("ویتر", "الوتر", "Witr"), "witrHint": ("لە دوای خەوتنان تا بەیانی", "من بعد العشاء إلى الفجر", "After Isha until Fajr"), "nightRemind": ("ئاگادارم بکەوە بۆ شەونوێژ", "ذكّرني بقيام الليل", "Remind me of the night prayer"),
    "nightRemindHint": ("هەموو شەوێک لە سەرەتای سێیەکی کۆتاییدا.", "كل ليلة في أول الثلث الأخير.", "Each night when the last third begins."), "nightSource": ("شەو لە خۆرئاوابوونەوە تا بەیانی ژمێردراوە.", "يُحسب الليل من المغرب إلى الفجر.", "The night is counted from Maghrib to Fajr."),
    "tomorrow": ("سبەینێ", "غدًا", "Tomorrow"), "hijriCalendar": ("ڕۆژژمێری کۆچی", "التقويم الهجري", "Hijri calendar"), "whiteDays": ("ڕۆژە سپییەکان", "الأيام البيض", "White days"), "monThu": ("دووشەممە و پێنجشەممە", "الاثنين والخميس", "Monday and Thursday"), "about1": ("نزیکەی", "نحو", "About"),
    "hijriFix": ("ڕاستکردنەوەی ڕۆژ", "تعديل اليوم", "Adjust the day"), "hijriNote": ("بەپێی ڕۆژژمێری أم القرى. بە بینینی مانگ لەوانەیە ڕۆژێک بگۆڕێت.", "بحسب تقويم أم القرى. وقد يختلف يومًا بحسب رؤية الهلال.", "By the Umm al-Qura calendar. The sighting of the moon can change it by a day."),
    "eventRamadan": ("سەرەتای ڕەمەزان", "أول رمضان", "Ramadan begins"), "eventFitr": ("جەژنی ڕەمەزان", "عيد الفطر", "Eid al-Fitr"), "eventArafah": ("ڕۆژی عەرەفە", "يوم عرفة", "Day of Arafah"), "eventAdha": ("جەژنی قوربان", "عيد الأضحى", "Eid al-Adha"), "eventYear": ("ساڵی نوێی کۆچی", "رأس السنة الهجرية", "Hijri new year"), "eventAshura": ("عاشوورا", "عاشوراء", "Ashura"),
    "fasting": ("ڕۆژووی سوننەت", "صيام التطوع", "Voluntary fasting"), "remindMe": ("ئاگادارم بکەوە", "ذكّرني", "Remind me of"), "remindAt": ("کاتی ئاگادارکردنەوە", "وقت التذكير", "Time"), "eveBefore": ("ئێوارەی پێشتر", "مساء اليوم السابق", "The evening before,"),
    "fastWeek": ("دووشەممە و پێنجشەممە", "الاثنين والخميس", "Monday and Thursday"), "fastWhite": ("ڕۆژە سپییەکان (١٣، ١٤، ١٥)", "الأيام البيض (١٣، ١٤، ١٥)", "White days (13, 14, 15)"), "fastAshura": ("تاسووعا و عاشوورا", "تاسوعاء وعاشوراء", "9 and 10 Muharram"), "fastArafah": ("عەرەفە", "عرفة", "Arafah"), "fastShawwal": ("شەش ڕۆژی شەووال", "ست من شوال", "Six days of Shawwal"),
    "fastTomorrow": ("سبەینێ ڕۆژووی سوننەتە", "غدًا صيام تطوع", "Tomorrow is a day for fasting"), "fastNote": ("لە ڕۆژانی جەژن و تەشریقدا ئاگادار ناکرێیتەوە، چونکە ڕۆژوو تێیاندا دروست نییە.", "لا تذكير في العيدين وأيام التشريق، فصيامها لا يجوز.", "No reminders on the days of Eid and Tashriq, when fasting is not allowed."),
    "hadith": ("فەرموودە", "الحديث", "Hadith"), "allHadith": ("هەموو", "الكل", "All"), "forty": ("چل فەرموودەی نەوەوی", "الأربعون النووية", "Forty of an-Nawawi"), "searchHadith": ("گەڕان لە فەرموودەکان", "ابحث في الأحاديث", "Search hadiths"), "noSavedHadith": ("هیچ فەرموودەیەک پاشەکەوت نەکراوە", "لا أحاديث محفوظة", "No saved hadith"),
    "hadithOfDay": ("فەرموودەی ڕۆژ", "حديث اليوم", "Hadith of the day"), "hadithEveryDay": ("هەموو بەیانییەک ٨:٠٠ بۆم بنێرە", "أرسله لي كل صباح ٨:٠٠", "Send it to me each morning at 8:00"), "explanation": ("ڕوونکردنەوە", "الشرح", "Explanation"), "benefits": ("سوودەکانی", "من فوائد الحديث", "Benefits"),
    "duas": ("نزاکان", "الأدعية", "Duas"), "dua": ("نزا", "دعاء", "duas"), "timesWord": ("جار", "مرات", "times"), "duaSource": ("حصن المسلم. کوردی: imanikurd", "حصن المسلم", "Hisn al-Muslim. English: hisnmuslim.com"),
    "duaTravel": ("گەشت", "السفر", "Travel"), "duaSick": ("نەخۆشی", "المرض", "Illness"), "duaFood": ("خواردن و ڕۆژوو", "الطعام والصيام", "Food and fasting"), "duaRain": ("باران و ئاسمان", "المطر والسماء", "Rain and sky"), "duaSad": ("خەم و تەنگانە", "الهم والكرب", "Worry and hardship"), "duaMosque": ("دەستنوێژ و مزگەوت", "الوضوء والمسجد", "Wudu and mosque"),
    "duaDay": ("ماڵ و ڕۆژانە", "البيت واليوم", "Home and daily"), "duaPrayer": ("ناو نوێژ", "في الصلاة", "In prayer"), "duaFamily": ("خێزان و منداڵ", "الأسرة والأولاد", "Family and children"), "duaDeath": ("مردوو و گۆڕستان", "الجنازة والقبور", "Funeral and graves"), "duaHajj": ("حەج و عومرە", "الحج والعمرة", "Hajj and Umrah"), "duaOther": ("هی تر", "أخرى", "Other"),
    "zakat": ("زەکات", "الزكاة", "Zakat"), "zCash": ("پارە", "النقود", "Money"), "zGold": ("زێڕ (گرام)", "الذهب (غرام)", "Gold (grams)"), "zGoldNote": ("زێڕی پەتی. ١٨ قیرات جارانی ٠٫٧٥ بکە", "ذهب خالص. عيار ١٨ يضرب في ٠٫٧٥", "Pure gold. For 18 carat times 0.75"), "zSilver": ("زیو (گرام)", "الفضة (غرام)", "Silver (grams)"), "zGoods": ("کاڵای بازرگانی", "عروض التجارة", "Goods for trade"), "zGoodsNote": ("بە نرخی فرۆشتنی ئەمڕۆ", "بسعر بيعها اليوم", "At today's selling price"),
    "zLent": ("قەرزم لای خەڵک", "ديون لي", "Money owed to me"), "zLentNote": ("ئەوەی چاوەڕێی دەکەیت بگەڕێتەوە", "المرجو سدادها", "What you expect to get back"), "zDebts": ("قەرزی سەرم", "ديون عليّ", "Debts I owe"), "zGoldPrice": ("نرخی ١ گرام زێڕی پەتی", "سعر غرام الذهب الخالص", "Price of 1 g pure gold"), "zSilverPrice": ("نرخی ١ گرام زیو", "سعر غرام الفضة", "Price of 1 g silver"), "zPriceNote": ("نرخی ئەمڕۆ خۆت بنووسە", "اكتب سعر اليوم", "Write today's price"),
    "nisab": ("نیساب", "النصاب", "Nisab"), "nisabGold": ("٨٥ گرام زێڕ", "٨٥ غرام ذهب", "85 g gold"), "nisabSilver": ("٥٩٥ گرام زیو", "٥٩٥ غرام فضة", "595 g silver"), "nisabIs": ("بڕی نیساب", "مقدار النصاب", "The nisab is"), "writePrice": ("نرخەکە بنووسە", "اكتب السعر", "Write the price"),
    "zMinus": ("قەرزی سەرم کەم بکەوە", "خصم الديون التي عليّ", "Subtract my debts"), "zMinusNote": ("لای شافیعی قەرز زەکات کەم ناکاتەوە", "عند الشافعية لا يمنع الدين الزكاة", "In the Shafi'i school debts do not reduce zakat"), "zYear": ("ساڵێکی کۆچی بەسەردا تێپەڕیوە", "مضى عليه حول هجري", "Held for a Hijri year"), "zYearNote": ("نزیکەی ٣٥٤ ڕۆژ", "نحو ٣٥٤ يومًا", "About 354 days"),
    "yourZakat": ("زەکاتەکەت (٢٫٥٪)", "زكاتك (٢٫٥٪)", "Your zakat (2.5%)"), "zTotal": ("کۆی گشتی", "المجموع", "Total"), "underNisab": ("نەگەیشتووەتە نیساب، زەکاتی لەسەر نییە", "دون النصاب، لا زكاة فيه", "Below the nisab, no zakat is due"), "overNisab": ("گەیشتووەتە نیساب", "بلغ النصاب", "Above the nisab"), "waitYear": ("چاوەڕێ بکە تا ساڵێکی بەسەردا تێدەپەڕێت", "انتظر حتى يحول عليه الحول", "Wait until a year has passed"),
    "zakatAsk": ("بۆ زێڕی خۆجوانکردن، بەروبووم و ئاژەڵ لە مامۆستایەکی ئایینی بپرسە.", "اسأل عالمًا عن الحلي والزروع والأنعام.", "For worn jewellery, crops and livestock ask a scholar."),
    "live": ("ماوەی بانگ لە Dynamic Island", "العد التنازلي في Dynamic Island", "Countdown in the Dynamic Island"), "liveHint": ("لەسەر شاشەی قوفڵیش دیارە. کە بانگ هات، بەرنامەکە بکەرەوە بۆ بانگی دواتر.", "يظهر أيضًا على شاشة القفل. افتح التطبيق بعد الأذان للصلاة التالية.", "Also on the Lock Screen. Open the app after the adhan for the next prayer."), "liveRefused": ("Live Activities لە ڕێکخستنەکاندا کوژاوەتەوە.", "الأنشطة المباشرة متوقفة في الإعدادات.", "Live Activities are off in Settings."), "timeNow": ("کاتیەتی", "حان الوقت", "It is time"),
    // Learning
    "learnGroup": ("فێربوون", "تعلّم", "Learn"), "learnPrayer": ("فێربوونی نوێژ", "تعلّم الصلاة", "Learn to pray"), "wudu": ("دەستنوێژ", "الوضوء", "Wudu"), "askTeacher": ("لە هەندێک وردەکاریدا مەزهەبەکان جیاوازن. لە مامۆستایەکی ئایینی بپرسە.", "تختلف المذاهب في بعض التفاصيل. اسأل أهل العلم.", "The schools differ in some details. Ask a scholar."),
    "rakahs": ("ڕکاتەکان", "عدد الركعات", "Rakahs"), "sunnahBefore": ("سوننەتی پێش", "سنة قبلية", "Sunnah before"), "fard": ("فەرز", "الفرض", "Fard"), "sunnahAfter": ("سوننەتی دوا", "سنة بعدية", "Sunnah after"), "aloud": ("بە دەنگ", "جهرًا", "Aloud"), "quietly": ("بێ دەنگ", "سرًا", "Quietly"),
    "pilgrim": ("حەج و عومرە", "الحج والعمرة", "Hajj and Umrah"), "umrah": ("عومرە", "العمرة", "Umrah"), "hajj": ("حەج", "الحج", "Hajj"), "roundDone": ("سووڕێکم تەواو کرد", "أتممت شوطًا", "One round done"), "undoRound": ("یەک سووڕ کەم بکەوە", "تراجع عن شوط", "Take one back"), "toMarwah": ("لە سەفاوە بۆ مەڕوە", "من الصفا إلى المروة", "From Safa to Marwah"), "toSafa": ("لە مەڕوەوە بۆ سەفا", "من المروة إلى الصفا", "From Marwah to Safa"),
    "janazah": ("جەنازە", "الجنازة", "Janazah"), "jWash": ("شوشتن", "الغسل", "Washing"), "jShroud": ("کفن", "الكفن", "Shroud"), "jPray": ("نوێژ", "الصلاة", "Prayer"), "jBury": ("ناشتن", "الدفن", "Burial"),
    "mosques": ("مزگەوتی نزیک", "مساجد قريبة", "Mosques nearby"), "mosque": ("مزگەوت", "مسجد", "Mosque"), "noMosques": ("هیچ مزگەوتێک نەدۆزرایەوە", "لم يُعثر على مساجد", "No mosques found"), "mosqueNet": ("پێویستی بە ئینتەرنێتە", "يحتاج إلى الإنترنت", "This needs the internet"), "tryAgain": ("دووبارە هەوڵ بدەرەوە", "حاول مجددًا", "Try again"), "minutesWalk": ("خولەک بە پێ", "دقيقة مشيًا", "min walk"), "meters": ("مەتر", "م", "m"), "km": ("کم", "كم", "km"),
    "mosqueSource": ("لە Apple Maps ـەوە. هەموو مزگەوتەکان تێیدا نین. دەست لە یەکێک بدە بۆ ڕێگاکەی.", "من خرائط Apple، وليست كل المساجد فيها. المس أحدها للطريق.", "From Apple Maps, which does not have all mosques. Tap one for the way."),
    "kids": ("منداڵان", "الأطفال", "Children"), "stars": ("ئەستێرە", "نجمة", "stars"), "kidsHint": ("گوێ بگرە، بیڵێوە و ئەستێرە کۆ بکەرەوە", "استمع وردّد واجمع النجوم", "Listen, say it and collect stars"), "hearAndSay": ("گوێ بگرە و بیڵێوە", "استمع وردّد", "Listen and say it"), "kidsTap": ("دوای هەر ئایەتێک کاتت هەیە بیڵێیتەوە. دەست لە ئایەتێک بدە بۆ بیستنی.", "بعد كل آية وقت لتردّدها. المس آية لسماعها.", "After each ayah there is time to say it. Tap an ayah to hear it."),
    // Styles
    "uthmani": ("الرسم العثماني", "الرسم العثماني", "Uthmani"),
    "royal": ("شاهانە", "ملكي", "Royal"), "garden": ("باخچە", "حديقة", "Garden"), "lapis": ("لاجوەرد", "لازورد", "Lapis"),
    "rose": ("گوڵ", "وردي", "Rose"), "night": ("شەو", "ليل", "Night"),
    "noor": ("نوور", "نور", "Light"), "hilal": ("هیلال", "هلال", "Crescent"), "mihrab": ("میحراب", "محراب", "Mihrab"),
    "qubba": ("گومەز", "قبة", "Dome"), "sada": ("سادە", "بسيط", "Simple"), "glass": ("شووشە", "زجاج", "Glass"),
    "lock-classic": ("تەنها ئایەت", "الآية فقط", "Ayah only"), "lock-hilal": ("هیلال", "هلال", "Crescent"),
    "lock-mihrab": ("میحراب", "محراب", "Mihrab"), "lock-dome": ("گومەز", "قبة", "Dome"), "lock-star": ("ئەستێرە", "نجمة", "Star"),
    "lock-lamp": ("فانۆس", "فانوس", "Lantern"), "lock-box": ("شووشە", "زجاج", "Glass"), "lock-date": ("بەرواری کۆچی", "التاريخ الهجري", "Hijri date"),
    // Adding widgets
    "howHome": ("دەست لەسەر شاشەی سەرەکی ڕابگرە، Edit و پاشان Add Widget دابگرە. القرآن الكريم هەڵبژێرە، بە لادان بگەڕێ و ئەو شێوازە زیاد بکە کە بەدڵتە", "اضغط مطولًا على الشاشة الرئيسية، ثم Edit ثم Add Widget. اختر القرآن الكريم ومرّر حتى تجد الشكل الذي يعجبك", "Touch and hold the Home Screen, tap Edit, then Add Widget. Choose القرآن الكريم and swipe to the style you like"),
    "howLock": ("دەست لەسەر شاشەی قوفڵ ڕابگرە، Customize دابگرە و دەست لە شوێنی ویجێتەکان بدە. القرآن الكريم هەڵبژێرە و شێوازێک زیاد بکە", "اضغط مطولًا على شاشة القفل، ثم Customize، ثم المس مكان الويدجت. اختر القرآن الكريم وأضف الشكل الذي يعجبك", "Touch and hold the Lock Screen, tap Customize, then tap the widget area. Choose القرآن الكريم and add the style you like"),
    "widgetsHome": ("ویجێتی شاشەی سەرەکی", "ويدجت الشاشة الرئيسية", "Home Screen widgets"),
    "widgetsLock": ("ویجێتی شاشەی قوفڵ", "ويدجت شاشة القفل", "Lock Screen widgets")
]
