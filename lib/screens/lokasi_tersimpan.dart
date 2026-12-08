import 'package:flutter/material.dart';

import '../models/saved_location.dart';
import '../domain/repository_failure.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/editorial_card.dart';
import '../widgets/lokasi_sheet.dart';
import '../widgets/info_callout.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';

class LokasiTersimpan extends StatefulWidget {
  const LokasiTersimpan({super.key, this.tampilkanDrawer = true});

  final bool tampilkanDrawer;

  @override
  State<LokasiTersimpan> createState() => _LokasiTersimpanState();
}

class _LokasiTersimpanState extends State<LokasiTersimpan> {
  final Set<String> _dipakaiDariServer = <String>{};
  String? _idLokasiSibuk;

  static final _gayaTombolAksi = OutlinedButton.styleFrom(
    minimumSize: const Size(0, 38),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
  );

  bool _apakahLokasiDipakai(AppState state, SavedLocation lokasi) =>
      _dipakaiDariServer.contains(lokasi.id) ||
      state.offers.any((penawaran) => penawaran.lokasiId?.toString() == lokasi.id);

  void _tampilkanPesan(String pesan, {bool galat = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: galat ? AppColors.dangerFg : null,
        ),
      );
  }

  Future<void> _jadikanBawaan(AppState state, SavedLocation lokasi) async {
    setState(() => _idLokasiSibuk = lokasi.id);
    try {
      await state.setDefaultLocation(lokasi.id);
      _tampilkanPesan('"${lokasi.areaName}" dijadikan lokasi bawaan peta.');
    } on ApiException catch (err) {
      _tampilkanPesan(err.message, galat: true);
    } finally {
      if (mounted) setState(() => _idLokasiSibuk = null);
    }
  }

  Future<void> _bukaFormLokasi({SavedLocation? lokasiAwal}) async {
    final tersimpan = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (_) => FormLokasiSheet(
        lokasiAwal: lokasiAwal,
        onLokasiDipakai: (id) {
          if (mounted) setState(() => _dipakaiDariServer.add(id));
        },
      ),
    );

    if (tersimpan == true && mounted) {
      _tampilkanPesan(
        lokasiAwal == null
            ? 'Lokasi baru berhasil disimpan.'
            : 'Lokasi "${lokasiAwal.areaName}" berhasil diperbarui.',
      );
    }
  }

  Future<void> _konfirmasiHapus(AppState state, SavedLocation lokasi) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus lokasi?'),
        content: Text(
          'Lokasi "${lokasi.areaName}" akan dihapus dari daftar lokasi tersimpanmu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.dangerFg,
              foregroundColor: AppColors.surface,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju != true || !mounted) return;

    setState(() => _idLokasiSibuk = lokasi.id);
    try {
      await state.deleteLocation(lokasi.id);
      _tampilkanPesan('Lokasi "${lokasi.areaName}" dihapus.');
    } on ApiException catch (err) {
      if (err.isConflict || err.code == 'LOCATION_IN_USE') {
        setState(() => _dipakaiDariServer.add(lokasi.id));
      }
      _tampilkanPesan(err.message, galat: true);
    } finally {
      if (mounted) setState(() => _idLokasiSibuk = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final daftarLokasi = state.locations;
    final idLokasiBawaan = state.profile.defaultLocationId;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const MainAppBar(title: 'Lokasi Tersimpan'),
      drawer: widget.tampilkanDrawer ? LeftDrawer() : null,
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.teal,
          onRefresh: state.refreshLocations,
          child: ListView(
            padding: AppSpacing.pagePadding.copyWith(bottom: AppSpacing.xxxl),
            children: [
              SectionHeader(
                title: 'Lokasi Tersimpan',
                subtitle:
                    'Atur lokasi pengambilan makanan dan titik bawaan untuk peta serta filter jarak.',
                trailing: FilledButton.icon(
                  onPressed: () => _bukaFormLokasi(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                  label: const Text('Tambah'),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const InfoCallout(
                title: 'Privasi koordinat terjaga',
                body:
                    'Koordinat lengkap hanya disimpan untuk akunmu. Di peta publik, koordinat otomatis dibulatkan ke 3 angka desimal (~110 m).',
                icon: Icons.shield_outlined,
                tone: InfoCalloutTone.tealTint,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (daftarLokasi.isEmpty)
                EditorialCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.location_off_outlined,
                        size: 40,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Belum ada lokasi tersimpan',
                        textAlign: TextAlign.center,
                        style: AppTheme.editorialStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Tambahkan lokasi kos atau titik temu agar kamu dapat berbagi makanan dan memfilter jarak terdekat.',
                        textAlign: TextAlign.center,
                        style: AppTheme.bodyStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        onPressed: () => _bukaFormLokasi(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah Lokasi Pertama'),
                      ),
                    ],
                  ),
                )
              else
                for (final lokasi in daftarLokasi)
                  _bangunKartuLokasi(state, lokasi, lokasi.id == idLokasiBawaan),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bangunKartuLokasi(
    AppState state,
    SavedLocation lokasi,
    bool adalahBawaan,
  ) {
    final dipakai = _apakahLokasiDipakai(state, lokasi);
    final sibuk = _idLokasiSibuk == lokasi.id;
    final (latPublik, lonPublik) = lokasi.publicLatLon;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: EditorialCard(
        highlighted: adalahBawaan,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (adalahBawaan || dipakai) ...[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (adalahBawaan)
                    const StatusBadge(
                      label: 'Lokasi bawaan',
                      variant: StatusBadgeVariant.owner,
                      icon: Icons.star_rounded,
                      compact: true,
                    ),
                  if (dipakai)
                    const StatusBadge(
                      label: 'Dipakai di penawaran',
                      variant: StatusBadgeVariant.warning,
                      icon: Icons.lock_outline_rounded,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(
              lokasi.areaName,
              style: AppTheme.editorialStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Koordinat: ${lokasi.latitude.toStringAsFixed(6)}, ${lokasi.longitude.toStringAsFixed(6)}',
              style: AppTheme.bodyStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Publik (3 desimal): ${latPublik.toStringAsFixed(3)}, ${lonPublik.toStringAsFixed(3)}',
              style: AppTheme.bodyStyle(
                fontSize: 12,
                color: AppColors.teal,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(color: AppColors.divider),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (!adalahBawaan)
                  OutlinedButton.icon(
                    onPressed: sibuk ? null : () => _jadikanBawaan(state, lokasi),
                    style: _gayaTombolAksi,
                    icon: const Icon(Icons.my_location_rounded, size: 16),
                    label: const Text('Jadikan Bawaan'),
                  ),
                OutlinedButton.icon(
                  onPressed: sibuk
                      ? null
                      : () => _bukaFormLokasi(lokasiAwal: lokasi),
                  style: _gayaTombolAksi,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: sibuk
                      ? null
                      : () => _konfirmasiHapus(state, lokasi),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.dangerBg,
                    foregroundColor: AppColors.dangerFg,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
