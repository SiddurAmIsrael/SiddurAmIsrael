import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// Invites whoever has not answered yet to rate the app in the store.
class RatingInvitation extends ConsumerWidget {
  const RatingInvitation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(ratingInvitationProvider)) return const SizedBox.shrink();
    final colors = context.colors;
    final s = ref.watch(appStringsProvider);
    final invitation = ref.read(ratingInvitationProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Material(
        color: colors.seasonalSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.seasonal),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t('rate_invitation'),
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textPrimary),
                    tooltip: s.t('close'),
                    onPressed: invitation.close,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Text(
                  s.t('rate_invitation_why'),
                  style: TextStyle(color: colors.textPrimary, fontSize: 16),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(96, 44),
                    ),
                    onPressed: invitation.accept,
                    child: Text(s.t('rate_invitation_go')),
                  ),
                  ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 5; i++)
                          Icon(
                            Icons.star_rounded,
                            color: colors.seasonal,
                            size: 26,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
