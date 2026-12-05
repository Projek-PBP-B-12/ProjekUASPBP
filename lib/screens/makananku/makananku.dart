// Makananku screen (UI Mockup)
//
// Versi minimal tanpa state dan integrasi backend.
// Seluruh logika state, filter, sorting, dan aksi API ditandai TODO.

import 'package:flutter/material.dart';

import '../../app_routes.dart';
// TODO: Aktifkan kembali saat menghubungkan model, API, dan AppState.
// import '../../models/food_item.dart';
// import '../../services/api_client.dart';
// import '../../state/app_state.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

import '../../widgets/editorial_card.dart';
import '../../widgets/left_drawer.dart';
import '../../widgets/main_app_bar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class MakanankuScreen extends StatelessWidget {
  const MakanankuScreen({
    super.key,
    this.callbacks = const TitikRouteCallbacks(),
  });

  final TitikRouteCallbacks callbacks;

  // Data dummy sementara untuk kebutuhan mockup UI.
  // TODO: Ganti dengan data dari AppStateScope.of(context).foods.
  static const List<_MockFoodItem> _mockFoods = <_MockFoodItem>[
    _MockFoodItem(
      name: 'Bayam Organik',
      category: 'Sayuran',
      purchasedLabel: '2 hari lalu',
      expiresLabel: 'Besok',
      statusLabel: 'Tersimpan',
      expiryBadge: 'Segera habis',
      notes: 'Masih segar di rak bawah kulkas.',
      isOffered: false,
      isConsumed: false,
    ),
    _MockFoodItem(
      name: 'Roti Gandum Utuh',
      category: 'Roti & Kue',
      purchasedLabel: '3 hari lalu',
      expiresLabel: 'Hari ini',
      statusLabel: 'Ditawarkan',
      expiryBadge: 'Kedaluwarsa hari ini',
      notes: 'Sisa 4 potong, masih tersegel rapi.',
      isOffered: true,
      isConsumed: false,
    ),
    _MockFoodItem(
      name: 'Susu Almond 1L',
      category: 'Minuman',
      purchasedLabel: '5 hari lalu',
      expiresLabel: '4 hari lagi',
      statusLabel: 'Sudah habis',
      expiryBadge: 'Habis',
      notes: '',
      isOffered: false,
      isConsumed: true,
    ),
  ];

  static const List<String> _filterLabels = <String>[
    'Semua',
    'Tersimpan',
    'Ditawarkan',
    'Sudah habis',
  ];

  static const List<String> _sortLabels = <String>[
    'Kedaluwarsa terdekat',
    'Kedaluwarsa terjauh',
    'Nama A–Z',
    'Terbaru',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const MainAppBar(title: 'TitikLapar'),
      drawer: LeftDrawer(),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.teal,
          onRefresh: () async {
            // TODO: Panggil state.refreshFoods().
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSpacing.pagePadding.copyWith(bottom: AppSpacing.xxxl),
            children: <Widget>[
              SectionHeader(
                title: 'Makananku',
                subtitle:
                    'Pantau inventori pribadi dan kelola makanan sebelum kedaluwarsa.',
                trailing: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    StatusBadge(
                      label: '${_mockFoods.length} makanan',
                      variant: StatusBadgeVariant.info,
                    ),
                    if (callbacks.onOpenAddFood != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      TextButton.icon(
                        onPressed: callbacks.onOpenAddFood,
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Tambah'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Search bar (UI mockup)
              TextField(
                onChanged: (_) {
                  // TODO: Update state query pencarian.
                },
                textInputAction: TextInputAction.search,
                style: AppTheme.bodyStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                decoration: const InputDecoration(
                  hintText: 'Cari makanan...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Dropdown urutkan (UI mockup)
              DropdownButtonFormField<String>(
                initialValue: _sortLabels.first,
                isExpanded: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.sort_rounded,
                    color: AppColors.teal,
                    size: 20,
                  ),
                  labelText: 'Urutkan',
                  labelStyle: AppTheme.bodyStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 12,
                  ),
                ),
                style: AppTheme.bodyStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                dropdownColor: AppColors.surface,
                items: _sortLabels
                    .map(
                      (label) => DropdownMenuItem<String>(
                        value: label,
                        child: Text(label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (_) {
                  // TODO: Update state pengurutan.
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // Filter chips (UI mockup)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: _filterLabels.map((label) {
                  final isSelected = label == 'Semua';
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    showCheckmark: false,
                    labelStyle: AppTheme.bodyStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color:
                          isSelected ? AppColors.teal : AppColors.textPrimary,
                    ),
                    selectedColor: AppColors.tealTint,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: isSelected ? AppColors.teal : AppColors.border,
                    ),
                    onSelected: (_) {
                      // TODO: Update state filter status.
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Daftar kartu inventori (UI mockup)
              ..._mockFoods.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _MockFoodCard(item: item),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MockFoodCard extends StatelessWidget {
  const _MockFoodCard({required this.item});

  final _MockFoodItem item;

  @override
  Widget build(BuildContext context) {
    return EditorialCard(
      onTap: () {
        // TODO: Buka detail sheet makanan (showFoodDetailSheet).
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Placeholder gambar makanan untuk mockup.
              // TODO: Ganti dengan FoodArtwork saat model FoodItem sudah terhubung.
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.tealTint,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(
                  Icons.kitchen_outlined,
                  color: AppColors.teal,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.name,
                      style: AppTheme.editorialStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.category} · dibeli ${item.purchasedLabel}',
                      style: AppTheme.bodyStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kedaluwarsa: ${item.expiresLabel}',
                      style: AppTheme.bodyStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              StatusBadge(
                label: item.statusLabel,
                variant: StatusBadgeVariant.info,
              ),
              StatusBadge(
                label: item.expiryBadge,
                variant: item.isConsumed
                    ? StatusBadgeVariant.neutral
                    : StatusBadgeVariant.warning,
              ),
            ],
          ),
          if (item.notes.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              item.notes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodyStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              FilledButton.icon(
                onPressed: () {
                  // TODO: Panggil state.changeFoodStatus().
                },
                icon: Icon(
                  item.isConsumed
                      ? Icons.restore_rounded
                      : Icons.check_rounded,
                  size: 16,
                ),
                label: Text(item.isConsumed ? 'Simpan Kembali' : 'Konsumsi'),
                style: FilledButton.styleFrom(
                  backgroundColor:
                      item.isConsumed ? AppColors.olive : AppColors.tealTint,
                  foregroundColor: AppColors.tealDeep,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 8,
                  ),
                  textStyle: AppTheme.bodyStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!item.isOffered && !item.isConsumed)
                OutlinedButton.icon(
                  onPressed: () {
                    // TODO: Panggil callbacks.onShareFood.
                  },
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text('Bagikan'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.teal,
                    side: const BorderSide(color: AppColors.teal, width: 1),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                    textStyle: AppTheme.bodyStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () {
                  // TODO: Buka detail makanan.
                },
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('Detail'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 8,
                  ),
                  textStyle: AppTheme.bodyStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  // TODO: Buka halaman edit makanan.
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 8,
                  ),
                  textStyle: AppTheme.bodyStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MockFoodItem {
  const _MockFoodItem({
    required this.name,
    required this.category,
    required this.purchasedLabel,
    required this.expiresLabel,
    required this.statusLabel,
    required this.expiryBadge,
    required this.notes,
    required this.isOffered,
    required this.isConsumed,
  });

  final String name;
  final String category;
  final String purchasedLabel;
  final String expiresLabel;
  final String statusLabel;
  final String expiryBadge;
  final String notes;
  final bool isOffered;
  final bool isConsumed;
}