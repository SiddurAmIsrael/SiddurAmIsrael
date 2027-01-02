import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';
import 'package:siddur_am_israel_chai/domain/services/yahrzeit_calendar.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_reader_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/name_field.dart';

/// Opens the Tehillim said for the soul of the one [yahrzeit] is for.
void openYahrzeitTehillim(
    BuildContext context, WidgetRef ref, Yahrzeit yahrzeit) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TehillimReaderScreen(
        title: yahrzeit.name,
        portion: ref.read(tehillimSelectionsProvider).forPerson(
              TehillimDedication(
                name: yahrzeit.name,
                kind: DedicationKind.iluiNeshama,
              ),
            ),
        folded: ref
            .read(tehillimSelectionsProvider)
            .customaryFor(DedicationKind.iluiNeshama),
      ),
    ),
  );
}

/// The month as people name it: in a leap year Adar needs its number.
String _monthName(int month, int year) =>
    month == HebrewDate.adar && HebrewDate.isLeapYear(year)
        ? 'אדר א׳'
        : HebrewFormatter.monthName(month);

String _dateOf(int day, int month, int year) =>
    '${HebrewFormatter.toHebrewNumeral(day)} ${_monthName(month, year)} '
    '${HebrewFormatter.formatHebrewYear(year)}';

/// The yahrzeits the user keeps, each with the next time it falls.
class YahrzeitsScreen extends ConsumerWidget {
  const YahrzeitsScreen({super.key});

  Future<void> _remind(BuildContext context, WidgetRef ref, bool isOn) async {
    final messenger = ScaffoldMessenger.of(context);
    final blocked = ref.read(appStringsProvider).t('reminders_blocked');
    final isDone = await ref
        .read(reminderSettingsProvider.notifier)
        .toggle(ReminderKind.yahrzeit, isOn: isOn);
    if (!isDone) messenger.showSnackBar(SnackBar(content: Text(blocked)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final nusach = ref.watch(nusachProvider);
    final today = ref.watch(halachicDayProvider);
    final calendar = ref.watch(yahrzeitCalendarProvider);
    final all = [
      for (final y in ref.watch(yahrzeitsProvider))
        (y, calendar.next(y, today, nusach: nusach)),
    ]..sort((a, b) => a.$2.compareTo(b.$2));

    String when(DateTime day) {
      if (day == today) return s.t('yahrzeit_today');
      final h = HebrewDate.fromGregorian(day);
      final hebrew = '${HebrewFormatter.dayOfWeekName(day.weekday)}, '
          '${_dateOf(h.day, h.month, h.year)}';
      return s.t('yahrzeit_next').replaceFirst(
          '{date}', '$hebrew\n${day.day}.${day.month}.${day.year}');
    }

    return Directionality(
      textDirection: ref.watch(appLanguageEnumProvider).direction,
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('yahrzeits'))),
        body: ListView(
          padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 12, 20, 24)),
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('reminders')),
              subtitle: Text(s.t('reminder_yahrzeit_sub')),
              value: ref
                  .watch(reminderSettingsProvider)
                  .enabled
                  .contains(ReminderKind.yahrzeit),
              onChanged: (v) => _remind(context, ref, v),
            ),
            for (final (y, day) in all)
              MenuTile(
                title: y.name,
                subtitle: '${_dateOf(y.day, y.month, y.year)}\n${when(day)}',
                icon: Icons.local_fire_department_outlined,
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: s.t('remove'),
                  color: context.colors.textSecondary,
                  onPressed: () =>
                      ref.read(yahrzeitsProvider.notifier).remove(y),
                ),
                onTap: () => openYahrzeitTehillim(context, ref, y),
              ),
            MenuHeading(s.t('yahrzeit_new')),
            const _NewYahrzeit(),
            const SizedBox(height: 20),
            Text(
              s.t('yahrzeit_note'),
              style:
                  TextStyle(fontSize: 15, color: context.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The date of death, by the Hebrew calendar or from a civil date, and the name.
class _NewYahrzeit extends ConsumerStatefulWidget {
  const _NewYahrzeit();

  @override
  ConsumerState<_NewYahrzeit> createState() => _NewYahrzeitState();
}

class _NewYahrzeitState extends ConsumerState<_NewYahrzeit> {
  static const _yearsBack = 120;

  late final int _thisYear = ref.read(hebrewDateProvider).year;
  late int _year = _thisYear;
  late int _month = ref.read(hebrewDateProvider).month;
  late int _day = ref.read(hebrewDateProvider).day;

  /// The civil date the Hebrew one was taken from.
  DateTime? _civil;
  bool _isAfterSunset = false;
  AdarCustom? _adar;

  void _set({int? year, int? month, int? day}) => setState(() {
        _civil = null;
        _isAfterSunset = false;
        _year = year ?? _year;
        _month = month ?? _month;
        if (_month > HebrewDate.monthsInYear(_year)) _month = HebrewDate.adar;
        _day = (day ?? _day).clamp(1, HebrewDate.daysInMonth(_month, _year));
      });

  void _fromCivil(DateTime civil, {required bool isAfterSunset}) {
    final date = HebrewDate.fromGregorian(DateTime(
        civil.year, civil.month, civil.day + (isAfterSunset ? 1 : 0), 12));
    setState(() {
      _civil = civil;
      _isAfterSunset = isAfterSunset;
      _year = date.year;
      _month = date.month;
      _day = date.day;
    });
  }

  Future<void> _pickCivil() async {
    final now = ref.read(effectiveNowProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: _civil ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - _yearsBack),
      lastDate: DateTime(now.year, now.month, now.day),
      initialEntryMode: DatePickerEntryMode.input,
    );
    if (picked != null && mounted) {
      _fromCivil(picked, isAfterSunset: _isAfterSunset);
    }
  }

  void _add(String name) {
    final isAdar = YahrzeitCalendar.dependsOnAdar(year: _year, month: _month);
    ref.read(yahrzeitsProvider.notifier).add(Yahrzeit(
          name: name,
          year: _year,
          month: _month,
          day: _day,
          adar: isAdar ? _adar : null,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final colors = context.colors;

    Widget choice(int value, Iterable<int> values, String Function(int) label,
            ValueChanged<int> onChanged) =>
        DropdownButton<int>(
          value: value,
          menuMaxHeight: 360,
          style: TextStyle(
            fontFamily: DefaultTextStyle.of(context).style.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.primary,
          ),
          items: [
            for (final v in values)
              DropdownMenuItem(value: v, child: Text(label(v))),
          ],
          onChanged: (v) => onChanged(v ?? value),
        );

    // The year begins in Tishrei.
    final months = [
      for (var m = HebrewDate.tishri; m <= HebrewDate.monthsInYear(_year); m++)
        m,
      for (var m = HebrewDate.nisan; m < HebrewDate.tishri; m++) m,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.t('yahrzeit_date'),
          style: TextStyle(fontSize: 16, color: colors.textSecondary),
        ),
        Wrap(
          spacing: 18,
          textDirection: TextDirection.rtl,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            choice(
              _day,
              [
                for (var d = 1; d <= HebrewDate.daysInMonth(_month, _year); d++)
                  d,
              ],
              HebrewFormatter.toHebrewNumeral,
              (d) => _set(day: d),
            ),
            choice(_month, months, (m) => _monthName(m, _year),
                (m) => _set(month: m)),
            choice(
              _year,
              [for (var y = _thisYear; y >= _thisYear - _yearsBack; y--) y],
              HebrewFormatter.formatHebrewYear,
              (y) => _set(year: y),
            ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.calendar_today_outlined, size: 20),
            label: Text(switch (_civil) {
              null => s.t('yahrzeit_civil'),
              final c => '${s.t('yahrzeit_civil')}: ${c.day}.${c.month}.${c.year}',
            }),
            onPressed: _pickCivil,
          ),
        ),
        if (_civil case final civil?)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('yahrzeit_after_sunset')),
            subtitle: Text(s.t('yahrzeit_after_sunset_sub')),
            value: _isAfterSunset,
            onChanged: (v) => _fromCivil(civil, isAfterSunset: v),
          ),
        if (YahrzeitCalendar.dependsOnAdar(year: _year, month: _month)) ...[
          const SizedBox(height: 8),
          Text(
            s.t('yahrzeit_adar'),
            style: TextStyle(fontSize: 16, color: colors.textSecondary),
          ),
          const SizedBox(height: 6),
          SegmentedButton<AdarCustom>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: colors.primary,
              selectedForegroundColor: colors.onPrimary,
              foregroundColor: colors.primary,
              side: BorderSide(color: colors.border),
            ),
            segments: [
              for (final custom in AdarCustom.values)
                ButtonSegment(
                  value: custom,
                  label: Text(s.t('yahrzeit_adar_${custom.name}')),
                ),
            ],
            selected: {
              _adar ?? YahrzeitCalendar.customOf(ref.watch(nusachProvider)),
            },
            onSelectionChanged: (v) => setState(() => _adar = v.first),
          ),
        ],
        const SizedBox(height: 14),
        NameField(button: s.t('yahrzeit_add'), onName: _add),
      ],
    );
  }
}
