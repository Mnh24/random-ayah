# القرآن الكريم

A Quran app for iPhone in Kurdish (Sorani), Arabic and English. It works offline.

- 604 mushaf pages with the exact lines of the Madinah mushaf (1423 AH), and five more decorated styles
- Pages turn like a book, a ribbon marks the reading place, letters grow like in an e-book, and there is a dark mode
- Daily tab: prayer times, adhan and reminders, qibla compass, tasbih, and adhkar for the morning, the evening, after prayer and before sleep
- Short adhkar or ayat that show at the top of the screen now and then
- The meaning of each ayah in Kurdish, Arabic or English
- 25 reciters: listen ayah by ayah, repeat, sleep timer, and downloads for offline
- Search, saved ayat, copy and a memorizing test
- Khatm tracker with a daily part and reminders
- Nine classical Arabic dictionaries: tap a word to read them
- Home Screen and Lock Screen widgets with an ayah, a word and its meaning, or the next prayer

In the decorated styles lines can break in other places than in print.

## Get the IPA

Every push builds an unsigned IPA under **Actions > Build IPA**. Sign and install it with Sideloadly or AltStore, and keep the app extension: it holds the widgets.

## Sources and licenses

- Quran text: Tanzil Quran Text (Uthmani, 1.1), Copyright (C) 2007-2024 Tanzil Project, https://tanzil.net, CC BY 3.0, unchanged. See `TANZIL-LICENSE.txt`.
- Mushaf page fonts (`App/Mushaf/p001.z` to `p604.z`, packed but not changed) and title font: King Fahd Glorious Quran Printing Complex, Madinah, all rights reserved. The Complex lets its fonts be used and distributed free of cost, unchanged and not for sale. Copies from https://github.com/nuqayah/qpc-fonts.
- Lines of the mushaf pages: https://github.com/zonetecde/mushaf-layout, checked against the fonts, a second layout and the words of each ayah. The ornament of the pages was drawn for this app.
- Recitations: https://everyayah.com, loaded when they are played. They belong to their reciters and are not for commercial use.
- Quran font of the other styles and widgets: Amiri Quran, SIL Open Font License 1.1. See `AMIRI-QURAN-LICENSE.txt`.
- Word roots: Quranic Arabic Corpus v0.4 by Kais Dukes, https://corpus.quran.com, through https://github.com/mustafa0x/quran-morphology, GNU GPL.
- Dictionaries: classical texts digitized by المكتبة الشاملة and OpenITI (https://github.com/OpenITI, CC BY-NC-SA 4.0, not for commercial use), matched to roots by https://github.com/hsnsalhi/roots.
- Page starts: https://www.npmjs.com/package/quran-meta
- Meanings of the ayat: https://quranenc.com, unchanged. Kurdish: Muhammad Salih Bamoki, v1.1.1. Arabic: التفسير الميسر. English: Rowwad Translation Center, v1.0.22.
- Adhkar: Hisn al-Muslim through https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB and https://github.com/asellam/HisnElMuslim (MIT), with missing vowel signs added and ayat from the Tanzil text.
- Books on the Quran, readings, topics and about the surahs (`App/Study`): الموسوعة القرآنية, https://quranpedia.net, dumps of 2026-08-10 and 2026-12-22, packed by surah, page numbers of the print left out.
- Grammar word by word: The Quranic Treebank by NoorBayan (MIT), https://github.com/NoorBayan/Quranic, built on the Quranic Arabic Corpus. Forms of the roots: Quranic Arabic Corpus.
- Tajweed marks: https://github.com/cpfair/quran-tajweed (CC BY 4.0), fitted to the text of the app.
- Hadiths with explanations (`App/Hadith`): https://hadeethenc.com, unchanged, taken on 2026-12-23, in Kurdish, Arabic and English.
- Duas by situation: Hisn al-Muslim. Arabic and Kurdish through https://github.com/Abdulla090/imanikurd (MIT), sources through https://github.com/asellam/HisnElMuslim (MIT), English from https://www.hisnmuslim.com.
- Names of Allah: Kurdish and English meanings from https://github.com/Abdulla090/imanikurd (MIT), Arabic from the page أسماء الله الحسنى of the Arabic Wikipedia, CC BY-SA 4.0, first sentence of each.
- Prayer times of the cities of Kurdistan and Iraq: official tables through https://github.com/Abdulla090/imanikurd (MIT). Where a table was missing or faulty, it was worked out from the one of the nearest large city. Other places are calculated with the method of their country.
- City names: https://github.com/Hamoi1/sajda (MIT)
- Adhan: recited by Aaqib Azeez, uploaded by Atcovi to Wikimedia Commons, CC0.
