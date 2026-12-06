// Flutter Imports
import 'package:flutter/material.dart';

// Model & Service Imports
import 'package:projekuaspbp/models/notification.dart';
import 'package:projekuaspbp/services/notification_dummy.dart';

// Widget Imports
import 'package:projekuaspbp/widgets/left_drawer.dart';
import 'package:projekuaspbp/widgets/main_app_bar.dart';

class Notifikasi extends StatefulWidget {
  const Notifikasi({super.key});

  @override
  State<Notifikasi> createState() => _NotifikasiState();
}

class _NotifikasiState extends State<Notifikasi> {
  // Disimpan di sini agar data hanya diambil sekali, bukan setiap build().
  late Future<List<AppNotification>> _notifikasiFuture;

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

          final daftar = snapshot.data ?? const <AppNotification>[];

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

          // 4. Ada data: tampilkan daftar (sementara memakai ListTile)
          return RefreshIndicator(
            onRefresh: _muatUlang,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: daftar.length,
              itemBuilder: (context, index) {
                final notifikasi = daftar[index];
                return ListTile(
                  title: Text(notifikasi.title),
                  subtitle: Text(notifikasi.categoryLabel),
                  trailing: Text(
                    notifikasi.isRead ? 'Sudah dibaca' : 'Belum dibaca',
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
