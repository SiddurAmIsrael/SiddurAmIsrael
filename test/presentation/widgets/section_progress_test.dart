import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/section_progress.dart';

void main() {
  SectionProgress at(double scroll, [List<double?>? offsets]) =>
      SectionProgress.resolve(
        sectionOffsets: offsets ?? [100, 300, 700],
        scrollOffset: scroll,
        maxScroll: 1000,
      );

  test('before the first section nothing is filled', () {
    expect(at(50), SectionProgress.start);
    expect(at(50).fillOf(0), 0);
  });

  test('current section fills in proportion to its length', () {
    final p = at(400);
    expect(p.index, 1);
    expect(p.fraction, 0.25);
    expect([p.fillOf(0), p.fillOf(1), p.fillOf(2)], [1, 0.25, 0]);
  });

  test('sections inside a collapsed accordion are skipped', () {
    final p = at(500, [100, null, 900]);
    expect(p.index, 0);
    expect(p.fraction, 0.5);
  });

  test('reaching the end completes a last section too short to reach the top',
      () {
    final p = at(1000, [100, 1200]);
    expect(p.index, 1);
    expect(p.fraction, 1);
  });
}
