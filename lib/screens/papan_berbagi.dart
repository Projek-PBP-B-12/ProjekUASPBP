import 'package:flutter/material.dart';

import '../models/penawaran.dart';
import '../services/shared_post_api.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/penawaran_card.dart';
import 'detail_penawaran.dart';
import 'form_penawaran.dart';

class PapanBerbagi extends StatefulWidget {
  const PapanBerbagi({super.key, this.api, this.userId});

  final SharedPostApi? api;
  final int? userId;

  @override
  State<PapanBerbagi> createState() => _PapanBerbagiState();
}

class _PapanBerbagiState extends State<PapanBerbagi> {
  late final SharedPostApi _api = widget.api ?? SharedPostApi();
  final _penawaran = <int, Penawaran>{};
  HalamanPenawaran? _halaman;
  bool _memuat = false;
  String? _pesanGagal;
  bool _gagalMuatLanjutan = false;
  int _nomorMuat = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat({
    bool lanjutan = false,
    bool setelahPerubahan = false,
  }) async {
    final nomorHalaman = lanjutan ? _halaman?.halamanBerikutnya : 1;
    if ((_memuat && !setelahPerubahan) || nomorHalaman == null) return;
    final permintaan = ++_nomorMuat;

    setState(() {
      _memuat = true;
      _pesanGagal = null;
      if (setelahPerubahan) {
        _halaman = null;
        _penawaran.clear();
      }
    });

    try {
      final hasil = await _api.daftar(
        halaman: nomorHalaman,
        pinSebelumnya: lanjutan ? _halaman?.pin : null,
      );
      if (!mounted || permintaan != _nomorMuat) return;
      setState(() {
        if (!lanjutan) _penawaran.clear();
        for (final penawaran in hasil.penawaran) {
          _penawaran[penawaran.id] = penawaran;
        }
        _halaman = hasil;
      });
    } on SharedPostException catch (error) {
      if (!mounted || permintaan != _nomorMuat) return;
      setState(() {
        _pesanGagal = error.pesan;
        _gagalMuatLanjutan = lanjutan;
      });
    } finally {
      if (mounted && permintaan == _nomorMuat) {
        setState(() => _memuat = false);
      }
    }
  }

  Future<void> _bukaDetail(Penawaran penawaran) => _bukaHalaman(
    (context) =>
        DetailPenawaran(api: _api, ringkasan: penawaran, userId: widget.userId),
  );

  Future<void> _bukaForm() =>
      _bukaHalaman((context) => FormPenawaran(api: _api));

  Future<void> _bukaHalaman(WidgetBuilder builder) async {
    final hasil = await Navigator.of(context)
        .push<HasilPenawaran>(MaterialPageRoute(builder: builder));
    if (!mounted || hasil == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(hasil.pesan)));
    await _muat(setelahPerubahan: true);
  }

  @override
  Widget build(BuildContext context) {
    final penawaran = _penawaran.values.toList(growable: false);
    return Scaffold(
      backgroundColor: GayaBerbagi.kanvas,
      appBar: const MainAppBar(title: 'TitikLapar'),
      drawer: LeftDrawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final perBaris = constraints.maxWidth >= 720 ? 2 : 1;
                final jumlahBaris = (penawaran.length / perBaris).ceil();
                return RefreshIndicator(
                  color: GayaBerbagi.utama,
                  onRefresh: _muat,
                  child: ListView.builder(
                    key: const PageStorageKey('papan-berbagi'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                    itemCount: jumlahBaris + 2,
                    itemBuilder: (context, indeks) {
                      if (indeks == 0) return _judulPapan();
                      if (indeks > jumlahBaris) return _bagianBawah();
                      return _barisPenawaran(
                        penawaran,
                        (indeks - 1) * perBaris,
                        perBaris,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _barisPenawaran(List<Penawaran> penawaran, int awal, int jumlah) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var indeks = awal; indeks < awal + jumlah; indeks++) ...[
            if (indeks > awal) const SizedBox(width: 16),
            Expanded(
              child: indeks >= penawaran.length
                  ? const SizedBox.shrink()
                  : PenawaranCard(
                      penawaran: penawaran[indeks],
                      milikSendiri:
                          widget.userId != null &&
                          widget.userId == penawaran[indeks].pemilikId,
                      onOpen: () => _bukaDetail(penawaran[indeks]),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _judulPapan() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Papan Berbagi', style: GayaBerbagi.judul(32)),
      const SizedBox(height: 8),
      const Text(
        'Temukan makanan gratis yang masih layak di area sekitarmu.',
        style: TextStyle(color: GayaBerbagi.sekunder, height: 1.5),
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _bukaForm,
          style: GayaBerbagi.tombol,
          icon: const Icon(Icons.add),
          label: const Text('Buat Penawaran'),
        ),
      ),
      const SizedBox(height: 24),
      if (_halaman case final halaman?) ...[
        Row(
          children: [
            const Icon(Icons.circle, size: 7, color: GayaBerbagi.utama),
            const SizedBox(width: 8),
            Text(
              '${halaman.jumlah} penawaran aktif',
              style: const TextStyle(color: GayaBerbagi.sekunder),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    ],
  );

  Widget _bagianBawah() {
    if (_pesanGagal case final pesan?) {
      return PesanBerbagi(
        pesan: pesan,
        onRetry: () => _muat(lanjutan: _gagalMuatLanjutan),
      );
    }
    if (_memuat) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(
            color: GayaBerbagi.utama,
            semanticsLabel: 'Memuat penawaran',
          ),
        ),
      );
    }
    if (_penawaran.isEmpty) {
      return const PesanBerbagi(pesan: 'Belum ada penawaran aktif.');
    }
    if (_halaman?.halamanBerikutnya != null) {
      return OutlinedButton(
        onPressed: () => _muat(lanjutan: true),
        style: OutlinedButton.styleFrom(
          foregroundColor: GayaBerbagi.utama,
          backgroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: GayaBerbagi.garis),
        ),
        child: const Text('Lihat lebih banyak penawaran'),
      );
    }
    return const SizedBox.shrink();
  }
}
