# Random Ayah

An iPhone app with Lock Screen and Home Screen widgets. It shows a random ayah in Arabic, with the surah's Arabic name under it, and changes on a timer you choose. It works offline.

## Get the IPA (no Mac needed)

1. Create a GitHub repository and upload everything in this folder, including the hidden `.github` folder.
2. Open **Actions > Build IPA** and wait for it to finish.
3. Download **RandomAyah-unsigned-ipa** and unzip it to get `RandomAyah-unsigned.ipa`.

## Install it

iOS only runs signed apps. Sideloadly or AltStore can sign the IPA with your own Apple ID, using a computer. With a free Apple ID the app must be signed again every 7 days. With a paid Apple Developer account it lasts a year. Keep app extensions when the tool asks, because the widget is one.

## With a Mac

Run `brew install xcodegen && xcodegen generate`, open `RandomAyah.xcodeproj`, choose your team for both targets and press Run.

## Quran text

Tanzil Quran Text (Uthmani, Version 1.1), Copyright (C) 2007-2024 Tanzil Project, https://tanzil.net, CC BY 3.0. The text is unchanged. The full notice is in `TANZIL-LICENSE.txt`.

## Settings

The timer, styles, font and Hijri date are set in the app. Each widget can also have its own style and timer under **Edit Widget**. The app passes its settings to the widgets through an App Group. If your signing tool drops it, the app says so and Edit Widget still works.

The Quran font is Amiri Quran, SIL Open Font License 1.1 (`AMIRI-QURAN-LICENSE.txt`).
