import 'package:freezed_annotation/freezed_annotation.dart';

part 'day_flags.freezed.dart';

/// The computed set of Halachic flags for a specific day + nusach combination.
/// Produced by [ICalendarFlagProvider] and merged into [UserContext.activeFlags].
@freezed
abstract class DayFlags with _$DayFlags {
  const DayFlags._();

  const factory DayFlags({
    @Default([]) List<String> flags,
    // 1..49 during Sefirat HaOmer (16 Nisan through 5 Sivan). Null otherwise.
    // When set, the [DayFlag.omerPeriod] flag is also added to [flags].
    int? omerDay,
    // 1..7 during the 7 days of Sukkot (15–21 Tishrei).
    // 1 = Yom Tov (first day), 2..6 = Chol HaMoed, 7 = Hoshana Raba.
    // Used to resolve the daily korban in Musaf and other day-specific
    // content (Hoshanot, Daily Torah Reading, Gr"a Shir Shel Yom). Null
    // outside Sukkot.
    int? sukkotDay,
    // 1..7 (EY) / 1..8 (chu"l) during Pesach (15-21 or -22 Nisan).
    // 1 = YT1, 7 = YT7 (last YT in EY), 8 = Acharon shel Pesach (chu"l).
    // Used by Gr"a Shir Shel Yom mapping. Null outside Pesach.
    int? pesachDay,
    // 1..8 during Chanukah. Used by KriahPostProcessor for the RC Tevet
    // composite reading (oleh 4 reads Chanukah day-N) and for direct
    // per-day Chanukah Torah reading dispatch. Null outside Chanukah.
    int? chanukahDay,
    // Day-of-week (Mon=1 … Sun=7) of YT1 of the current chag (Pesach or
    // Sukkot). Used together with [pesachDay] / [sukkotDay] by the Gr"a
    // SSY post-processor. Null outside Pesach/Sukkot.
    int? chagYt1Weekday,
    // Slug of the upcoming Shabbat's parashah, with combined parshiot
    // collapsed to the FIRST single (Tazria-Metzora → tazria). Used by
    // the Mon/Thu Torah-reading post-processor. Null on Shabbat or when
    // kosher_dart's getParshah() returns NONE (special Shabbatot, etc.).
    String? upcomingParshah,
  }) = _DayFlags;

  // ── Convenience getters ────────────────────────────────────────────────────

  bool get isShabbat => flags.contains(DayFlag.shabbat);
  bool get isRoshChodesh => flags.contains(DayFlag.roshChodesh);
  bool get isChanukah => flags.contains(DayFlag.chanukah);
  bool get isPurim => flags.contains(DayFlag.purim);
  bool get isFastDay => flags.contains(DayFlag.fastDay);
  bool get isAsaretYemeiTeshuva => flags.contains(DayFlag.asaretYemeiTeshuva);

  bool get isElul => flags.contains(DayFlag.elul);
  bool get isLadavidSeason => flags.contains(DayFlag.ladavid_season);
  bool get isErevShabbat => flags.contains(DayFlag.erevShabbat);

  bool get skipTachanun => flags.contains(DayFlag.skipTachanun);
  bool get skipTachanunMincha => flags.contains(DayFlag.skipTachanunMincha);
  bool get skipLamenatzeach => flags.contains(DayFlag.skipLamenatzeach);
  bool get sayAvinu => flags.contains(DayFlag.avinoMalkeinu);
  bool get sayYaalehVeyavo => flags.contains(DayFlag.yaalehVeyavo);
  bool get sayAlHaNisim => flags.contains(DayFlag.alHaNisim);

  DayFlags operator +(DayFlags other) => DayFlags(
        flags: {...flags, ...other.flags}.toList(),
        omerDay: other.omerDay ?? omerDay,
        sukkotDay: other.sukkotDay ?? sukkotDay,
        pesachDay: other.pesachDay ?? pesachDay,
        chanukahDay: other.chanukahDay ?? chanukahDay,
        chagYt1Weekday: other.chagYt1Weekday ?? chagYt1Weekday,
        upcomingParshah: other.upcomingParshah ?? upcomingParshah,
      );
}

/// Canonical flag string constants — single source of truth.
/// Use these instead of raw strings to avoid typos.
abstract final class DayFlag {
  // ── Day identification ────────────────────────────────────────────────────
  static const shabbat = 'shabbat';
  static const roshChodesh = 'rosh_chodesh';
  static const chanukah = 'chanukah';
  static const purim = 'purim';
  static const shushanPurim = 'shushan_purim';
  static const purimKatan = 'purim_katan';
  static const shushanPurimKatan = 'shushan_purim_katan';
  // purimSecondDay: user celebrates BOTH 14 and 15 Adar and today is the
  // 15th (Shushan Purim). On this day A/S read megillah without blessings;
  // EM does not say Al HaNisim.
  static const purimSecondDay = 'purim_second_day';
  static const tuBishvat = 'tu_bishvat';
  static const pesachSheni = 'pesach_sheni';
  static const erevPesachSheni = 'erev_pesach_sheni';
  static const lagBaomer = 'lag_baomer';
  static const tuBav = 'tu_bav';
  static const erevRoshHashanah = 'erev_rosh_hashanah';
  static const roshHashanah = 'rosh_hashanah';
  static const asaretYemeiTeshuva = 'aseret_yemei_teshuva';
  static const erevYomKippur = 'erev_yom_kippur';
  static const yomKippur = 'yom_kippur';
  // The day immediately after Yom Kippur (11 Tishrei). Used by EM SSY to
  // append a special mizmor (Tehillim 85) after the daily Shir Shel Yom.
  static const dayAfterYomKippur = 'day_after_yom_kippur';
  static const sukkot = 'sukkot';
  static const hoshanahRaba = 'hoshana_raba';
  static const sheminiAtzeret = 'shemini_atzeret';
  static const simchatTorah = 'simchat_torah';
  static const cholHamoedPesach = 'chol_hamoed_pesach';
  static const cholHamoedSukkot = 'chol_hamoed_sukkot';
  static const isruChag = 'isru_chag';
  static const pesach = 'pesach';
  static const erevPesach = 'erev_pesach';
  static const shavuot = 'shavuot';
  static const erevShavuot = 'erev_shavuot';
  static const fastDay = 'fast_day';
  static const mondayThursday = 'monday_thursday';

  // ── Tachanun ──────────────────────────────────────────────────────────────
  // skip_tachanun     → both Shacharit AND Mincha skip
  // skip_tachanun_mincha → only Mincha skips (Shacharit still says it)
  // Note: Mincha on 28 Elul and 13 Iyar gets NO skip flag (explicit Halachic exception)
  static const skipTachanun = 'skip_tachanun';
  // The blessing of healing: names of the sick, and the reader's own recovery.
  static const prayForSick = 'pray_for_sick';
  static const prayForRecovery = 'pray_for_recovery';
  // The Amidah is repeated by the reader (Shacharit, Mincha and Musaf). With a
  // minyan, what is said only in the repetition stands in its place inside it.
  static const chazaratHashatz = 'chazarat_hashatz';
  // Tikkun Chatzot, set by TikkunChatzot for the night.
  static const tikkunRachel = 'tikkun_rachel';
  static const tikkunLeah = 'tikkun_leah';
  static const tikkunVidui = 'tikkun_vidui';
  static const tikkunNone = 'tikkun_none';
  static const skipTachanunMincha = 'skip_tachanun_mincha';
  // Beside a NoTachanunReason: the reason is that of the next day.
  static const noTachanunEve = 'no_tachanun_eve';

  // ── Lamenatzeach ─────────────────────────────────────────────────────────
  static const skipLamenatzeach = 'skip_lamenatzeach';

  // ── Mizmor LeTodah ───────────────────────────────────────────────────────
  static const skipMizmorLetodah = 'skip_mizmor_letodah';

  // ── Tefillin on Chol HaMoed ───────────────────────────────────────────────
  static const skipTefillin = 'skip_tefillin';
  static const tefillinOptionalAccordion = 'tefillin_optional_accordion';
  // hefsek_tefillin: user makes a hefsek (interruption) between yad and rosh
  // tefillin — relevant for EM's optional second bracha on rosh.
  static const hefsekTefillin = 'hefsek_tefillin';

  // ── Tzitzit / Tallit ──────────────────────────────────────────────────────
  // wears_tallit_gadol: user wears a Tallit Gadol (vs. only the small under-
  // garment). Determines which bracha is recited:
  //   - true  → "להתעטף בציצית" (birkat_tzitzit_gadol)
  //   - false → "על מצות ציצית" (birkat_tzitzit_katan)
  static const wearsTallitGadol = 'wears_tallit_gadol';

  // ── Aseret Yemei Teshuva text changes ────────────────────────────────────
  static const hamelech_hakadosh = 'hamelech_hakadosh';
  static const hamelech_hamishpat = 'hamelech_hamishpat';

  // ── Season / precipitation ────────────────────────────────────────────────
  static const mashivHaruach = 'mashiv_haruach';
  static const talUmatar = 'tal_umatar';

  // ── Seasonal customs ──────────────────────────────────────────────────────
  static const elul = 'elul';                          // Elul month (shofar blowing period, excl. Erev RH)
  static const ladavid_season = 'ladavid_season';       // Elul through Yom Kippur (ladavid / psalm 27)
  static const erevShabbat = 'erev_shabbat';            // Friday (for Avinu Malkeinu exclusion at Mincha)

  // ── Specific fast days ────────────────────────────────────────────────────
  // Individual flags for the four "public" minor fasts. Used to gate the
  // day-specific selichot inserted into the morning prayer. `fast_day` is
  // still emitted as a union flag covering all minor fasts + Tisha B'Av +
  // Yom Kippur — keep using it for things that apply to ALL fasts (like
  // Anenu). The flags below fire ONLY on their specific day.
  static const fast10Tevet = 'fast_10_tevet';
  static const fastEsther = 'fast_esther';
  static const fast17Tammuz = 'fast_17_tammuz';
  static const fastGedalia = 'fast_gedalia';

  // BaHaB (בה"ב) — Mon-Thu-Mon penitential days observed in some communities
  // starting the SECOND Monday of Cheshvan (post-Sukkot) and SECOND Monday
  // of Iyar (post-Pesach). Three flags fire — one per day in each series.
  // Ashk has a single combined selichot text gated by any-of; Sfard has
  // three separate texts. EM does NOT observe BaHaB in-prayer.
  static const bahabSheniKama = 'bahab_sheni_kama';   // first Mon of series
  static const bahabChamishi = 'bahab_chamishi';      // following Thu
  static const bahabSheniBatra = 'bahab_sheni_batra'; // following Mon
  static const bahabDay = 'bahab_day';                // union of the three

  static const tishaBaav = 'tisha_beav';
  // tisha_beav_mincha: injected by the Mincha provider when today is Tisha B'Av.
  // Triggers Nachem insertion in amidah_yerushalayim (and EM's TB'A-specific
  // chatima). Not a calendar-derived day flag — set only when the caller knows
  // the current prayer is Mincha.
  static const tishaBavMincha = 'tisha_beav_mincha';

  // ── Musaf RC: ולכפרת פשע ────────────────────────────────────────────────────
  // Set in a leap year during Cheshvan–Nisan (months 8, 9, 10, 11, 12, 13, 1).
  // Gates the "ולכפרת פשע" phrase in the Rosh Chodesh Musaf amidah.
  static const leapKeferatPashay = 'leap_keferat_pashay';

  // ── Injected segments ─────────────────────────────────────────────────────
  static const avinoMalkeinu = 'avinu_malkeinu';
  static const yaalehVeyavo = 'yaaleh_veyavo';
  static const alHaNisim = 'al_hanisim';
  static const zochrenu = 'zochrenu';
  static const miChamochaAyt = 'mi_chamocha_ayt';
  static const uchtov = 'uchtov';
  static const bseferChaim = 'bsefer_chaim';

  // ── Day of week (for shir_shel_yom and similar day-specific content) ────
  static const daySunday = 'day_sunday';
  static const dayMonday = 'day_monday';
  static const dayTuesday = 'day_tuesday';
  static const dayWednesday = 'day_wednesday';
  static const dayThursday = 'day_thursday';
  static const dayFriday = 'day_friday';
  static const dayShabbat = 'day_shabbat';

  // ── Gender (mirrors UserContext, re-emitted as flags) ────────────────────
  static const genderMale = 'gender_male';
  static const genderFemale = 'gender_female';

  // ── Israel ────────────────────────────────────────────────────────────────
  static const inIsrael = 'in_israel';
  static const notInIsrael = 'not_in_israel';

  // ── Kriat HaTorah ────────────────────────────────────────────────────────
  // kriat_hatorah: Torah is read in this prayer (Monday/Thursday, Rosh
  // Chodesh, public fast days, Chanukah, Purim, Chol HaMoed — plus
  // Shabbat / Yom Tov when the siddur covers them).
  static const kriatHatorah = 'kriat_hatorah';
  // kriat_hatorah_mon_thu: regular Monday/Thursday weekly-parashah reading.
  // Set when the day is Mon or Thu AND no overriding special reading
  // (RC/Chanukah/Purim/CHM/fast) applies. The KriahPostProcessor uses
  // [DayFlags.upcomingParshah] to pick the right parashah's text.
  static const kriatHatorahMonThu = 'kriat_hatorah_mon_thu';
  // kriat_hatorah_rc: standalone Rosh Chodesh reading (Bamidbar 28).
  // Set on RC days that are NOT also Chanukah — RC Tevet during Chanukah
  // gets a composite reading handled separately in E.8e.
  static const kriatHatorahRc = 'kriat_hatorah_rc';
  // kriat_hatorah_chanukah: Chanukah Torah reading (day-specific via the
  // chanukah_day_<N> flag). Excluded on RC Tevet (composite reading).
  static const kriatHatorahChanukah = 'kriat_hatorah_chanukah';
  // kriat_hatorah_purim: Purim Torah reading (Shemot 17:8-16 — וַיָּבֹא
  // עֲמָלֵק). Fires on Purim 14 (or 15 in walled cities, depending on
  // PurimDate). Does NOT fire on Shushan Purim Katan / Purim Katan.
  static const kriatHatorahPurim = 'kriat_hatorah_purim';
  // rc_tevet: Rosh Chodesh Tevet — always falls during Chanukah.
  // Triggers a composite reading: RC olim 1-3, Chanukah day-N oleh 4.
  static const rcTevet = 'rc_tevet';

  // ── Chanukah day-of-chag boolean flags ───────────────────────────────────
  // One flag per day of Chanukah (1..8). Exactly one fires on Chanukah.
  static const chanukahDay1 = 'chanukah_day_1';
  static const chanukahDay2 = 'chanukah_day_2';
  static const chanukahDay3 = 'chanukah_day_3';
  static const chanukahDay4 = 'chanukah_day_4';
  static const chanukahDay5 = 'chanukah_day_5';
  static const chanukahDay6 = 'chanukah_day_6';
  static const chanukahDay7 = 'chanukah_day_7';
  static const chanukahDay8 = 'chanukah_day_8';

  // ── Sefirat HaOmer ────────────────────────────────────────────────────────
  // omer_period: today is one of the 49 counting days (16 Nisan – 5 Sivan).
  // The actual day number (1..49) lives on [DayFlags.omerDay] and
  // [UserContext.omerDay], not as a flag.
  static const omerPeriod = 'omer_period';

  // ── Hallel ────────────────────────────────────────────────────────────────
  // full_hallel: complete (shalem) Hallel — Sukkot (all 7 days), Shemini
  //   Atzeret + Simchat Torah, first day(s) of Pesach, Shavuot, Chanukah
  //   (all 8 days).
  // half_hallel: half Hallel — Rosh Chodesh (not RH), Chol HaMoed Pesach,
  //   last day(s) of Pesach.
  static const fullHallel = 'full_hallel';
  static const halfHallel = 'half_hallel';
  // hallel_with_musaf: Hallel (full or half) IS recited AND today is a
  // Musaf day. Triggers the post-Hallel Kaddish Titkabal sequence and,
  // for Sfard, the Shir Shel Yom (+ Barchi Nafshi on RC) + Kaddish Yatom
  // block that comes between Hallel and Kriat HaTorah on RC / Chol HaMoed.
  // On Chanukah (Hallel without Musaf) and Shabbat (Musaf without Hallel)
  // this flag is NOT set, leaving the regular flow intact.
  static const hallelWithMusaf = 'hallel_with_musaf';

  // ── Musaf ────────────────────────────────────────────────────────────────
  // musaf_day: a day on which Musaf is recited — Rosh Chodesh, Chol HaMoed,
  // Yom Tov, Shabbat. Affects sequencing after Hallel (Kaddish Titkabal +
  // Shir Shel Yom for Sfard before Kriat HaTorah) and triggers Brich Shmei
  // in EM Hotzaat Sefer Torah.
  static const musafDay = 'musaf_day';
  // musaf_content: a Musaf day for which the app currently has Musaf
  // content available — Rosh Chodesh, Chol HaMoed Pesach, Chol HaMoed
  // Sukkot. Yom Tov and Shabbat are intentionally excluded from D.12 scope
  // (per user). Gates the pre-Musaf Chatzi Kaddish + musaf sub-template
  // insertion in sof_hatfila, and excludes the standard closing Kaddish
  // Titkabal at end of acharei_amidah (since on Musaf-content days the
  // closing kaddish is recited AFTER Musaf, not before).
  static const musafContent = 'musaf_content';
  // shema_hotzaah: Shabbat, Yom Tov, or Hoshana Raba — days when the Shema
  // declaration is recited during hotzaat sefer Torah.
  static const shemaHotzaah = 'shema_hotzaah';

  // ── Nusach (mirrors UserContext.nusach, re-emitted as flags) ─────────────
  static const nusachAshkenaz = 'nusach_ashkenaz';
  static const nusachSfard = 'nusach_sfard';
  static const nusachEdotMizrach = 'nusach_edot_mizrach';
  static const nusachChabad = 'nusach_chabad';

  // pesach_yt1_thursday: YT1 of Pesach falls on Thursday. In this case
  // Shabbat falls at pesachDay 3 (= 17 Nisan), so CHM Pesach readings
  // shift: day_3 reading is consumed on day_4, day_4 reading on day_5;
  // day_5 ("פסל לך") moves to Shabbat (OOS for us); day_6 reading
  // unchanged. See KriahPostProcessor / template gates.
  static const pesachYt1Thursday = 'pesach_yt1_thursday';

  // ── Pesach day-of-chag boolean flags ─────────────────────────────────────
  // One flag per day of Pesach (1..7 EY = 15..21 Nisan). Day 8 (chu"l) is
  // out of scope. Used to gate per-day CHM Pesach Torah readings.
  static const pesachDay1 = 'pesach_day_1';
  static const pesachDay2 = 'pesach_day_2';
  static const pesachDay3 = 'pesach_day_3';
  static const pesachDay4 = 'pesach_day_4';
  static const pesachDay5 = 'pesach_day_5';
  static const pesachDay6 = 'pesach_day_6';
  static const pesachDay7 = 'pesach_day_7';

  // ── Sukkot day-of-chag boolean flags ─────────────────────────────────────
  // One flag per day of Sukkot (1..7 = 15..21 Tishrei). Exactly one fires
  // on Sukkot proper. Used to gate day-specific Hoshanot segments without
  // needing a post-processor.
  static const sukkotDay1 = 'sukkot_day_1';
  static const sukkotDay2 = 'sukkot_day_2';
  static const sukkotDay3 = 'sukkot_day_3';
  static const sukkotDay4 = 'sukkot_day_4';
  static const sukkotDay5 = 'sukkot_day_5';
  static const sukkotDay6 = 'sukkot_day_6';
  static const sukkotDay7 = 'sukkot_day_7';

  // hoshanot_day: any Sukkot day 2..7 (CHM + Hoshana Rabba), excluding
  // Shabbat. Gates the Hoshanot block inserted after Hallel. Day 1
  // (Yom Tov) is intentionally excluded — out of scope.
  static const hoshanotDay = 'hoshanot_day';

  // ── Gra Shir Shel Yom ────────────────────────────────────────────────────
  // Set on Chol HaMoed Pesach + Chol HaMoed Sukkot (incl. Hoshana Raba).
  // Gates an optional `shir_shel_yom_gra` segment in sof_hatfila for Ashk
  // + Sfard — the GraSsyPostProcessor resolves the right Tehillim chapter
  // from `_gra_ssy_mapping.json` based on (chag, YT1 weekday, day-in-chag).
  static const graSsyDay = 'gra_ssy_day';

  // ── Lulav ────────────────────────────────────────────────────────────────
  // lulav_day: a day on which lulav is taken — Sukkot (incl. CHM + Hoshana
  // Raba), excluding Shabbat. Shemini Atzeret + Simchat Torah are
  // intentionally excluded (no lulav after 7th day). Gates the pre-Hallel
  // Birkat HaLulav + L'shem Yichud insertion in acharei_amidah.
  static const lulavDay = 'lulav_day';

  // ── Minyan ───────────────────────────────────────────────────────────────
  // with_minyan: user is davening with a minyan. Gates devarim shebikdushah:
  // Kaddish (all forms), Chazarat HaShatz (and Kedushah / Birkat Kohanim /
  // Modim deRabbanan inside it), Kriat HaTorah and Barchu, and Yud-Gimel
  // Middot inside Tachanun / Selichot. Default true in UserContext —
  // user toggles off when davening b'yechidut.
  static const withMinyan = 'with_minyan';

  // ── Service identity ─────────────────────────────────────────────────────
  // Injected by the service-specific providers (shacharitProvider etc.) to
  // allow segments to condition on which tefila is being assembled.
  // "כי שם ה' אקרא" is said only at Mincha and Musaf, not Shacharit.
  static const serviceShacharit = 'service_shacharit';
  static const serviceMincha = 'service_mincha';

  // ── Situational (user-toggled) ────────────────────────────────────────────
  // beit_avel: the user is davening in a house of mourning (shiva).
  // Currently not auto-detected — requires explicit user toggle.
  // Used to gate 'ואני זאת בריתי' in ובא לציון and similar passages.
  static const beitAvel = 'beit_avel';

  // ── Motzaei Shabbat ──────────────────────────────────────────────────────
  // Injected by maarivProvider all through the night after Shabbat.
  // Gates: Vihi Noam section.
  static const motzaeiShabbat = 'motzaei_shabbat';

  // Injected by maarivProvider after Shabbat and after Yom Tov.
  // Gates: Atah Chonantanu (in amidah_daat).
  static const atahChonantanu = 'atah_chonantanu';

  // yom_tov_next_week: a Yom Tov from the excluded list falls within the
  // next Mon–Fri after this Motzaei Shabbat (Ashkenaz/Sfard only).
  // When set, the Vihi Noam section is shown as an optional accordion.
  // yom_tov_next_week: a blocking YT falls on a weekday (Mon–Fri) in the
  // upcoming week → Vihi Noam is omitted entirely for Ashkenaz/Sfard.
  static const yomTovNextWeek = 'yom_tov_next_week';
  // yom_tov_next_shabbat: blocking YT falls on the very next Shabbat →
  // Vihi Noam is shown but as an optional accordion for Ashkenaz/Sfard.
  static const yomTovNextShabbat = 'yom_tov_next_shabbat';

  // ── Prayer-role flags (user-toggled) ─────────────────────────────────────
  // ein_kohanim: there are no kohanim present to duchen.
  // When set: ein_kohanim_bracha is said by the reader before the verses.
  static const einKohanim = 'ein_kohanim';

  // no_nesiat_kapayim: by custom the kohanim do not bless on weekdays here, so
  // the reader always says the verses and there is nothing to choose.
  static const noNesiatKapayim = 'no_nesiat_kapayim';

  // ── Birkat HaMazon (meal-context, user-toggled — transient) ───────────────
  // Meal type. regular emits no flag. The three below are injected by the
  // birkatHamazonProvider from the (non-persisted) mealTypeProvider.
  static const mealSeudatMitzvah = 'meal_seudat_mitzvah';
  static const mealShevaBrachot = 'meal_sheva_brachot';
  static const mealBritMilah = 'meal_brit_milah';

  // Zimmun. individual emits no flag. zimmun_active fires for three OR ten.
  static const zimmunActive = 'zimmun_active';
  static const zimmunThree = 'zimmun_three';
  static const zimmunTen = 'zimmun_ten';

  // The seven blessings after the meal: a wedding meal with a zimmun of ten.
  static const shevaKos = 'sheva_kos';

  // birkat_festive_psalm: injected when the pre-bentching psalm is Shir
  // HaMaalot (Ps 126) rather than Al Naharot Bavel (Ps 137) — fires on days
  // with Hallel / Al HaNisim / Shabbat. When absent, Al Naharot Bavel is
  // offered as an optional accordion instead.
  static const birkatFestivePsalm = 'birkat_festive_psalm';

  // migdol_word: on Rosh Chodesh / Chol HaMoed the closing Harachaman reads
  // "מִגְדּוֹל" (Ps 18 ktiv) instead of the everyday "מַגְדִּיל" (II Sam 22).
  static const migdolWord = 'migdol_word';

  // ── Berachah Me'ein Shalosh ───────────────────────────────────────────────
  // Which food type(s) are being blessed (any combination). The recitation
  // order is fixed: mezonot → gefen → perot.
  static const meeinMezonot = 'ms_mezonot';
  static const meeinGefen = 'ms_gefen';
  static const meeinPerot = 'ms_perot';
  // Eretz-Yisrael provenance toggles. When present, the closing reverts to the
  // EY wording (פֵּרוֹתֶיהָ / גַפְנָהּ / מִחְיָתָהּ). Default (absent) = chutz la'aretz.
  // Note: the mezonot EY form exists only in Edot HaMizrach.
  static const meeinMezonotEy = 'ms_mezonot_ey';
  static const meeinGefenEy = 'ms_gefen_ey';
  static const meeinPerotEy = 'ms_perot_ey';
}
