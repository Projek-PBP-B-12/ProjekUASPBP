import 'package:flutter/material.dart';

import '../../app_routes.dart';
import '../../models/food_item.dart';
import '../../models/penawaran.dart';
import '../../domain/repository_failure.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/editorial_card.dart';
import '../../widgets/food_artwork.dart';
import '../../widgets/left_drawer.dart';
import '../../widgets/main_app_bar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';
import '../form_penawaran.dart';
import 'tambah_makanan.dart';

enum _Urutan {
  kedaluwarsa('Kedaluwarsa terdekat'),
  terjauh('Kedaluwarsa terjauh'),
  nama('Nama A–Z'),
  terbaru('Terbaru');

  const _Urutan(this.label);
  final String label;
}

class MakanankuScreen extends StatefulWidget {
  const MakanankuScreen({
    super.key,
    this.callbacks = const TitikRouteCallbacks(),
  });

  final TitikRouteCallbacks callbacks;

  @override
  State<MakanankuScreen> createState() => _MakanankuScreenState();
}

class _MakanankuScreenState extends State<MakanankuScreen> {
  late final _session = AppStateScope.read(context);
  late final _api = _session.foods;
  late Future<List<FoodItem>> _foods = _api.list();
  final _processing = <String>{};
  String _query = '';
  FoodStatus? _status;
  _Urutan _sort = _Urutan.kedaluwarsa;

  Future<void> _refresh() async {
    final request = _api.list();
    setState(() {
      _foods = request;
    });
    try {
      await request;
    } on ApiException {
      // FutureBuilder menampilkan pesan dan tombol coba lagi.
    }
  }

  Future<void> _openForm([FoodItem? food]) async {
    final edit = widget.callbacks.onEditFood;
    final add = widget.callbacks.onOpenAddFood;
    if (food != null && edit != null) {
      edit(food);
      return;
    }
    if (food == null && add != null) {
      add();
      return;
    }
    final saved = await openAppPage<bool>(
      context,
      food == null
          ? AppRoutes.addFood
          : '${AppRoutes.editFood}/${Uri.encodeComponent(food.id)}',
      extra: food,
      fallback: (_) => TambahMakananScreen(initialItem: food),
    );
    if (saved == true && mounted) await _refresh();
  }

  Future<void> _share(FoodItem food) async {
    if (widget.callbacks.onShareFood case final callback?) {
      callback(food);
      return;
    }
    final result = await openAppPage<HasilPenawaran>(
      context,
      AppRoutes.offerForFood(food.id),
      fallback: (_) => FormPenawaran(
        api: _session.sharedPosts,
        makananAwalId: int.tryParse(food.id),
      ),
    );
    if (result != null && mounted) await _refresh();
  }

  Future<void> _read(FoodItem food) async {
    if (widget.callbacks.onOpenFoodDetail case final callback?) {
      callback(food);
      return;
    }
    await showFoodDetail(context, food);
  }

  Future<void> _update(FoodItem food, Future<void> Function() action) async {
    if (!_processing.add(food.id)) return;
    setState(() {});
    try {
      await action();
      if (mounted) await _refresh();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _processing.remove(food.id));
    }
  }

  Future<void> _confirmDelete(FoodItem food) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus makanan?'),
        content: Text('Hapus ${food.name} beserta penawarannya jika ada?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _update(food, () => _api.delete(food));
    }
  }

  List<FoodItem> _visible(List<FoodItem> foods) =>
      foods.where((food) {
        return (_status == null || food.status == _status) &&
            '${food.name} ${food.category.label}'.toLowerCase().contains(
              _query,
            );
      }).toList()..sort(
        (a, b) => switch (_sort) {
          _Urutan.kedaluwarsa => a.expiresAt.compareTo(b.expiresAt),
          _Urutan.terjauh => b.expiresAt.compareTo(a.expiresAt),
          _Urutan.nama => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          _Urutan.terbaru => b.createdAt.compareTo(a.createdAt),
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    appBar: const MainAppBar(title: 'TitikLapar'),
    drawer: LeftDrawer(),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<FoodItem>>(
          future: _foods,
          builder: (context, snapshot) {
            final foods = _visible(snapshot.data ?? const []);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.pagePadding,
              children: [
                SectionHeader(
                  title: 'Makananku',
                  subtitle: 'Pantau inventori pribadi dan tanggal kedaluwarsa.',
                  trailing: TextButton.icon(
                    onPressed: _openForm,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah'),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari makanan…',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<_Urutan>(
                  initialValue: _sort,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Urutkan'),
                  items: [
                    for (final item in _Urutan.values)
                      DropdownMenuItem(
                        value: item,
                        child: Text(
                          item.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _sort = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final value in <FoodStatus?>[
                      null,
                      ...FoodStatus.values,
                    ])
                      ChoiceChip(
                        label: Text(value?.label ?? 'Semua'),
                        selected: _status == value,
                        showCheckmark: false,
                        visualDensity: VisualDensity.standard,
                        onSelected: (_) => setState(() => _status = value),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(child: CircularProgressIndicator())
                else if (snapshot.hasError) ...[
                  Text(
                    snapshot.error is ApiException
                        ? (snapshot.error! as ApiException).message
                        : 'Makanan gagal dimuat.',
                  ),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Coba lagi'),
                  ),
                ] else if (foods.isEmpty)
                  Text(
                    _query.isEmpty && _status == null
                        ? 'Belum ada makanan.'
                        : 'Tidak ada makanan yang cocok.',
                  )
                else
                  for (final food in foods) ...[
                    _card(food),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _card(FoodItem food) {
    final busy = _processing.contains(food.id);
    return EditorialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _read(food),
            child: FoodArtwork(
              category: food.category,
              photoUrl: food.normalizedPhotoUrl,
              height: 112,
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(food.name),
            subtitle: Text('${food.category.label} · ${food.statusLabel}'),
            onTap: () => _read(food),
            trailing: PopupMenuButton<String>(
              enabled: !busy,
              onSelected: (action) {
                switch (action) {
                  case 'edit':
                    _openForm(food);
                  case 'stored':
                    _update(
                      food,
                      () => _api.changeStatus(food, FoodStatus.stored),
                    );
                  case 'consumed':
                    _update(
                      food,
                      () => _api.changeStatus(food, FoodStatus.consumed),
                    );
                  case 'delete':
                    _confirmDelete(food);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit makanan')),
                if (food.status != FoodStatus.consumed)
                  const PopupMenuItem(
                    value: 'consumed',
                    child: Text('Tandai habis'),
                  ),
                if (food.status != FoodStatus.stored)
                  const PopupMenuItem(
                    value: 'stored',
                    child: Text('Simpan kembali'),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Hapus makanan'),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: food.status.label,
            variant: StatusBadgeVariant.neutral,
          ),
          if (food.status == FoodStatus.stored && !food.isExpired)
            TextButton.icon(
              onPressed: busy ? null : () => _share(food),
              icon: const Icon(Icons.volunteer_activism_outlined),
              label: const Text('Tawarkan'),
            ),
        ],
      ),
    );
  }
}

Future<void> showFoodDetail(BuildContext context, FoodItem food) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              FoodArtwork(
                category: food.category,
                photoUrl: food.normalizedPhotoUrl,
              ),
              const SizedBox(height: AppSpacing.md),
              SectionHeader(
                title: food.name,
                subtitle: '${food.category.label} · ${food.status.label}',
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Tanggal beli: ${food.purchasedLabel}'),
              Text('Kedaluwarsa: ${food.expiresLabel}'),
              if (food.notes.isNotEmpty) Text(food.notes),
            ],
          ),
        ),
      ),
    );
