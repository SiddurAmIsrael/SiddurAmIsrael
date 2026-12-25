import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';

/// Fills `{{sick_names}}` in the blessing of healing. A personal request for
/// the sick may be added there (שו״ע או״ח קי״ט א׳).
class SickNamesPostProcessor {
  const SickNamesPostProcessor();

  static const _placeholder = '{{sick_names}}';

  AssembledSegment process(AssembledSegment segment, List<String> names) =>
      segment.resolvedText.contains(_placeholder)
      ? segment.copyWith(
          resolvedText: segment.resolvedText.replaceAll(
            _placeholder,
            names.map(_mention).join(', '),
          ),
        )
      : segment;

  /// "לחולה" is read with a kamatz for a woman, known by "בת" in the name.
  static String _mention(String name) =>
      RegExp(r'\sבת\s').hasMatch(name) ? 'לַחוֹלָה $name' : 'לַחוֹלֶה $name';
}
