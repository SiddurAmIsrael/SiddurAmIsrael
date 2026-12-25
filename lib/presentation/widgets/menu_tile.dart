import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// A row of a menu screen that opens a prayer or another screen.
class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.fromSTEB(18, 6, 12, 6),
          leading: Icon(icon, size: 28, color: colors.primary),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: TextStyle(fontSize: 16, color: colors.textSecondary),
                ),
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    );
  }
}

/// Title of a group of [MenuTile]s.
class MenuHeading extends StatelessWidget {
  const MenuHeading(this.text, {super.key, this.note});

  final String text;

  /// A short remark at the end of the line.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          if (note != null)
            Text(
              note!,
              style: TextStyle(fontSize: 15, color: colors.textSecondary),
            ),
        ],
      ),
    );
  }
}
