import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

const _corner = BorderRadius.all(Radius.circular(14));

/// A frame to tap, marked while it is the chosen one.
class _ChoiceFrame extends StatelessWidget {
  const _ChoiceFrame({
    required this.isChosen,
    required this.onTap,
    required this.child,
  });

  final bool isChosen;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isChosen,
        child: Material(
          color: isChosen ? colors.surface : colors.background,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: _corner,
            side: BorderSide(
              color: isChosen ? colors.primary : colors.border,
              width: 2,
            ),
          ),
          child: InkWell(onTap: onTap, child: child),
        ),
      ),
    );
  }
}

/// One of several choices, one under the other.
class SetupChoice extends StatelessWidget {
  const SetupChoice({
    super.key,
    required this.title,
    required this.isChosen,
    required this.onTap,
    this.note,
    this.icon,
    this.isBusy = false,
  });

  final String title;
  final String? note;
  final IconData? icon;
  final bool isChosen;

  /// Whether the choice still waits for an answer of the device.
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final note = this.note, icon = this.icon;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _ChoiceFrame(
        isChosen: isChosen,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 26, color: colors.primary),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, style: _titleStyle(colors)),
                      if (note != null) Text(note, style: _noteStyle(colors)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox.square(
                  dimension: 26,
                  child: isBusy
                      ? const CircularProgressIndicator(strokeWidth: 3)
                      : Icon(
                          isChosen ? Icons.check_circle : Icons.circle_outlined,
                          size: 26,
                          color: isChosen
                              ? colors.primary
                              : colors.ringRemaining,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Two choices side by side: each a title, a note and whether it is chosen.
class SetupPair extends StatelessWidget {
  const SetupPair({super.key, required this.choices});

  final List<(String title, String note, bool isChosen, VoidCallback onTap)>
  choices;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (title, note, isChosen, onTap))
              in choices.indexed) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: _ChoiceFrame(
                isChosen: isChosen,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 16,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: _titleStyle(colors),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        note,
                        textAlign: TextAlign.center,
                        style: _noteStyle(colors),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

TextStyle _titleStyle(AppColors colors) => TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w600,
  color: colors.textPrimary,
);

TextStyle _noteStyle(AppColors colors) =>
    TextStyle(fontSize: 16, color: colors.textSecondary);
