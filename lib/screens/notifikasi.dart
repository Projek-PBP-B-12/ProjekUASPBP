// Flutter Imports
import 'package:flutter/material.dart';

// Model & Service Imports
import 'package:projekuaspbp/models/notification.dart';
import 'package:projekuaspbp/services/notification_dummy.dart';

// Widget Imports
import 'package:projekuaspbp/widgets/left_drawer.dart';
import 'package:projekuaspbp/widgets/main_app_bar.dart';
import 'package:projekuaspbp/widgets/notification_card.dart';
import 'package:projekuaspbp/widgets/section_header.dart';
import 'package:projekuaspbp/widgets/status_badge.dart';

//Theme Imports
import 'package:projekuaspbp/theme/app_spacing.dart';

class Notifikasi extends StatefulWidget {
  const Notifikasi({super.key});

  @override
  State<Notifikasi> createState() => _NotifikasiState();
}

class _NotifikasiState extends State<Notifikasi> {
  // Disimpan di sini agar data hanya diambil sekali, bukan setiap build().
  late Future<List<AppNotification>> _notifikasiFuture;
  bool _hanyaBelumDibaca = false;

  // ID notifikasi yang sudah ditandai dibaca di HP.
  // Sementara (belum ada login); nanti ditambah pemanggilan
  // POST /api/notifications/{id}/read/ di _tandaiDibaca.
  final Set<String> _dibacaLokal = {};
  void _tandaiDibaca(AppNotification notifikasi) {
    setState(() => _dibacaLokal.add(notifikasi.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Notifikasi ditandai sudah dibaca.')),
      );
  }

  @override
  void initState() {
    super.initState();
    _notifikasiFuture = ambilNotifikasiContoh();
  }

  // Dipanggil saat tombol "Coba lagi" ditekan atau layar ditarik ke bawah.
  Future<void> _muatUlang() async {
    final future = ambilNotifikasiContoh();
    setState(() {
      _notifikasiFuture = future;
    });
    await future;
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
                    const Text(
                      'Gagal memuat notifikasi.',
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
              .map(
                (n) =>
                    _dibacaLokal.contains(n.id) ? n.copyWith(isRead: true) : n,
              )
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
                    onTandaiDibaca: () => _tandaiDibaca(notifikasi),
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
