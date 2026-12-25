import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/tehillim_datasource.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the book is complete and holds clean pointed text only', () async {
    final book = await TehillimDatasource().load();
    expect(book.chapters.length, 150);
    expect(book.chapters.expand((c) => c).length, 2527);
    expect(book.chapters[118].length, 176);
    expect(book.chapters[116].length, 2);

    // Letters, vowels, shin/sin dots, maqaf and spaces; no markup or te'amim.
    final allowed = RegExp('^[א-תְ-ּׁׂ־ ]+:\$');
    for (final (i, chapter) in book.chapters.indexed) {
      for (final (j, verse) in chapter.indexed) {
        expect(verse, matches(allowed), reason: '${i + 1}:${j + 1}');
      }
    }
  });

  test('the raised ע in 80:14 is kept', () async {
    final book = await TehillimDatasource().load();
    final letters = book.chapters[79][13].replaceAll(RegExp('[^א-ת ]'), '');
    expect(letters, contains('מיער'));
  });

  test('versesOf returns the numbered range', () async {
    final book = await TehillimDatasource().load();
    final verses = book.versesOf(const TehillimPassage(119, fromVerse: 97));
    expect(verses.first.$1, 97);
    expect(verses.last.$1, 176);
  });
}
