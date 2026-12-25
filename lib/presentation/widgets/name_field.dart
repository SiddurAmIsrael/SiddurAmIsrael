import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/services/tehillim_selections.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';

/// A field for a Hebrew name with the button that takes it.
class NameField extends ConsumerStatefulWidget {
  const NameField({super.key, required this.button, required this.onName});

  final String button;
  final ValueChanged<String> onName;

  @override
  ConsumerState<NameField> createState() => _NameFieldState();
}

class _NameFieldState extends ConsumerState<NameField> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (!TehillimSelections.hasHebrewLetter(name)) return;
    _name.clear();
    FocusScope.of(context).unfocus();
    widget.onName(name);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          textDirection: TextDirection.rtl,
          style: TextStyle(fontSize: 20, color: context.colors.textPrimary),
          decoration: InputDecoration(
            labelText: s.t('tehillim_name'),
            helperText: s.t('tehillim_name_help'),
            helperMaxLines: 3,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder(
          valueListenable: _name,
          builder: (_, value, _) => FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              textStyle: const TextStyle(
                fontFamily: AppTheme.uiFont,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: TehillimSelections.hasHebrewLetter(value.text)
                ? _submit
                : null,
            child: Text(widget.button),
          ),
        ),
      ],
    );
  }
}
