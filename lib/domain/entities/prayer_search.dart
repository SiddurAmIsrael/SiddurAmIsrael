import 'package:siddur_am_israel_chai/core/utils/hebrew_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';

/// A prayer whose text can be searched.
class SearchSource {
  const SearchSource({
    required this.id,
    required this.templateId,
    required this.context,
    required this.today,
  });

  final String id;
  final String templateId;
  final UserContext context;

  /// The prayer as it is read today.
  final List<AssembledSegment> today;
}

/// Why a passage is not in the prayer as it is read today.
enum PassageAbsence { notToday, withMinyan, byChoice }

/// A place in a prayer: the [occurrence]th segment called [segmentId], where
/// [words] stand.
class PrayerPlace {
  const PrayerPlace(this.segmentId, {this.occurrence = 0, this.words = ''});

  final String segmentId;
  final int occurrence;
  final String words;

  PrayerPlace at(String words) =>
      PrayerPlace(segmentId, occurrence: occurrence, words: words);
}

/// A paragraph of a prayer.
class SearchPassage {
  SearchPassage({
    required this.prayerId,
    required this.segmentId,
    required this.title,
    required this.section,
    required String text,
    this.place,
    this.absence,
    this.fullText = '',
  }) : text = HebrewSearchText(text);

  final String prayerId;
  final String segmentId;
  final String title;
  late final HebrewSearchText titleText = HebrewSearchText(title);

  /// The part of the prayer it belongs to, such as the Amidah.
  final String section;
  final HebrewSearchText text;

  /// Where it stands today; null when it is not said.
  final PrayerPlace? place;
  final PassageAbsence? absence;

  /// With markup, for showing a passage that is not said today by itself.
  final String fullText;
}

/// A found text and the part of it to mark; nothing is marked when only the
/// title matched.
class PassageHit {
  const PassageHit(this.passage, this.mark);

  final SearchPassage passage;
  final ({int start, int end})? mark;
}

class PsalmHit {
  const PsalmHit(this.chapter, this.verse, this.text, this.mark);

  final int chapter;
  final int verse;
  final String text;
  final ({int start, int end})? mark;
}

class SearchHits {
  const SearchHits({
    this.passages = const [],
    this.psalms = const [],
    this.isChapter = false,
  });

  final List<PassageHit> passages;
  final List<PsalmHit> psalms;

  /// The number of a psalm was asked for; it is the first of [psalms].
  final bool isChapter;
}
