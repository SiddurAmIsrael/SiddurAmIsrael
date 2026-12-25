/// Clock and duration formatting shared by the zmanim displays.
abstract final class TimeFormatter {
  /// 24-hour wall-clock time, e.g. "09:07"; an em dash when undefined.
  static String hm(DateTime? t) => t == null
      ? '—'
      : '${t.hour.toString().padLeft(2, '0')}:'
          '${t.minute.toString().padLeft(2, '0')}';

  /// Hours and minutes, e.g. "3:20".
  static String duration(Duration d) =>
      '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';
}
