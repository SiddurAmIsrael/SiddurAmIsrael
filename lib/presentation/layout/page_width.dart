import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The widest a column of prayer text or settings gets. Longer lines are hard
/// to follow from one to the next.
const double readingWidth = 720;

/// The widest a page of tiles or a page in two parts gets.
const double widePage = 1040;

/// From this width a page is laid out in two columns.
const double _twoColumns = 600;

/// Whether the app has room for its menu at the side: an iPad, or a large
/// window on one. A phone on its side is wide, but too low.
bool hasSideMenu(Size window) => window.width >= 700 && window.height >= 600;

bool hasTwoColumns(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= _twoColumns;

/// [padding], with wider sides where the page is wider than [width].
///
/// It goes inside the scroll view, so that the page scrolls from its margins
/// too: that is where the thumbs are when an iPad is held.
EdgeInsets pageInsets(
  BuildContext context, {
  EdgeInsets padding = EdgeInsets.zero,
  double width = readingWidth,
}) {
  final side = math.max(0.0, (MediaQuery.sizeOf(context).width - width) / 2);
  return padding + EdgeInsets.symmetric(horizontal: side);
}

/// [children] one under the other on a phone, in two columns on a wide page.
class TileColumns extends StatelessWidget {
  const TileColumns({super.key, required this.children, this.rowGap = 0});

  final List<Widget> children;
  final double rowGap;

  @override
  Widget build(BuildContext context) {
    final perRow = hasTwoColumns(context) ? 2 : 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i += perRow) ...[
          if (i > 0 && rowGap > 0) SizedBox(height: rowGap),
          if (perRow == 1)
            children[i]
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: children[i]),
                  const SizedBox(width: 14),
                  Expanded(
                    child: i + 1 < children.length
                        ? children[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
