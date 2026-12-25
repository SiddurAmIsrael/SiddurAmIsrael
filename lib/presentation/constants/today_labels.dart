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
