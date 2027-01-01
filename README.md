# סידור עם ישראל · Siddur Am Israel

[![CI](https://github.com/SiddurAmIsrael/SiddurAmIsrael/actions/workflows/ci.yml/badge.svg)](https://github.com/SiddurAmIsrael/SiddurAmIsrael/actions/workflows/ci.yml)

An offline Orthodox siddur for iPhone and Android, built with Flutter. It opens on the
prayer of the hour and assembles its text for the day: the nusach, the date, the place and
the person praying. All texts ship inside the app; nothing is collected or sent.

- [Features](#features)
- [Getting started](#getting-started)
- [How a prayer is built](#how-a-prayer-is-built)
- [Project structure](#project-structure)
- [Adding or changing a text](#adding-or-changing-a-text)
- [Tests](#tests)
- [Releasing](#releasing)
- [Halachic standard](#halachic-standard)
- [Limitations](#limitations)
- [Text sources and credits](#text-sources-and-credits)

## Features

**Prayers**
- Weekday Shacharit, Mincha and Maariv in four nusachim: Ashkenaz, Sfard, Edot HaMizrach, Chabad.
- Rosh Chodesh, Chol HaMoed, Chanukah, Purim, fast days, Sefirat HaOmer, Hoshanot and
  weekday Torah readings are added on their dates.
- Names of the sick, kept on the device, can be added to the blessing of healing.
- A line at the top names what is different today, and those parts are coloured in the text.
- Sections to jump to, adjustable text size, optional automatic scrolling, and an offer to
  continue from where you stopped.
- What is said only in the reader's repetition (Kedushah, Modim DeRabbanan, Birkat Kohanim,
  Anenu) is folded in its place inside the Amidah.
- Search by words in the prayers, the blessings and Tehillim, without vowels and in full or
  defective spelling. A passage that is not said today is shown with a note.

**Blessings**
- After eating: Birkat HaMazon (with zimmun, and for Sheva Berachot and Brit Milah), Me'ein Shalosh, Borei Nefashot.
- Night: bedtime Shema, Tikkun Chatzot with the parts said on that night, Kiddush Levana.
- Shabbat: separating challah, candle lighting, Friday night (Shalom Aleichem, Eshet Chayil,
  blessing the children, Kiddush), day Kiddush, Havdalah.
- Yom Tov: Eruv Tavshilin, night Kiddush (with Rosh Hashanah and Motzaei Shabbat), day
  Kiddush, Leshev BaSukkah.
- Pirkei Avot, with the chapter of the week from Pesach to Shavuot or to Rosh Hashanah, by custom.
- Occasions: Tefilat HaDerech, lightning and thunder, HaGomel, Sheva Berachot, Brit Milah.
- Through the year: Chanukah candles, the blessing on the trees, the search for chametz and its removal,
  Megillat Eicha, and the Kinot of the night and day of Tisha B'Av.

**Tehillim**
- The whole book, by day of the month, by day of the week or by chapter.
- Tikkun HaKlali, the prayers before and after, and Tehillim by name (for the sick or in
  memory).
- A bookmark, and a record of the chapters read until the book is finished.

**Times and tools**
- Candle lighting and the end of Shabbat by the custom of your place.
- The day's zmanim, a Hebrew calendar, and a compass towards Har HaBayit.
- Reminders for Shema, Mincha, candle lighting, Sefirat HaOmer and Kiddush Levana. All are
  off by default, and none is sent on Shabbat or Yom Tov.
- Widgets: the next zman, Shabbat and Yom Tov, and today in the calendar on the iPhone home
  screen; the next zman on the lock screen (iOS 16). Android has the next zman only.
- Yahrzeits: the Hebrew date in every year, with leap years by custom, a reminder the evening
  before, and Tehillim by name. The names stay on the device.
- iPhone and iPad: on an iPad the menu is at the side, prayers keep a comfortable line length, and
  the calendar shows the day beside its month.
- The prayers can be set as in a printed siddur: headings between rules, large opening words, and a
  double frame on an iPad.
- Thirteen colour sets, light and dark appearance, a screen that stays on, and an interface in Hebrew, English,
  Russian, French and Spanish. Prayer texts are always Hebrew.

## Website

[sidduramisrael.com](https://sidduramisrael.com) is built from `site/`: a home page, support and the
privacy policy in the app's five languages. The texts are in `site/content.mjs`. It needs Node only.

```
node site/build.mjs                     # writes site/dist
node --test site/site.test.mjs
npx wrangler deploy -c site/wrangler.jsonc
```

## Getting started

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 (the version used
for releases). iOS builds also need Xcode; the minimum versions are iOS 15 and Android 7
(API 24).

```bash
git clone https://github.com/SiddurAmIsrael/SiddurAmIsrael.git
cd SiddurAmIsrael
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

`build_runner` writes the `*.freezed.dart` and `*.g.dart` files. They are not in Git: run it
after cloning and whenever a class in `lib/domain/entities/` changes.

In debug builds the 🛠 button sets another date and time, with presets for the special days.

## How a prayer is built

```
date, place, settings
        │
        ▼
HalachicCalendarService      → flags, such as rosh_chodesh or skip_tachanun
        │
        ▼
UserContext                  → nusach + flags + day of Omer / Chanukah / Sukkot …
        │
        ▼
PrayerAssembler              → reads a template and keeps what matches the flags
        │
        ▼
List<AssembledSegment>       → shown by PrayerScreen
```

The code follows Clean Architecture. `domain` holds all halachic rules in plain Dart,
`data` reads assets, settings and device services behind interfaces from `domain`, and
`presentation` holds Flutter widgets and Riverpod providers, without rules of its own.

Every flag is a constant in `lib/domain/entities/day_flags.dart`. The same names are used in
the JSON files.

## Project structure

```
assets/
  prayers/_manifest.json    segment id → file, per nusach
  prayers/templates/        the order of each prayer
  prayers/…                 the texts, by prayer and nusach
  tehillim/                 the book of Tehillim
lib/
  core/                     Hebrew date, formatting, list of cities
  data/                     datasources (assets, settings, device) and repositories
  domain/
    entities/               models
    repositories/           interfaces implemented in data
    services/               calendar, assembler, zmanim, reminders, Tehillim selections
  presentation/
    pages/                  prayers, berachot, tehillim, calendar, compass, settings
    providers/              Riverpod providers
    constants/ i18n/        Hebrew labels and interface translations
    theme/ widgets/
ios/ZmanimWidget/           the iOS widgets
ci/  codemagic.yaml         release builds
docs/                       store guides, store texts, privacy policy
scripts/  tools/            one-off scripts that produced parts of the texts
test/
```

## Adding or changing a text

1. Write the segment under `assets/prayers/…`:

   ```json
   {
     "id": "example",
     "sections": [
       {
         "text": ["שורה ראשונה,", "שורה שנייה:"],
         "condition_flags": ["rosh_chodesh"],
         "exclude_flags": []
       }
     ]
   }
   ```

   Text longer than about 80 characters is written as an array, split at natural pauses; the
   lines are joined with a space. Sections are joined with a line break.
2. Register it in `_manifest.json`, under a nusach or under `common`. The nusach entry is
   looked up first.
3. Add it to a template in `assets/prayers/templates/`:

   | Field | Meaning |
   |---|---|
   | `segment_id` | A text to show |
   | `sub_template_id` | Another template to insert here |
   | `condition_flags` | All must be active |
   | `exclude_flags` | None may be active |
   | `allowed_nusach` | Limits the entry to these nusachim |
   | `optional` | Shown closed, to open with a tap |

4. Add its Hebrew label to `lib/presentation/constants/segment_labels.dart`; an empty string
   means no heading.
5. List a new folder in `pubspec.yaml`, then run the tests. `asset_integrity_test.dart`
   checks that every id, file and label exists.

Markup inside a text: `<b>` bold, `<label>` section name, `<rubric>` instruction. The
assembler itself adds `<today>` around words said only because of the date.

## Tests

```bash
flutter analyze
flutter test
```

The zmanim tests expect the machine to be set to Israel time; elsewhere run
`TZ=Asia/Jerusalem flutter test`. Set `DESIGN_SHOTS` to a folder to have the screen tests
save a picture of each screen there.

## Releasing

Builds run on [Codemagic](https://codemagic.io) from `codemagic.yaml`. Raise `version` in
`pubspec.yaml` first; the build number is assigned by Codemagic.

| Workflow | Result |
|---|---|
| `ios-testflight` | TestFlight only, for trying a branch |
| `ios-app-store` | Submits for review and **releases automatically** once approved |
| `android-google-play` | A signed `.aab` to upload to the Play Console |

Guides: [App Store](docs/IOS_APP_STORE.md) · [Google Play](docs/ANDROID_PLAY_STORE.md) ·
[store texts](docs/app-store-listing.md) ·
[privacy policy](https://sidduramisrael.com/en/privacy/)

## Halachic standard

The siddur follows mainstream Orthodox practice only; other liturgical changes are not
accepted in texts, code or tests. A text that differs between men and women needs a source
in the poskim. See [CLAUDE.md](CLAUDE.md) for the full contribution rules.

Zmanim follow the Gra for Shema and prayer. Nightfall is shown 18 minutes after sunset in
Israel and at 7.083° elsewhere. Shabbat ends at 8.5°; a custom of fixed minutes can be chosen,
but outside Israel it never comes before 8.5°. Candles are lit 40 minutes before sunset in
Jerusalem and 20 elsewhere. Times are on the clock of the chosen city, whatever that of the phone.

A rating is asked for with the system's own window, at most once a year and twice in all, only in the
calendar and never around prayer, on Shabbat, Yom Tov or a fast (see `RatingPolicy`).

## Limitations

- The prayers of Shabbat and Yom Tov are not included.
- On Tisha B'Av the shortened Shacharit is not shown. The Kinot are under Blessings, not inside the prayer.
- When 15 Adar is a Shabbat, the Megillah of Jerusalem on Friday is not shown (next in 5805).
- With GPS, being in Eretz Yisrael is decided by a rectangle that also covers nearby areas
  across the borders. Choosing a city is exact.
- Reminders and the widget are planned ahead for a few weeks, so the app has to be opened
  from time to time.

## Text sources and credits

Comments and corrections: [admin@sidduramisrael.com](mailto:admin@sidduramisrael.com).

- Pirkei Avot: the *Shaliehsaboo* siddur of Edot HaMizrach, CC0, from Sefaria, compared with
  *Siddur Sefard* there.
- Kinot: Hebrew [Wikisource](https://he.wikisource.org), CC BY-SA 4.0: the order of Ashkenaz (also for Sfard and
  Chabad), compared with the copy on Sefaria, and the order of Edot HaMizrach. Edited. Eicha and the readings
  of Tisha B'Av: *Miqra according to the Masorah*, CC BY-SA.
- Brit Milah, Chanukah, the search for chametz and the blessing on the trees: for Ashkenaz the *Metsudah
  Siddur*, CC BY; for Sfard *Siddur Sefard* (Torat Emet), CC BY-NC; for Edot HaMizrach the *Shaliehsaboo*
  siddur, CC0; for Chabad, and for the search for chametz in Edot HaMizrach, Hebrew Wikisource, CC BY-SA. Edited.
- Tehillim: the source and licence are shown at the bottom of the Tehillim screen.
- Candle lighting, Friday night, Kiddush, Eruv Tavshilin, Havdalah, bedtime Shema, Kiddush Levana and the
  blessings for occasions: based on the
  *Metsudah Siddur* (1981) and other siddurim digitised by [Sefaria](https://www.sefaria.org),
  CC BY. Vocalisation and layout were edited.
- Weekday prayers were checked, and in many places corrected, against siddurim of each nusach
  from Sefaria: the *Metsudah Siddur* (1981), CC BY, for Ashkenaz and Sfard, and the
  *Shaliehsaboo Edition*, CC0, for Edot HaMizrach.
- Prayers before and after Tehillim, and the order of Tikkun Chatzot in Ashkenaz and Sfard: based on Hebrew
  [Wikisource](https://he.wikisource.org), CC BY-SA 4.0. Edited.
- Nusach Chabad: the *Weekday Siddur Chabad* of Hebrew Wikisource, CC BY-SA 4.0, by way of
  Sefaria, compared with the transcription there of *Siddur Torah Or* (Schulzinger Bros.,
  1940). Edited. Kiddush, Havdalah, candle lighting, HaGomel and Hoshanot were compared
  with *Siddur Torah Or*. The Selichot of the fasts, Hoshana Rabbah with the beating of the aravah, and
  Tikkun Chatzot were compared with, and corrected by, a scan of the same edition; the base text of the piyutim
  is *Siddur Sefard* (Torat Emet), CC BY-NC. Where the Selichot stand in the prayer: the *Day-to-Day Halachic
  Guide* of the Badatz of Crown Heights.
- Selichot of the Fast of Gedaliah: Hebrew Wikisource, CC BY-SA, by way of Sefaria: the rite of Lita for
  Ashkenaz and Chabad, that of Polin for Sfard. Edited.
- Fonts: Assistant, Noto Serif Hebrew, Frank Ruhl Libre, David Libre, Cardo, Noto Sans Hebrew, Alef and
  Noto Rashi Hebrew, under the SIL Open Font License (texts in `assets/fonts/`). The prayer fonts were changed: two marks
  under one letter stand side by side (`tools/fonts/marks_side_by_side.py`). Menu icons: see
  [the licence](assets/fonts/NavIcons-LICENSE.txt).

The original code was developed by **Refael Gamliel** (רפאל גמליאל) —
[LinkedIn](https://www.linkedin.com/in/refael-gamliel) ·
[refaelgamliel@gmail.com](mailto:refaelgamliel@gmail.com).
