import 'package:flutter/rendering.dart';

/// The paragraph under [root] that holds [words], and where they begin in it.
/// Falls back to the first of the words, and returns null when even that is
/// not found.
(RenderParagraph, Rect)? findWords(RenderObject root, String words) {
  if (words.isEmpty) return null;
  return _find(root, words) ?? _find(root, words.split(' ').first);
}

(RenderParagraph, Rect)? _find(RenderObject root, String words) {
  (RenderParagraph, Rect)? found;
  void visit(RenderObject node) {
    if (found != null) return;
    if (node is RenderParagraph) {
      final start = node.text.toPlainText().replaceAll('\n', ' ').indexOf(words);
      if (start >= 0) {
        final boxes = node.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + 1),
        );
        if (boxes.isNotEmpty) found = (node, boxes.first.toRect());
      }
    }
    node.visitChildren(visit);
  }

  visit(root);
  return found;
}

/// The scroll offset that shows [words] under [box] a little below the top;
/// the top of [box] when they are not there.
double offsetOfWords(RenderBox box, String words) {
  const margin = 24.0;
  final viewport = RenderAbstractViewport.of(box);
  final found = findWords(box, words);
  return found == null
      ? viewport.getOffsetToReveal(box, 0).offset
      : viewport.getOffsetToReveal(found.$1, 0, rect: found.$2).offset -
            margin;
}
