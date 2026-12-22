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
    "noSharing": ("ئەم وەشانە ناتوانێت ڕێکخستنەکان بگەیەنێتە ویجێتەکان، بۆیە شێوازی سەرەتایی بەکاردەهێنن", "لا تصل الإعدادات إلى الويدجت في هذه النسخة، لذلك تظهر بالشكل الأساسي", "This copy can't pass settings to the widgets, so they show the standard style"),
    "minutes": ("خولەک", "دقيقة", "minutes"),
    "hours": ("کاتژمێر", "ساعة", "hours"),
    "everyDay": ("ڕۆژێک", "يوم", "Day"),
    // First open
    "welcome": ("بەخێربێیت", "أهلًا بك", "Welcome"),
    "chooseLanguage": ("زمانی ئەپەکە هەڵبژێرە", "اختر لغة التطبيق", "Choose the app's language"),
    "whichPage": ("کام لاپەڕەت بەدڵە؟", "أي صفحة تعجبك؟", "Which page do you like?"),
    "choosePage": ("شێوازێک بۆ خوێندنەوە هەڵبژێرە", "اختر شكل القراءة", "Choose a style for reading"),
    "whichWidget": ("ویجێتەکەت چۆن بێت؟", "كيف تريد الويدجت؟", "How should your widget look?"),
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
    "rose": ("گوڵ", "وردي", "Rose"), "night": ("شەو", "ليل", "Night"), "glass": ("شووشە", "زجاج", "Glass"),
    "emerald": ("زمرود", "زمرد", "Emerald"), "paper": ("موسحەف", "مصحف", "Mushaf"), "gold": ("زێڕین", "ذهبي", "Gold"),
    "simple": ("سادە", "بسيط", "Simple"), "moon": ("هیلال", "هلال", "Crescent"), "dome": ("گومەز", "قبة", "Dome"),
    "arch": ("میحراب", "محراب", "Mihrab"), "andalus": ("ئەندەلوس", "أندلس", "Andalus"), "tile": ("کاشی", "زليج", "Tiles"),
    "lantern": ("فانۆس", "فانوس", "Lantern"), "classic": ("ئایەت و سورەت", "الآية والسورة", "Ayah and surah"),
    "largeText": ("تەنها ئایەت", "الآية فقط", "Ayah only"), "boxed": ("چوارچێوە", "إطار", "Box"),
    "line": ("هێڵ", "خط جانبي", "Side line"), "date": ("بەرواری کۆچی", "التاريخ الهجري", "Hijri date")
]
