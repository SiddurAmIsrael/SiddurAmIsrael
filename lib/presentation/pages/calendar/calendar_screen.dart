import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/core/utils/time_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/calendar_day.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/day_timeline_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/sun_arc.dart';

const _gregMonthNames = [
  'ינואר',
  'פברואר',
  'מרץ',
  'אפריל',
  'מאי',
  'יוני',
  'יולי',
  'אוגוסט',
  'ספטמבר',
  'אוקטובר',
  'נובמבר',
  'דצמבר',
];

/// The "לוח" tab: a Hebrew-month grid (today highlighted) with the selected
/// day's full info — holidays, Shabbat/Yom Tov candle-lighting + havdalah, and
/// all zmanim — shown below.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(effectiveCityProvider);
    final anchor = ref.watch(calendarAnchorProvider);
    final selected = ref.watch(calendarSelectedDayProvider);
    final now = ref.watch(displayNowProvider);
    final today = calendarToday(city);

    // ── Displayed Hebrew month derived from the anchor date ──
    final anchorJc = JewishCalendar.fromDateTime(anchor)
      ..inIsrael = city.inIsrael;
    final hebMonth = anchorJc.getJewishMonth();
    final hebYear = anchorJc.getJewishYear();
    final dayOfMonth = anchorJc.getJewishDayOfMonth();
    final daysInMonth = HebrewDate.daysInMonth(hebMonth, hebYear);
    final firstGreg = DateTime(
      anchor.year,
      anchor.month,
      anchor.day,
      12,
    ).subtract(Duration(days: dayOfMonth - 1));
    final lead = firstGreg.weekday % 7; // Sun(7)->0 … Sat(6)->6

    final monthLabel =
        '${HebrewFormatter.monthName(hebMonth)} ${HebrewFormatter.formatHebrewYear(hebYear)}';

    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= daysInMonth; d++)
        _buildDayCell(
          context,
          ref,
          firstGreg.add(Duration(days: d - 1)),
          d,
          city.inIsrael,
          today,
          selected,
        ),
    ];

    final info = ref.watch(calendarDayProvider(selected));
    // The day beside its month, where there is room for both.
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SingleChildScrollView(
          padding: pageInsets(
            context,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            width: isWide ? widePage : 600,
          ),
          child: Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: isWide
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.stretch,
            children: [
              _part(isWide, [
              _monthNav(
                context,
                ref,
                monthLabel,
                firstGreg,
                daysInMonth,
                anchor,
              ),
              const SizedBox(height: 8),
              _weekdayHeader(context),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
                children: cells,
              ),
              const SizedBox(height: 10),
              _legend(context),
              ]),
              SizedBox(width: isWide ? 48 : 0, height: isWide ? 0 : 20),
              _part(isWide, [
              SunArc(
                sun: ref.watch(sunTimesProvider(selected)),
                now: _sameDay(selected, now) ? now : null,
                strings: ref.watch(appStringsProvider),
              ),
              const SizedBox(height: 20),
              _dayInfo(
                context,
                info,
                city.differsFromPhone(now)
                    ? '${city.name}, לפי השעון שם'
                    : city.name,
                ref.watch(yahrzeitsOnProvider(selected)),
              ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ── Month navigation row ──────────────────────────────────────────────────
  Widget _part(bool isWide, List<Widget> children) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    return isWide ? Expanded(child: column) : column;
  }

  // Fixed physical layout regardless of UI direction: the ‹ button on the
  // left always goes to the previous month, the › button on the right always
  // goes to the next month (universal calendar convention; in RTL a logical
  // Row would invert the sides and feel backwards).
  Widget _monthNav(
    BuildContext context,
    WidgetRef ref,
    String label,
    DateTime firstGreg,
    int daysInMonth,
    DateTime anchor,
  ) {
    void go(DateTime to) =>
        ref.read(calendarAnchorProvider.notifier).state = to;
    final lastGreg = firstGreg.add(Duration(days: daysInMonth - 1));

    Widget arrow(IconData icon, String tooltip, DateTime to) =>
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: context.colors.surface,
            foregroundColor: context.colors.primary,
            minimumSize: const Size(48, 48),
          ),
          icon: Icon(icon),
          tooltip: tooltip,
          onPressed: () => go(to),
        );

    // Laid out like the grid, right-to-left in every language: the past is on
    // the right. Both icons mirror with it.
    return Row(
      children: [
        arrow(
          Icons.chevron_left,
          'החודש הקודם',
          firstGreg.subtract(const Duration(days: 1)),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _pickMonthYear(context, ref, anchor),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  Row(
                    textDirection: TextDirection.rtl,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            color: context.colors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 26,
                            height: 1.2,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: context.colors.primary,
                      ),
                    ],
                  ),
                  Text(
                    _gregorianSpan(firstGreg, lastGreg),
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: context.colors.textSecondary,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        arrow(
          Icons.chevron_right,
          'החודש הבא',
          firstGreg.add(Duration(days: daysInMonth)),
        ),
      ],
    );
  }

  /// The civil months a Hebrew month covers, e.g. "דצמבר 2026 – ינואר 2027".
  static String _gregorianSpan(DateTime first, DateTime last) {
    String name(DateTime d) => '${_gregMonthNames[d.month - 1]} ${d.year}';
    return first.month == last.month
        ? name(first)
        : '${name(first)} – ${name(last)}';
  }

  Future<void> _pickMonthYear(
    BuildContext context,
    WidgetRef ref,
    DateTime current,
  ) async {
    var month = current.month;
    var year = current.year;
    final nowYear = DateTime.now().year;
    final years = [for (var y = nowYear - 10; y <= nowYear + 10; y++) y];

    final result = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('מעבר לחודש', textAlign: TextAlign.center),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: DropdownButton<int>(
                  value: month,
                  isExpanded: true,
                  items: [
                    for (var m = 1; m <= 12; m++)
                      DropdownMenuItem(
                        value: m,
                        child: Text(_gregMonthNames[m - 1]),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => month = v ?? month),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButton<int>(
                  value: year,
                  isExpanded: true,
                  items: [
                    for (final y in years)
                      DropdownMenuItem(value: y, child: Text('$y')),
                  ],
                  onChanged: (v) => setLocal(() => year = v ?? year),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ביטול'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(ctx, DateTime(year, month, 15, 12)),
              child: const Text('אישור'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      ref.read(calendarAnchorProvider.notifier).state = result;
    }
  }

  Widget _weekdayHeader(BuildContext context) {
    const labels = ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'ש׳'];
    return Row(
      children: [
        for (final l in labels)
          Expanded(
            child: Center(
              child: Text(
                l,
                style: TextStyle(
                  color: context.colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    WidgetRef ref,
    DateTime greg,
    int hebDay,
    bool inIsrael,
    DateTime today,
    DateTime selected,
  ) {
    final jc = JewishCalendar.fromDateTime(greg)..inIsrael = inIsrael;
    final isShabbat = greg.weekday == DateTime.saturday;
    final isSpecial =
        jc.isYomTov() ||
        jc.isCholHamoed() ||
        jc.isChanukah() ||
        jc.isRoshChodesh();
    final isToday = _sameDay(greg, today);
    final isSelected = _sameDay(greg, selected);

    final bg = isToday
        ? context.colors.primary
        : (isShabbat ? context.colors.surface : context.colors.background);
    final fg = isToday ? context.colors.onPrimary : context.colors.textPrimary;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => ref.read(calendarSelectedDayProvider.notifier).state =
          DateTime(greg.year, greg.month, greg.day, 12),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: isSelected && !isToday
              ? Border.all(color: context.colors.primary, width: 2)
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    HebrewFormatter.toHebrewNumeral(hebDay),
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.1,
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${greg.day}',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.1,
                      color: isToday
                          ? context.colors.onPrimary
                          : context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSpecial)
              Positioned(
                top: 5,
                left: 5,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isToday
                        ? context.colors.onPrimary
                        : context.colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _legend(BuildContext context) {
    Widget item(Color color, double width, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: width,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: context.colors.border),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      children: [
        item(context.colors.primary, 14, 'היום'),
        item(context.colors.surface, 14, 'שבת'),
        item(context.colors.primary, 7, 'חג / מועד'),
      ],
    );
  }

  // ── Selected-day info ───────────────────────────────────────────────────────
  Widget _dayInfo(
    BuildContext context,
    CalendarDay info,
    String cityName,
    List<Yahrzeit> yahrzeits,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                info.dayOfWeekLabel,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
              Text(
                info.hebrewDateLabel,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: context.colors.primary,
                ),
              ),
              Text(
                info.gregorianLabel,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
              if (info.parsha != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    info.parsha!,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: context.colors.primary,
                    ),
                  ),
                ),
              if (info.tags.isNotEmpty ||
                  info.shabbatNotes.isNotEmpty ||
                  yahrzeits.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final t in info.tags) _chip(context, t),
                      for (final s in info.shabbatNotes) _chip(context, s),
                      for (final y in yahrzeits)
                        _chip(context, 'יארצייט: ${y.name}'),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (info.shabbatZmanim.isNotEmpty) ...[
          const SizedBox(height: 10),
          _sectionHeader(context, 'שבת / חג'),
          _zmanCard(context, info.shabbatZmanim),
        ],
        const SizedBox(height: 10),
        _sectionHeader(context, 'זמני היום ב$cityName'),
        _zmanCard(context, info.zmanim),
        if (info.extraInfo.isNotEmpty) ...[
          const SizedBox(height: 10),
          _sectionHeader(context, 'מידע נוסף ליום'),
          _infoCard(context, info.extraInfo),
        ],
        if (info.upcoming.isNotEmpty) ...[
          const SizedBox(height: 10),
          _sectionHeader(context, 'מועדים קרובים'),
          _upcomingCard(context, info.upcoming),
        ],
      ],
    );
  }

  Widget _chip(BuildContext context, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: context.colors.primary,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: context.colors.onPrimary,
      ),
    ),
  );

  Widget _sectionHeader(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 20,
        color: context.colors.primary,
      ),
    ),
  );

  Widget _zmanCard(BuildContext context, List<ZmanEntry> rows) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: context.colors.divider)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 17,
                          color: context.colors.textPrimary,
                        ),
                        children: [
                          TextSpan(text: rows[i].label),
                          if (rows[i].note != null)
                            TextSpan(
                              text: '  (${rows[i].note})',
                              style: TextStyle(
                                fontSize: 14,
                                color: context.colors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    TimeFormatter.hm(rows[i].time),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: context.colors.prayerText,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoCard(BuildContext context, List<InfoRow> rows) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: context.colors.divider)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].label,
                      style: TextStyle(
                        fontSize: 17,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    rows[i].value,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: context.colors.prayerText,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _upcomingCard(BuildContext context, List<UpcomingEvent> rows) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: context.colors.divider)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                        children: [
                          TextSpan(text: rows[i].name),
                          TextSpan(
                            text: '  · ${rows[i].hebrewDate}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.normal,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _daysLabel(rows[i].daysUntil),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _daysLabel(int n) =>
      n == 1 ? 'מחר' : (n == 2 ? 'מחרתיים' : 'עוד $n ימים');

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
