/// Which section of a prayer is at the top of the screen, and how far through
/// it the reader has scrolled.
class SectionProgress {
  const SectionProgress(this.index, this.fraction);

  /// Before the first section has been reached.
  static const start = SectionProgress(-1, 0);

  final int index;
  final double fraction;

  /// [sectionOffsets] holds each section's scroll offset in reading order;
  /// null marks one hidden in a collapsed accordion, which is skipped.
  static SectionProgress resolve({
    required List<double?> sectionOffsets,
    required double scrollOffset,
    required double maxScroll,
  }) {
    var index = -1;
    var from = 0.0;
    var to = maxScroll;
    for (var i = 0; i < sectionOffsets.length; i++) {
      final offset = sectionOffsets[i];
      if (offset == null) continue;
      // One pixel of tolerance for fractional offsets after a jump. A section
      // too close to the end to reach the top counts once the end is reached.
      if (offset <= scrollOffset + 1 || scrollOffset >= maxScroll) {
        index = i;
        from = offset;
      } else {
        to = offset < maxScroll ? offset : maxScroll;
        break;
      }
    }
    if (index < 0) return start;
    final length = to - from;
    final fraction =
        length <= 0 ? 1.0 : ((scrollOffset - from) / length).clamp(0.0, 1.0);
    return SectionProgress(index, fraction);
  }

  /// How full the bar of section [i] is.
  double fillOf(int i) => i < index ? 1 : (i == index ? fraction : 0);

  @override
  bool operator ==(Object other) =>
      other is SectionProgress &&
      other.index == index &&
      other.fraction == fraction;

  @override
  int get hashCode => Object.hash(index, fraction);
}
