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

/// A number in the digits of the app's language.
func num(_ value: Int) -> String { Language.current == .en ? String(value) : arabicDigits(value) }

/// Keeps numbers and words of one sentence in the order of the language.
func say(_ text: String) -> String { Language.current.isRTL ? "\u{2067}\(text)\u{2069}" : text }

func tr(_ key: String) -> String {
    guard let row = texts[key] else { return key }
    switch Language.current {
    case .ku: return row.0
    case .ar: return row.1
    case .en: return row.2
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
