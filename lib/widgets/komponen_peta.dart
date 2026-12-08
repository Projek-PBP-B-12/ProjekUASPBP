import 'package:flutter/material.dart';

import '../theme/food_category_icon.dart';

import '../models/saved_location.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'editorial_card.dart';
import 'food_artwork.dart';
import 'status_badge.dart';

/// Tombol chip mengambang di bagian atas Peta Berbagi.
class ChipOverlayPeta extends StatelessWidget {
  const ChipOverlayPeta({
    super.key,
    required this.ikon,
    required this.label,
    required this.warnaLatar,
    required this.warnaTeks,
    required this.onTap,
  });

  final IconData ikon;
  final String label;
  final Color warnaLatar;
  final Color warnaTeks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: warnaLatar,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        elevation: 1,
        shadowColor: AppColors.shadow,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(ikon, size: 15, color: warnaTeks),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTheme.bodyStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: warnaTeks,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Marker pin bernomor yang mendukung pengelompokan (klaster) penawaran per area.
class PinKlasterPeta extends StatelessWidget {
  const PinKlasterPeta({
    super.key,
    required this.nomorPin,
    required this.jumlahKlaster,
    required this.adaMilikSaya,
    required this.terpilih,
    required this.onTap,
  });

  final int nomorPin;
  final int jumlahKlaster;
  final bool adaMilikSaya;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ukuran = terpilih ? 56.0 : 44.0;
    final ukuranInti = terpilih ? 40.0 : 34.0;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: terpilih ? 48 : 36,
              height: terpilih ? 48 : 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: terpilih
                    ? AppColors.surface.withValues(alpha: 0.94)
                    : Colors.transparent,
                border: terpilih
                    ? Border.all(color: AppColors.teal, width: 2.5)
                    : null,
                boxShadow: terpilih ? AppColors.cardShadow : null,
              ),
              child: Center(
                child: Container(
                  width: ukuranInti,
                  height: ukuranInti,
                  decoration: BoxDecoration(
                    color: adaMilikSaya ? AppColors.tealHero : AppColors.teal,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: adaMilikSaya ? AppColors.lime : AppColors.surface,
                      width: 2,
                    ),
                    boxShadow: AppColors.cardShadow,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$nomorPin',
                    style: AppTheme.bodyStyle(
                      fontSize: terpilih ? 14 : 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              ),
            ),
            if (jumlahKlaster > 1)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    border: Border.all(color: AppColors.tealDeep, width: 1.2),
                  ),
                  child: Text(
                    '$jumlahKlaster',
                    style: AppTheme.bodyStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.tealDeep,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kartu pratinjau penawaran di bagian bawah Peta Berbagi untuk klaster terpilih.
class KartuPratinjauKlaster extends StatelessWidget {
  const KartuPratinjauKlaster({
    super.key,
    required this.klaster,
    required this.indeksPinTerpilih,
    required this.onPilihIndeksPin,
    required this.onTekanDetail,
  });

  final MapPinCluster klaster;
  final int indeksPinTerpilih;
  final ValueChanged<int> onPilihIndeksPin;
  final VoidCallback onTekanDetail;

  @override
  Widget build(BuildContext context) {
    final indeksAman = indeksPinTerpilih.clamp(0, klaster.pins.length - 1);
    final pin = klaster.pins[indeksAman];
    final adaFoto =
        FoodArtwork.enableNetworkImages && pin.normalizedPhotoUrl != null;
    final teksLokasi = pin.distanceKm != null
        ? '${pin.areaName} · ${pin.distanceLabel}'
        : pin.areaName;

    return EditorialCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (klaster.count > 1) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${indeksAman + 1} dari ${klaster.count} penawaran di area ini',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tealDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Penawaran sebelumnya',
                  onPressed: indeksAman > 0
                      ? () => onPilihIndeksPin(indeksAman - 1)
                      : null,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                ),
                IconButton(
                  tooltip: 'Penawaran berikutnya',
                  onPressed: indeksAman < klaster.count - 1
                      ? () => onPilihIndeksPin(indeksAman + 1)
                      : null,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < klaster.pins.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: ChoiceChip(
                        label: Text(
                          klaster.pins[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: i == indeksAman,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        selectedColor: AppColors.tealTint,
                        onSelected: (_) => onPilihIndeksPin(i),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: SizedBox(
                  width: 82,
                  height: 92,
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: 150,
                      height: 150,
                      child: FoodArtwork(
                        category: pin.foodCategory,
                        photoUrl: pin.normalizedPhotoUrl,
                        height: 150,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusBadge(
                          label: pin.foodCategory.label,
                          variant: StatusBadgeVariant.info,
                          icon: pin.foodCategory.icon,
                          compact: true,
                        ),
                        if (!adaFoto)
                          const StatusBadge(
                            label: 'Foto tidak tersedia',
                            variant: StatusBadgeVariant.neutral,
                            compact: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      pin.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.editorialStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      teksLokasi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.teal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      pin.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: onTekanDetail,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: 8,
                          ),
                        ),
                        child: const Text('Detail'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
