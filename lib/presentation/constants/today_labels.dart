import 'package:siddur_am_israel_chai/domain/entities/no_tachanun_reason.dart';
import 'package:siddur_am_israel_chai/domain/services/today_summary.dart';

/// Hebrew name of each change, as written at the top of a prayer. Always
/// Hebrew, like every other text inside the prayers.
String todayChangeLabel(TodayChange change) => switch (change) {
      TodayChange.noTachanun => 'אין אומרים תחנון',
      TodayChange.yaalehVeyavo => 'יעלה ויבוא',
      TodayChange.alHanisim => 'על הניסים',
      TodayChange.aseretYemeiTeshuva => 'תוספות עשרת ימי תשובה',
      TodayChange.atahChonantanu => 'אתה חוננתנו',
      TodayChange.anenu => 'עננו',
      TodayChange.nachem => 'נחם',
      TodayChange.meeinHameora => 'מעין המאורע',
      TodayChange.avinuMalkeinu => 'אבינו מלכנו',
      TodayChange.selichot => 'סליחות',
      TodayChange.hallel => 'הלל שלם',
      TodayChange.halfHallel => 'חצי הלל',
      TodayChange.lulav => 'נטילת לולב',
      TodayChange.hoshanot => 'הושענות',
      TodayChange.torahReading => 'קריאת התורה',
      TodayChange.megillah => 'מגילת אסתר',
      TodayChange.musaf => 'מוסף',
      TodayChange.barchiNafshi => 'ברכי נפשי',
      TodayChange.ladavid => 'לדוד ה׳ אורי',
      TodayChange.shofar => 'תקיעת שופר',
      TodayChange.vihiNoam => 'ויהי נועם',
      TodayChange.sefiratHaomer => 'ספירת העומר',
    };

/// "אין אומרים תחנון (ראש חודש)". With [isEve] the reason is that of tomorrow.
String noTachanunLabel(NoTachanunReason? reason, {required bool isEve}) {
  final label = todayChangeLabel(TodayChange.noTachanun);
  if (reason == null) return label;
  return '$label (${isEve ? 'ערב ' : ''}${_reasonLabel(reason)})';
}

String _reasonLabel(NoTachanunReason reason) => switch (reason) {
      NoTachanunReason.erevShabbat => 'ערב שבת',
      NoTachanunReason.roshChodesh => 'ראש חודש',
      NoTachanunReason.chanukah => 'חנוכה',
      NoTachanunReason.tuBishvat => 'ט״ו בשבט',
      NoTachanunReason.purim => 'פורים',
      NoTachanunReason.shushanPurim => 'שושן פורים',
      NoTachanunReason.purimKatan => 'פורים קטן',
      NoTachanunReason.shushanPurimKatan => 'שושן פורים קטן',
      NoTachanunReason.nisan => 'חודש ניסן',
      NoTachanunReason.pesachSheni => 'פסח שני',
      NoTachanunReason.lagBaomer => 'ל״ג בעומר',
      NoTachanunReason.sivan => 'א׳ עד י״ב בסיוון',
      NoTachanunReason.tishaBeav => 'תשעה באב',
      NoTachanunReason.tuBeav => 'ט״ו באב',
      NoTachanunReason.erevRoshHashanah => 'ערב ראש השנה',
      NoTachanunReason.roshHashanah => 'ראש השנה',
      NoTachanunReason.erevYomKippur => 'ערב יום כיפור',
      NoTachanunReason.yomKippur => 'יום כיפור',
      NoTachanunReason.afterYomKippur => 'בין יום כיפור לסוכות',
      NoTachanunReason.endOfTishrei => 'עד סוף חודש תשרי',
      NoTachanunReason.cholHamoed => 'חול המועד',
      NoTachanunReason.yomTov => 'יום טוב',
      NoTachanunReason.isruChag => 'אסרו חג',
    };
