// Flutter Imports
import 'package:flutter/material.dart';

// Model & Service Imports
import 'package:projekuaspbp/models/notification.dart';
import 'package:projekuaspbp/services/api_client.dart';
import 'package:projekuaspbp/services/food_api.dart';
import 'package:projekuaspbp/services/notification_api.dart';
import 'package:projekuaspbp/state/app_state.dart';

// Widget Imports
import 'package:projekuaspbp/widgets/left_drawer.dart';
import 'package:projekuaspbp/widgets/main_app_bar.dart';
import 'package:projekuaspbp/widgets/notification_card.dart';
import 'package:projekuaspbp/widgets/section_header.dart';
import 'package:projekuaspbp/widgets/status_badge.dart';

//Theme Imports
import 'package:projekuaspbp/theme/app_spacing.dart';

import 'makananku/makananku.dart';

class Notifikasi extends StatefulWidget {
  const Notifikasi({super.key});

  @override
  State<Notifikasi> createState() => _NotifikasiState();
}

class _NotifikasiState extends State<Notifikasi> {
  late final _client = AppStateScope.read(context).apiClient;
  late final _api = NotificationApi(_client);
  late Future<List<AppNotification>> _notifikasiFuture = _api
      .getNotifications();
  bool _hanyaBelumDibaca = false;

  final _sedangDitandai = <String>{};
  final _dibaca = <String, AppNotification>{};

  Future<void> _tandaiDibaca(AppNotification notifikasi) async {
    if (!_sedangDitandai.add(notifikasi.id)) return;
    setState(() {});
    try {
      final updated = await _api.markRead(notifikasi.id);
      if (mounted) setState(() => _dibaca[updated.id] = updated);
    } on ApiException catch (error) {
      if (mounted) _pesan(error.message);
    } finally {
      if (mounted) setState(() => _sedangDitandai.remove(notifikasi.id));
    }
  }

  void _pesan(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _bukaMakanan(String id) async {
    try {
      final food = await FoodApi(_client).detail(id);
      if (mounted) await showFoodDetail(context, food);
    } on ApiException catch (error) {
      if (mounted) _pesan(error.message);
    }
  }

  // Dipanggil saat tombol "Coba lagi" ditekan atau layar ditarik ke bawah.
  Future<void> _muatUlang() async {
    final future = _api.getNotifications();
    setState(() {
      _notifikasiFuture = future;
    });
    try {
      await future;
    } on ApiException {
      // FutureBuilder menampilkan error dan tombol coba lagi.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainAppBar(title: 'Notifikasi'),
      drawer: LeftDrawer(),
      body: FutureBuilder<List<AppNotification>>(
        future: _notifikasiFuture,
        builder: (context, snapshot) {
          // 1. Sedang memuat
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Gagal memuat
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snapshot.error is ApiException
                          ? (snapshot.error! as ApiException).message
                          : 'Gagal memuat notifikasi.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final daftar = (snapshot.data ?? const <AppNotification>[])
              .map((n) => _dibaca[n.id] ?? n)
              .toList();

          // 3. Berhasil tapi kosong
          if (daftar.isEmpty) {
            return RefreshIndicator(
              onRefresh: _muatUlang,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  Center(
                    child: Text(
                      'Belum ada notifikasi',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Pengingat tentang makananmu akan muncul di sini.',
                    ),
                  ),
                ],
              ),
            );
          }

          // 4. Ada data: header + kartu notifikasi
          final jumlahBelumDibaca = daftar.where((n) => !n.isRead).length;
          final ditampilkan = _hanyaBelumDibaca
              ? daftar.where((n) => !n.isRead).toList()
              : daftar;
          return RefreshIndicator(
            onRefresh: _muatUlang,
            child: ListView(
              padding: AppSpacing.pagePadding,
              children: [
                SectionHeader(
                  title: 'Notifikasi',
                  subtitle: 'Pengingat tentang makananmu. Keputusan tetap ada padamu.',
                  trailing: StatusBadge(
                    label: '$jumlahBelumDibaca belum dibaca',
                    variant: jumlahBelumDibaca > 0
                        ? StatusBadgeVariant.info
                        : StatusBadgeVariant.neutral,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: !_hanyaBelumDibaca,
                      onSelected: (_) =>
                          setState(() => _hanyaBelumDibaca = false),
                    ),
                    ChoiceChip(
                      label: const Text('Belum dibaca'),
                      selected: _hanyaBelumDibaca,
                      onSelected: (_) =>
                          setState(() => _hanyaBelumDibaca = true),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (ditampilkan.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                    child: Center(child: Text('Semua pengingat sudah dibaca')),
                  ),
                for (final notifikasi in ditampilkan) ...[
                  NotificationCard(
                    notifikasi: notifikasi,
                    onTandaiDibaca: _sedangDitandai.contains(notifikasi.id)
                        ? null
                        : () => _tandaiDibaca(notifikasi),
                  ),
                  if (notifikasi.foodItemId case final id?)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _bukaMakanan(id),
                        child: const Text('Lihat makanan'),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                ],
                //catatan di bawah
                const Text(
                  'Status "Belum dibaca" menunjukkan pesan baru. '
                  'Membuka pesan tidak mengubah status makanan.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
