import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// A title in the middle of the row, between double rules.
class SiddurHeading extends StatelessWidget {
  const SiddurHeading(
    this.text, {
    super.key,
    required this.fontFamily,
    required this.size,
    required this.color,
  });

  final String text;
  final String fontFamily;
  final double size;
  final Color color;

  static const _gap = 14.0;
  static const _shortestRule = 18.0;

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: color.withValues(alpha: 0.45));
    final rule = Expanded(
      child: Container(
        height: 5,
        decoration: BoxDecoration(border: Border(top: line, bottom: line)),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          rule,
          Container(
            margin: const EdgeInsets.symmetric(horizontal: _gap),
            constraints: BoxConstraints(
              maxWidth: math.max(
                0,
                constraints.maxWidth - 2 * (_gap + _shortestRule),
              ),
            ),
            child: Semantics(
              header: true,
              child: Text(
                text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: size,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          rule,
        ],
      ),
    );
  }
}

/// The page of a prayer: in the siddur design, and where there is room, inside
/// a double frame.
class SiddurPage extends ConsumerWidget {
  const SiddurPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.sizeOf(context);
    if (ref.watch(pageDesignProvider) != PageDesign.siddur ||
        size.width < 600 ||
        size.height < 600) {
      return child;
    }
    final color = context.colors.primary.withValues(alpha: 0.5);
    BoxDecoration border(double radius) => BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(radius),
        );
    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(3),
      decoration: border(14),
      child: Container(
        decoration: border(11),
        padding: const EdgeInsets.all(1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: child,
        ),
      ),
    );
  }
}

/// Justified text whose last line stands in the middle, as at the end of a
/// passage in print.
class CentredEndText extends RichText {
  CentredEndText({super.key, required super.text, required super.textScaler})
      : super(
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.justify,
        );

  @override
  RenderParagraph createRenderObject(BuildContext context) =>
      _RenderCentredEnd(
        text,
        textAlign: textAlign,
        textDirection: TextDirection.rtl,
        textScaler: textScaler,
      );
}

class _RenderCentredEnd extends RenderParagraph {
  _RenderCentredEnd(
    super.text, {
    super.textAlign,
    required super.textDirection,
    super.textScaler,
  });

  /// More letters than any last line holds.
  static const _tail = 400;

  /// Where the last line begins, and how far it moves; null when the last
  /// passage is a single line. Found at the first paint after each layout.
  ({double top, double shift})? _end;
  bool _isEndKnown = false;

  @override
  void performLayout() {
    super.performLayout();
    _isEndKnown = false;
  }

  ({double top, double shift})? _findEnd() {
    final plain = text.toPlainText();
    final passage = plain.lastIndexOf('\n') + 1;
    final boxes = getBoxesForSelection(
      TextSelection(
        baseOffset: math.max(passage, plain.length - _tail),
        extentOffset: plain.length,
      ),
    );
    if (boxes.isEmpty) return null;
    final last = boxes.reduce((a, b) => b.bottom > a.bottom ? b : a);
    bool isLast(TextBox b) => (b.top + b.bottom) / 2 > last.top;
    final line = boxes.where(isLast);
    final above = boxes.where((b) => !isLast(b));
    if (above.isEmpty) return null;
    final width = line.map((b) => b.right).reduce(math.max) -
        line.map((b) => b.left).reduce(math.min);
    final top = line.map((b) => b.top).reduce(math.min);
    final bottomAbove = above.map((b) => b.bottom).reduce(math.max);
    return (
      top: (top + bottomAbove) / 2,
      shift: -(size.width - width) / 2,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_isEndKnown) {
      _end = _findEnd();
      _isEndKnown = true;
    }
    final end = _end;
    if (end == null || end.shift > -1) return super.paint(context, offset);
    // Beyond the edges, where vowels and tall letters may reach.
    const over = 40.0;
    context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(-over, -over, size.width + over, end.top),
      (context, offset) => super.paint(context, offset),
    );
    context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(-over, end.top, size.width + over, size.height + over),
      (context, offset) => super.paint(context, offset.translate(end.shift, 0)),
    );
  }
}
