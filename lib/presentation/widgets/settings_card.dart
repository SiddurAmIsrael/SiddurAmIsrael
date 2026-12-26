import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// Opens a page of settings over the present one.
void openSettingsPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// A screen of settings, in the direction of the language in use.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
  });

  final String title;
  final List<Widget> children;

  /// For a page that was not pushed over another.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Directionality(
    textDirection: ref.watch(appLanguageEnumProvider).direction,
    child: Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        leading: onBack == null ? null : BackButton(onPressed: onBack),
        title: Text(title),
      ),
      body: ListView(
        padding: pageInsets(
          context,
          padding: const EdgeInsets.only(bottom: 24),
        ),
        children: children,
      ),
    ),
  );
}

/// Settings that belong together, under a heading of their own if needed.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = this.title;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, title == null ? 10 : 20, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      endIndent: 14,
                      color: colors.border,
                    ),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A setting that opens its choices; [value] is the one in use.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.note,
    this.isPart = false,
  });

  final IconData icon;
  final String title;

  /// Whether it leads to a whole part of the settings.
  final bool isPart;
  final String? value;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final value = this.value, note = this.note;
    return ListTile(
      leading: Icon(icon, color: colors.primary),
      // The value goes to a line of its own when there is no room beside.
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Text(
            title,
            style: isPart
                ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)
                : null,
          ),
          if (value != null)
            Text(
              value,
              style: TextStyle(fontSize: 16, color: colors.textSecondary),
            ),
        ],
      ),
      subtitle: note == null ? null : Text(note),
      trailing: Icon(Icons.chevron_right, color: colors.iconMuted),
      onTap: onTap,
    );
  }
}

/// A setting that is on or off.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.note,
  });

  final IconData icon;
  final String title;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    secondary: Icon(icon, color: context.colors.primary),
    title: Text(title),
    subtitle: note == null ? null : Text(note!),
    value: value,
    onChanged: onChanged,
  );
}
