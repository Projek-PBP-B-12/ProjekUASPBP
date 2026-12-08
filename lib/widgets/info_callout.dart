import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Tone variants for [InfoCallout].
enum InfoCalloutTone { olive, tealTint, warning }

/// Editorial callout card used for tips, privacy notes, and contextual actions.
class InfoCallout extends StatelessWidget {
  const InfoCallout({
    super.key,
    required this.title,
    required this.body,
    this.icon = Icons.info_outline_rounded,
    this.tone = InfoCalloutTone.olive,
    this.ctaLabel,
    this.onCtaPressed,
    this.compact = false,
  });

  final String title;
  final String body;
  final IconData icon;
  final InfoCalloutTone tone;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color accent, Color border) = switch (tone) {
      InfoCalloutTone.olive => (
        AppColors.olive,
        AppColors.oliveDark,
        AppColors.border,
      ),
      InfoCalloutTone.tealTint => (
        AppColors.tealTint,
        AppColors.teal,
        AppColors.teal.withValues(alpha: 0.2),
      ),
      InfoCalloutTone.warning => (
        AppColors.warningBg,
        AppColors.warningFg,
        AppColors.warningFg.withValues(alpha: 0.22),
      ),
    };

    if (compact) {
      final labelTombol = ctaLabel;
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: labelTombol == null ? AppSpacing.md : 14,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(
            labelTombol == null ? AppSpacing.radiusMd : 16,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTheme.bodyStyle(
                fontSize: labelTombol == null ? 12 : 13,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
            SizedBox(height: labelTombol == null ? AppSpacing.xs : AppSpacing.sm),
            Text(body, style: AppTheme.bodyStyle(fontSize: 12, height: 1.4)),
            if (labelTombol != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: onCtaPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size(0, 25),
                  visualDensity: VisualDensity.standard,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  textStyle: AppTheme.bodyStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(labelTombol),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTheme.bodyStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
                  style: AppTheme.bodyStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (ctaLabel != null && onCtaPressed != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: onCtaPressed,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: accent,
                    ),
                    child: Text(ctaLabel!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
