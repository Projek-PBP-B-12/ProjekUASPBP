import 'package:flutter/material.dart';

import '../models/notification.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

/// Kartu satu pengingat makanan.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.notifikasi,
    this.onTandaiDibaca,
  });

  final AppNotification notifikasi;

  /// Dipanggil saat tombol "Tandai sudah dibaca" ditekan.
  /// Kalau null, tombol tidak ditampilkan.
  final VoidCallback? onTandaiDibaca;
  @override
  Widget build(BuildContext context) {
    final belumDibaca = !notifikasi.isRead;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: belumDibaca ? AppColors.teal : AppColors.border,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Garis penanda "belum dibaca"
          if (belumDibaca) Container(height: 3, color: AppColors.teal),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bagianAtas(belumDibaca),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  notifikasi.title,
                  style: AppTheme.bodyStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  notifikasi.message,
                  style: AppTheme.bodyStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (notifikasi.expiryLabel != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    notifikasi.expiryLabel!,
                    style: AppTheme.bodyStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                _bagianBawah(),
                if (belumDibaca && onTandaiDibaca != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: onTandaiDibaca,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.teal,
                      ),
                      child: const Text('Tandai sudah dibaca'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Titik + "Pengingat makanan · H-3" di kiri, status baca di kanan.
  Widget _bagianAtas(bool belumDibaca) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: belumDibaca ? AppColors.teal : AppColors.border,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            notifikasi.categoryLabel,
            style: AppTheme.bodyStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        StatusBadge(
          label: belumDibaca ? 'Belum dibaca' : 'Sudah dibaca',
          variant: belumDibaca
              ? StatusBadgeVariant.info
              : StatusBadgeVariant.neutral,
          compact: true,
        ),
      ],
    );
  }

  /// Waktu dibuat, nama makanan (jika masih ada), dan status email.
  Widget _bagianBawah() {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          notifikasi.timeLabel,
          style: AppTheme.bodyStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        // Website hanya menampilkan nama makanan jika makanannya masih ada.
        if (notifikasi.foodItemId != null)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.olive,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            child: Text(
              notifikasi.foodName,
              style: AppTheme.bodyStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.oliveDark,
              ),
            ),
          ),
        StatusBadge.fromEmailStatus(notifikasi.emailStatus, compact: true),
      ],
    );
  }
}
