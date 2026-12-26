import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/tab_label_size.dart';

/// The menu of an iPad, at the side where the language begins.
class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  static const double width = 104;

  final List<(IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final bar = Theme.of(context).navigationBarTheme;
    final size = tabLabelSize(
      labels: [for (final (_, label) in tabs) label],
      style: bar.labelTextStyle!.resolve({WidgetState.selected})!,
      barWidth: width * tabs.length,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          border: BorderDirectional(
            end: BorderSide(color: context.colors.border),
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 16),
            for (final (i, (icon, label)) in tabs.indexed)
              Semantics(
                button: true,
                selected: i == selected,
                child: InkWell(
                  onTap: () => onSelected(i),
                  child: SizedBox(
                    width: width,
                    height: 88,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconTheme(
                          data: bar.iconTheme!.resolve(_states(i))!,
                          child: Icon(icon),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          maxLines: 1,
                          style: bar.labelTextStyle!
                              .resolve(_states(i))!
                              .copyWith(fontSize: size),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Set<WidgetState> _states(int i) => {if (i == selected) WidgetState.selected};
}
