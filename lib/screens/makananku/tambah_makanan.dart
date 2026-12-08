import '../../theme/food_category_icon.dart';

import 'package:flutter/material.dart';

import '../../models/food_item.dart';
import '../../domain/repository_failure.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/editorial_card.dart';
import '../../widgets/food_artwork.dart';
import '../../widgets/section_header.dart';

class TambahMakananScreen extends StatefulWidget {
  const TambahMakananScreen({super.key, this.initialItem});

  final FoodItem? initialItem;

  @override
  State<TambahMakananScreen> createState() => _TambahMakananScreenState();
}

class _TambahMakananScreenState extends State<TambahMakananScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialItem?.name);
  late final _photo = TextEditingController(text: widget.initialItem?.imageUrl);
  late FoodCategory _category =
      widget.initialItem?.category ?? FoodCategory.vegetable;
  late DateTime _purchase =
      widget.initialItem?.purchasedAt ?? DateUtils.dateOnly(DateTime.now());
  late DateTime _expiry = widget.initialItem?.expiresAt ?? _purchase;
  bool _saving = false;
  String? _error;
  Map<String, List<String>> _fields = const {};

  @override
  void dispose() {
    _name.dispose();
    _photo.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool purchase}) async {
    final initial = purchase ? _purchase : _expiry;
    final first = purchase ? DateTime(1900) : _purchase;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(DateTime.now().year + 100, 12, 31),
    );
    if (selected == null || !mounted) return;
    if (purchase) {
      _setPurchase(selected);
    } else {
      setState(() => _expiry = selected);
    }
  }

  void _setPurchase(DateTime date) => setState(() {
    _purchase = date;
    if (_expiry.isBefore(date)) _expiry = date;
  });

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final name = _name.text.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    final model = FoodItem(
      id: widget.initialItem?.id ?? '',
      name: name,
      category: _category,
      purchasedAt: _purchase,
      expiresAt: _expiry,
      imageUrl: _photo.text.trim(),
    );
    final api = AppStateScope.read(context).foods;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
      _fields = const {};
    });
    try {
      await api.save(model);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _fields = error.fieldErrors;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initialItem != null;
    final title = editing ? 'Edit Makanan' : 'Tambah Makanan';
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: AppSpacing.pagePadding,
              children: [
                SectionHeader(
                  title: title,
                  subtitle:
                      'Catat kategori, tanggal kedaluwarsa, dan foto opsional.',
                ),
                const SizedBox(height: AppSpacing.lg),
                EditorialCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _name,
                        enabled: !_saving,
                        maxLength: 150,
                        decoration: InputDecoration(
                          labelText: 'Nama makanan',
                          hintText: 'Contoh: Bayam segar',
                          errorText: _fields['name']?.first,
                        ),
                        validator: (value) =>
                            (value ?? '')
                                .replaceAll(RegExp(r'<[^>]*>'), '')
                                .trim()
                                .isEmpty
                            ? 'Masukkan nama makanan.'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text('Kategori'),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final category in FoodCategory.values)
                            ChoiceChip(
                              avatar: Icon(category.icon, size: 16),
                              label: Text(category.label),
                              selected: _category == category,
                              showCheckmark: false,
                              visualDensity: VisualDensity.standard,
                              onSelected: _saving
                                  ? null
                                  : (_) => setState(() => _category = category),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _dateTile(
                        'Tanggal beli',
                        _purchase,
                        Icons.calendar_today_outlined,
                        () => _pickDate(purchase: true),
                      ),
                      ActionChip(
                        label: const Text('Hari ini'),
                        onPressed: _saving
                            ? null
                            : () => _setPurchase(
                                DateUtils.dateOnly(DateTime.now()),
                              ),
                      ),
                      _dateTile(
                        'Tanggal kedaluwarsa',
                        _expiry,
                        Icons.event_available_outlined,
                        () => _pickDate(purchase: false),
                      ),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (final days in [0, 3, 7])
                            ActionChip(
                              label: Text(
                                days == 0 ? 'Hari ini' : '+$days hari',
                              ),
                              onPressed: _saving
                                  ? null
                                  : () {
                                      final now = DateTime.now();
                                      final date = DateTime(
                                        now.year,
                                        now.month,
                                        now.day + days,
                                      );
                                      setState(
                                        () => _expiry = date.isBefore(_purchase)
                                            ? _purchase
                                            : date,
                                      );
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _photo,
                        enabled: !_saving,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: 'URL foto (opsional)',
                          hintText: 'https://…',
                          helperText: 'Gunakan URL gambar langsung atau tautan Google Drive yang dapat dibuka publik.',
                          helperMaxLines: 2,
                          errorText: _fields['image_url']?.first,
                        ),
                        validator: (value) =>
                            (value ?? '').trim().isNotEmpty &&
                                normalizePhotoUrl(value) == null
                            ? 'Gunakan URL HTTP atau HTTPS yang valid.'
                            : null,
                        onChanged: (_) => setState(() {}),
                      ),
                      if (normalizePhotoUrl(_photo.text) case final url?) ...[
                        const SizedBox(height: AppSpacing.md),
                        FoodArtwork(
                          category: _category,
                          photoUrl: url,
                          height: 110,
                        ),
                      ],
                    ],
                  ),
                ),
                if (_error case final message?) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? 'Menyimpan…'
                        : editing
                        ? 'Simpan perubahan'
                        : 'Tambah makanan',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateTile(
    String label,
    DateTime date,
    IconData icon,
    VoidCallback onTap,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(formatIndonesianDate(date)),
    trailing: const Icon(Icons.edit_calendar_outlined),
    onTap: _saving ? null : onTap,
  );
}
