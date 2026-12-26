import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';

/// A passage by itself, when it is not in the prayer as it is read today.
class PassageScreen extends ConsumerWidget {
  const PassageScreen({
    super.key,
    required this.title,
    required this.source,
    required this.note,
    required this.segment,
  });

  final String title;

  /// Where it belongs, such as "שחרית · עמידה".
  final String source;

  /// Why it is not in the prayer now.
  final String note;
  final AssembledSegment segment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: pageInsets(context, padding: const EdgeInsets.only(bottom: 24)),
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: colors.seasonalSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$source\n$note',
              style: TextStyle(
                fontSize: 17,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: colors.seasonal,
              ),
            ),
          ),
          PrayerTextWidget(segment: segment),
        ],
      ),
    );
  }
}
