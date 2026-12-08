// Tambah Makanan screen (UI Mockup)
//
// Versi minimal tanpa state dan integrasi backend.
// Seluruh logika form, validasi, tanggal, dan aksi API ditandai TODO.

import 'package:flutter/material.dart';

// TODO: Aktifkan kembali saat menghubungkan model, API, dan AppState.
// import '../../models/food_item.dart';
// import '../../services/api_client.dart';
// import '../../state/app_state.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

import '../../widgets/editorial_card.dart';
import '../../widgets/info_callout.dart';
import '../../widgets/left_drawer.dart';
import '../../widgets/main_app_bar.dart';
import '../../widgets/section_header.dart';
// TODO: Aktifkan kembali saat menghubungkan pratinjau dan controller.
// import '../../widgets/food_artwork.dart';
// import '../../widgets/titik_text_field.dart';

class TambahMakananScreen extends StatelessWidget {
  const TambahMakananScreen({
    super.key,
    this.initialItem,
  });

  // TODO: Kembalikan tipe menjadi FoodItem? dan isi form dari model.
  // Object? sementara agar pemanggilan route edit tetap kompatibel.
  final Object? initialItem;

  bool get _isEditing => initialItem != null;

  // Data dummy sementara untuk kebutuhan mockup UI.
  // TODO: Ganti dengan FoodCategory.values dan state kategori terpilih.
  static const Map<String, IconData> _mockCategories = <String, IconData>{
    'Sayuran': Icons.eco_outlined,
    'Buah': Icons.apple,
    'Daging & Ikan': Icons.set_meal_outlined,
    'Roti & Kue': Icons.bakery_dining_outlined,
    'Minuman': Icons.local_drink_outlined,
    'Susu & Olahan': Icons.local_cafe_outlined,
    'Lainnya': Icons.category_outlined,
  };

  // TODO: Ganti dengan tanggal pembelian dan kedaluwarsa dari state.
  static const String _mockPurchasedDate = '7 Desember 2026';
  static const String _mockExpiryDate = '7 Desember 2026';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const MainAppBar(title: 'TitikLapar'),
      drawer: LeftDrawer(),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppSpacing.pagePadding.copyWith(bottom: AppSpacing.xxxl),
          children: <Widget>[
            SectionHeader(
              title: _isEditing ? 'Edit Makanan' : 'Tambah Makanan',
              subtitle:
                  'Catat bahan makananmu dengan kategori, tanggal kedaluwarsa, dan foto opsional.',
            ),
            const SizedBox(height: AppSpacing.lg),

            // TODO: Tampilkan InfoCallout jika makanan kedaluwarsa dan
            // penawaran aktif akan ditutup otomatis saat disimpan.
            // TODO: Tampilkan pesan error dari server saat submit gagal.

            // Form makanan (UI mockup)
            EditorialCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const _MockTextField(
                    label: 'Nama makanan',
                    hintText: 'Contoh: Bayam segar',
                    textInputAction: TextInputAction.next,
                  ),
                  // TODO: Validasi nama, hapus tag HTML, dan batasi 150 karakter.
                  const SizedBox(height: AppSpacing.lg),

                  // Category chips (UI mockup)
                  Text(
                    'Kategori',
                    style: AppTheme.bodyStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: _mockCategories.entries.map((entry) {
                      final isSelected = entry.key == 'Sayuran';
                      return ChoiceChip(
                        avatar: Icon(
                          entry.value,
                          size: 16,
                          color: isSelected
                              ? AppColors.teal
                              : AppColors.textSecondary,
                        ),
                        label: Text(entry.key),
                        selected: isSelected,
                        showCheckmark: false,
                        selectedColor: AppColors.tealTint,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(
                          color: isSelected ? AppColors.teal : AppColors.border,
                        ),
                        labelStyle: AppTheme.bodyStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected
                              ? AppColors.teal
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) {
                          // TODO: Update state kategori makanan.
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Tanggal beli (UI mockup)
                  _DatePickerField(
                    label: 'Tanggal beli',
                    valueText: _mockPurchasedDate,
                    icon: Icons.calendar_today_outlined,
                    onTap: () {
                      // TODO: Buka showDatePicker dan update tanggal beli.
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      _PresetDateChip(
                        label: 'Hari ini',
                        onTap: () {
                          // TODO: Set tanggal beli ke hari ini.
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Tanggal kedaluwarsa (UI mockup)
                  _DatePickerField(
                    label: 'Tanggal kedaluwarsa',
                    valueText: _mockExpiryDate,
                    icon: Icons.event_available_outlined,
                    onTap: () {
                      // TODO: Buka showDatePicker dan update tanggal kedaluwarsa.
                    },
                  ),
                  // TODO: Validasi tanggal kedaluwarsa terhadap tanggal beli.
                  // TODO: Tampilkan pesan error dan status perkiraan.
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      _PresetDateChip(
                        label: 'Hari ini',
                        onTap: () {
                          // TODO: Set tanggal kedaluwarsa ke hari ini.
                        },
                      ),
                      _PresetDateChip(
                        label: '+3 hari',
                        onTap: () {
                          // TODO: Set perkiraan kedaluwarsa +3 hari.
                        },
                      ),
                      _PresetDateChip(
                        label: '+7 hari',
                        onTap: () {
                          // TODO: Set perkiraan kedaluwarsa +7 hari.
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // URL foto (UI mockup)
                  const _MockTextField(
                    label: 'URL Foto (opsional)',
                    hintText: 'https://... atau tautan Google Drive',
                    helperText:
                        'Mendukung URL HTTP/HTTPS atau tautan berbagi Google Drive.',
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                  ),
                  // TODO: Validasi URL HTTP/HTTPS.
                  // TODO: Normalisasi tautan Google Drive dan tampilkan
                  // catatan konversi serta pratinjau menggunakan FoodArtwork.
                  const SizedBox(height: AppSpacing.lg),

                  // Catatan kondisi (UI mockup)
                  const _MockTextField(
                    label: 'Catatan kondisi (opsional)',
                    hintText:
                        'Contoh: Sudah dibuka separuh, simpan di rak dingin',
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            const InfoCallout(
              title: 'Tips & Trik Penyimpanan',
              body:
                  'Simpan sayuran hijau dalam wadah kedap udara dengan tisu di bawahnya agar tetap segar lebih lama!',
              icon: Icons.tips_and_updates_outlined,
              tone: InfoCalloutTone.olive,
            ),
            const SizedBox(height: AppSpacing.xl),

            // Tombol aksi (UI mockup)
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).maybePop(false);
                    },
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () {
                      // TODO: Validasi form dan tanggal.
                      // TODO: Panggil state.addFood() atau state.updateFood().
                      // TODO: Tangani loading, ApiException, dan hasil submit.
                    },
                    child: Text(
                      _isEditing ? 'Simpan perubahan' : 'Tambah makanan',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Text field sementara tanpa controller yang dikelola oleh screen.
// TODO: Ganti dengan TitikTextField saat state form sudah diimplementasikan.
class _MockTextField extends StatelessWidget {
  const _MockTextField({
    required this.label,
    required this.hintText,
    this.helperText,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
  });

  final String label;
  final String hintText;
  final String? helperText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTheme.bodyStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          maxLines: maxLines,
          style: AppTheme.bodyStyle(
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            helperMaxLines: 3,
          ),
          onChanged: (_) {
            // TODO: Update state form dan hapus error field terkait.
          },
        ),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.valueText,
    required this.icon,
    required this.onTap,
    this.hasError = false,
  });

  final String label;
  final String valueText;
  final IconData icon;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTheme.bodyStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(
                  color: hasError ? AppColors.dangerFg : AppColors.border,
                  width: hasError ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: 18,
                    color: hasError ? AppColors.dangerFg : AppColors.teal,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      valueText,
                      style: AppTheme.bodyStyle(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetDateChip extends StatelessWidget {
  const _PresetDateChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: AppColors.tealTint,
      side: BorderSide(
        color: AppColors.teal.withValues(alpha: 0.25),
      ),
      labelStyle: AppTheme.bodyStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.teal,
      ),
    );
  }
}
