import 'package:siddur_am_israel_chai/domain/entities/blessing_section.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_template.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_prayer_repository.dart';

/// The names under which passages are shown.
abstract class ISearchTitles {
  /// The title of a segment, or an empty string.
  String titleOf(String segmentId);

  /// The part of the prayer that begins with this segment, if one does.
  String? sectionOf(String segmentId);
}

/// Collects every paragraph of a prayer in the user's nusach: also what is not
/// said today, with the reason.
class PrayerSearchIndexer {
  const PrayerSearchIndexer(this._repository, this._titles);

  final IPrayerRepository _repository;
  final ISearchTitles _titles;

  /// Prayers inside another prayer that are searched under their own name.
  static const _ownName = 'musaf';

  /// Never true for this user or in this prayer, whatever the day.
  static const _fixed = {
    DayFlag.serviceShacharit,
    DayFlag.serviceMincha,
    DayFlag.chazaratHashatz,
    DayFlag.noNesiatKapayim,
    DayFlag.genderMale,
    DayFlag.genderFemale,
    DayFlag.inIsrael,
    DayFlag.notInIsrael,
    DayFlag.nusachAshkenaz,
    DayFlag.nusachSfard,
    DayFlag.nusachEdotMizrach,
    DayFlag.nusachChabad,
  };

  /// Set by the reader, inside the prayer or in the settings.
  static const _choices = {
    DayFlag.einKohanim,
    DayFlag.wearsTallitGadol,
    DayFlag.prayForSick,
    DayFlag.prayForRecovery,
    DayFlag.beitAvel,
    DayFlag.mealSeudatMitzvah,
    DayFlag.mealShevaBrachot,
    DayFlag.mealBritMilah,
    DayFlag.zimmunActive,
    DayFlag.zimmunThree,
    DayFlag.zimmunTen,
    DayFlag.shevaKos,
    DayFlag.meeinMezonot,
    DayFlag.meeinGefen,
    DayFlag.meeinPerot,
    DayFlag.meeinMezonotEy,
    DayFlag.meeinGefenEy,
    DayFlag.meeinPerotEy,
  };

  Future<List<SearchPassage>> index(SearchSource source) async {
    final context = source.context;
    final walk = _Walk(source, {
      ...context.activeFlags,
      'nusach_${context.nusach}',
      context.gender.name == 'male' ? DayFlag.genderMale : DayFlag.genderFemale,
      context.isInIsrael ? DayFlag.inIsrael : DayFlag.notInIsrael,
    });
    await _template(walk, source.templateId, const [], const [], source.id, '');
    return walk.passages;
  }

  Future<void> _template(
    _Walk walk,
    String templateId,
    List<String> conditions,
    List<String> excludes,
    String prayerId,
    String group,
  ) async {
    final template = await _repository.loadTemplate(templateId);
    final outerTitle = walk.title;
    walk.title = (id: '', text: '');
    for (final entry in template.segments) {
      final allowed = entry.allowedNusach;
      if (allowed.isNotEmpty && !allowed.contains(walk.source.context.nusach)) {
        continue;
      }
      final needs = [...conditions, ...entry.conditionFlags];
      final bars = [...excludes, ...entry.excludeFlags];
      if (_never(walk, needs, bars)) continue;
      final entryGroup = group.isEmpty ? entry.groupId : group;
      if (entry.subTemplateId.isNotEmpty) {
        final isOwn = entry.subTemplateId.startsWith('${_ownName}_');
        await _template(walk, entry.subTemplateId, needs, bars,
            isOwn ? _ownName : prayerId, entryGroup);
      } else {
        await _segment(walk, entry, needs, bars, prayerId, entryGroup);
      }
    }
    walk.title = outerTitle;
  }

  Future<void> _segment(
    _Walk walk,
    TemplateEntry entry,
    List<String> needs,
    List<String> bars,
    String prayerId,
    String group,
  ) async {
    final id = entry.segmentId;
    walk.enter(group, _titles.sectionOf(id));
    final own = _titles.titleOf(id);
    if (own.isNotEmpty) walk.title = (id: id, text: own);
    // The same passage may stand in several places; one of them is enough.
    if (!walk.seen.add('$prayerId/$id')) return;

    final segment =
        await _repository.loadNusachSegment(walk.source.context.nusach, id);
    final sections = [
      for (final s in segment.sections)
        if (!s.isRubric &&
            !_never(walk, s.conditionFlags, s.excludeFlags) &&
            _hasLetter.hasMatch(_plain(s.text)))
          s,
    ];
    if (sections.isEmpty) return;
    final title = _continues(walk.title.id, id)
        ? walk.title.text
        : _firstWords(sections.first.text);

    for (final s in sections) {
      final place = walk.locate(id, s.text, prayerId == _ownName);
      final absence = place != null
          ? null
          : _reason(
              walk,
              [...needs, ...s.conditionFlags],
              [...bars, ...s.excludeFlags],
            );
      walk.passages.add(SearchPassage(
        prayerId: prayerId,
        segmentId: id,
        title: title,
        section: walk.section,
        text: _plain(s.text),
        place: place,
        absence: absence,
        fullText: place != null ? '' : _shownAlone(walk, id, sections, s),
      ));
    }
  }

  static bool _never(_Walk walk, List<String> needs, List<String> bars) =>
      needs.any((f) => _fixed.contains(f) && !walk.flags.contains(f)) ||
      bars.any((f) => _fixed.contains(f) && walk.flags.contains(f));

  static PassageAbsence _reason(
    _Walk walk,
    List<String> needs,
    List<String> bars,
  ) {
    final failing = {
      ...needs.where((f) => !walk.flags.contains(f)),
      ...bars.where(walk.flags.contains),
    };
    if (failing.any((f) => f != DayFlag.withMinyan && !_choices.contains(f))) {
      return PassageAbsence.notToday;
    }
    if (failing.contains(DayFlag.withMinyan)) return PassageAbsence.withMinyan;
    // Something else stands in its place through a choice of the reader.
    return needs.any(_choices.contains) || bars.any(_choices.contains)
        ? PassageAbsence.byChoice
        : PassageAbsence.notToday;
  }

  /// The passage with what goes together with it. Beside a segment that is
  /// said today only the missing paragraph is of interest.
  static String _shownAlone(
    _Walk walk,
    String id,
    List<BlessingSection> sections,
    BlessingSection wanted,
  ) {
    final isSaid = walk.source.today.any((t) => t.id == id);
    return [
      for (final s in sections)
        if (identical(s, wanted) ||
            (!isSaid &&
                s.conditionFlags.every(walk.flags.contains) &&
                !s.excludeFlags.any(walk.flags.contains)))
          s.text.replaceAll(_placeholder, '…'),
    ].join('\n');
  }

  /// Whether an untitled segment belongs to the title before it.
  static bool _continues(String titled, String id) {
    if (titled.isEmpty) return false;
    if (titled == id || titled.endsWith('_header')) return true;
    final family = titled.split('_').take(2).join('_');
    return id.startsWith(family) || id.startsWith(titled);
  }

  static final _placeholder = RegExp(r'\{\{.*?\}\}');
  static final _rubric = RegExp('<rubric>.*?</rubric>', dotAll: true);
  static final _tag = RegExp('<[^>]+>');
  static final _hasLetter = RegExp('[א-ת]');
  static final _space = RegExp(r'\s+');

  static String _plain(String text) => text
      .replaceAll(_rubric, ' ')
      .replaceAll(_tag, '')
      .replaceAll(_placeholder, '…')
      .replaceAll(_space, ' ')
      .trim();

  static String _firstWords(String text) => _plain(text)
      .split(' ')
      .take(3)
      .join(' ')
      .replaceAll(RegExp(r'[,.:;…]+$'), '');
}

class _Walk {
  _Walk(this.source, this.flags) {
    final counts = <String, int>{};
    for (final (i, s) in source.today.indexed) {
      final n = counts[s.id] ?? 0;
      counts[s.id] = n + 1;
      _today.add((
        id: s.id,
        occurrence: n,
        text: PrayerSearchIndexer._plain(s.resolvedText),
      ));
      if (s.id == 'musaf_header') _musafStart = i;
    }
  }

  final SearchSource source;
  final Set<String> flags;
  final passages = <SearchPassage>[];
  final seen = <String>{};
  final _today = <({String id, int occurrence, String text})>[];
  int? _musafStart;

  ({String id, String text}) title = (id: '', text: '');

  String _section = '';
  String _group = '';
  String _groupSection = '';

  String get section => _group.isEmpty ? _section : _groupSection;

  /// A part that begins inside an accordion ends with it.
  void enter(String group, String? begins) {
    if (group != _group) _groupSection = '';
    _group = group;
    if (begins == null) return;
    if (group.isEmpty) {
      _section = begins;
    } else {
      _groupSection = begins;
    }
  }

  PrayerPlace? locate(String id, String text, bool isMusaf) {
    final start = isMusaf ? _musafStart : 0;
    if (start == null) return null;
    final here = _today.skip(start);
    final wanted = PrayerSearchIndexer._plain(text);
    // The day's words are filled in, so they cannot be compared.
    final isFilled = text.contains('{{');
    for (final s in here) {
      if (s.id == id && (isFilled || s.text.contains(wanted))) {
        return PrayerPlace(s.id, occurrence: s.occurrence);
      }
    }
    if (here.any((s) => s.id == id)) return null;
    // Segments that read as one paragraph are joined under the first of them.
    final family = id.split('_').take(2).join('_');
    for (final s in here) {
      if (s.id.startsWith(family) && s.text.contains(wanted)) {
        return PrayerPlace(s.id, occurrence: s.occurrence);
      }
    }
    return null;
  }
}
