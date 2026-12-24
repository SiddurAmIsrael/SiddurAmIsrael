import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

/// Reads `assets/tehillim/tehillim.json`.
class TehillimDatasource {
  TehillimDatasource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String _path = 'assets/tehillim/tehillim.json';

  final AssetBundle _bundle;

  Future<TehillimBook> load() async {
    final json =
        jsonDecode(await _bundle.loadString(_path)) as Map<String, dynamic>;
    final chapters = [
      for (final chapter in json['chapters'] as List<dynamic>)
        (chapter as List<dynamic>).cast<String>(),
    ];
    if (chapters.length != TehillimBook.chapterCount) {
      throw StateError('tehillim.json has ${chapters.length} chapters');
    }
    return TehillimBook(
      chapters: chapters,
      source: json['source'] as String,
      license: json['license'] as String,
      changes: json['changes'] as String,
    );
  }
}
