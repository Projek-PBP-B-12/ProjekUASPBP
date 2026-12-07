import 'dart:async';

import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/penawaran.dart';
import '../services/shared_post_api.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/penawaran_card.dart';
import 'detail_penawaran.dart';
import 'form_penawaran.dart';

class PapanBerbagi extends StatefulWidget {
  const PapanBerbagi({
    super.key,
    this.api,
    this.userId,
    this.onOpenMapForOffer,
  });

  final SharedPostApi? api;
  final int? userId;
  final OfferIdCallback? onOpenMapForOffer;

  @override
  State<PapanBerbagi> createState() => _PapanBerbagiState();
}

class _PapanBerbagiState extends State<PapanBerbagi> {
  static const _jedaPencarian = Duration(milliseconds: 350);
  late final SharedPostApi _api = widget.api ?? SharedPostApi();
  final _kolomCari = TextEditingController();
  final _penawaran = <int, Penawaran>{};
  Timer? _jedaMuat;
  String _kataKunci = '';
  KategoriPenawaran? _kategori;
  bool _milikSaya = false;
  RadiusPenawaran _radius = RadiusPenawaran.dua;
  UrutanPenawaran _urutan = UrutanPenawaran.terdekat;
  bool _jarakTersedia = false;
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

  @override
  void dispose() {
    _jedaMuat?.cancel();
    _kolomCari.dispose();
    super.dispose();
  }

  Future<void> _muat({bool lanjutan = false, bool mulaiUlang = false}) async {
    final nomorHalaman = lanjutan ? _halaman?.halamanBerikutnya : 1;
    if ((_memuat && !mulaiUlang) || nomorHalaman == null) return;
    _jedaMuat?.cancel();
    final permintaan = ++_nomorMuat;

    setState(() {
      _memuat = true;
      _pesanGagal = null;
      if (mulaiUlang) {
        _halaman = null;
        _penawaran.clear();
      }
    });

    try {
      final hasil = await _api.daftar(
        halaman: nomorHalaman,
        kataKunci: _kataKunci,
        kategori: _kategori,
        milikSaya: _milikSaya,
        radius: _radius,
        urutan: _urutan,
        pinSebelumnya: lanjutan ? _halaman?.pin : null,
        masihAktif: () => mounted && permintaan == _nomorMuat,
      );
      if (!mounted || permintaan != _nomorMuat) return;
      setState(() {
        if (!lanjutan) _penawaran.clear();
        for (final penawaran in hasil.penawaran) {
          _penawaran[penawaran.id] = penawaran;
        }
        _halaman = hasil;
        _jarakTersedia = hasil.jarakTersedia;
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

  void _ubahPencarian(String nilai) {
    final kataKunci = nilai.trim();
    if (kataKunci == _kataKunci) return;
    _kataKunci = kataKunci;
    _jedaMuat?.cancel();

    if (_kataKunci.isEmpty) {
      _muat(mulaiUlang: true);
      return;
    }

    // Abaikan hasil permintaan sebelumnya sejak pengguna mulai mengetik.
    _nomorMuat++;
    setState(() {
      _memuat = true;
      _pesanGagal = null;
      _halaman = null;
      _penawaran.clear();
    });
    _jedaMuat = Timer(_jedaPencarian, () => _muat(mulaiUlang: true));
  }

  void _pilihKategori(KategoriPenawaran? kategori) {
    if (_kategori == kategori) return;
    _kategori = kategori;
    _muat(mulaiUlang: true);
  }

  void _pilihTab(int indeks) {
    final milikSaya = indeks == 1;
    if (_milikSaya == milikSaya) return;
    _milikSaya = milikSaya;
    _muat(mulaiUlang: true);
  }

  void _pilihRadius(RadiusPenawaran nilai) {
    if (_radius == nilai) return;
    _radius = nilai;
    _muat(mulaiUlang: true);
  }

  void _pilihUrutan(UrutanPenawaran nilai) {
    if (_urutan == nilai) return;
    _urutan = nilai;
    _muat(mulaiUlang: true);
  }

  Future<void> _bukaDetail(Penawaran penawaran) => _bukaHalaman(
    (context) => DetailPenawaran(
      api: _api,
      ringkasan: penawaran,
      userId: widget.userId,
      onOpenMapForOffer: widget.onOpenMapForOffer,
      onTidakTersedia: () {
        if (mounted) _muat(mulaiUlang: true);
      },
    ),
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
    await _muat(mulaiUlang: true);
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
      const SizedBox(height: 16),
      _filterPenawaran(),
      const SizedBox(height: 16),
      if (_halaman case final halaman?) ...[
        Row(
          children: [
            const Icon(Icons.circle, size: 7, color: GayaBerbagi.utama),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${halaman.jumlah} penawaran aktif',
                style: const TextStyle(color: GayaBerbagi.sekunder),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    ],
  );

  Widget _filterPenawaran() => Column(
    children: [
      TextField(
        key: const ValueKey('cari-penawaran'),
        controller: _kolomCari,
        textInputAction: TextInputAction.search,
        onChanged: _ubahPencarian,
        onSubmitted: (_) {
          if (_jedaMuat?.isActive ?? false) _muat(mulaiUlang: true);
        },
        style: const TextStyle(fontSize: 14, color: GayaBerbagi.teks),
        decoration: InputDecoration(
          hintText: 'Cari makanan atau lokasi…',
          hintStyle: const TextStyle(color: GayaBerbagi.sekunder),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: GayaBerbagi.garis),
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: GayaBerbagi.utama, width: 2),
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          suffixIcon: _kataKunci.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Hapus pencarian',
                  onPressed: () {
                    _kolomCari.clear();
                    _ubahPencarian('');
                  },
                ),
        ),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _chipKategori(null),
            for (final kategori in KategoriPenawaran.values) ...[
              const SizedBox(width: 8),
              _chipKategori(kategori),
            ],
          ],
        ),
      ),
      const SizedBox(height: 8),
      _kontrolJarak(),
      const SizedBox(height: 8),
      DefaultTabController(
        length: 2,
        initialIndex: _milikSaya ? 1 : 0,
        child: TabBar(
          onTap: _pilihTab,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          labelColor: GayaBerbagi.utama,
          unselectedLabelColor: GayaBerbagi.sekunder,
          indicatorColor: GayaBerbagi.utama,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: GayaBerbagi.garis,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: const [
            Tab(child: Text('Semua Penawaran', textAlign: TextAlign.center)),
            Tab(child: Text('Penawaran Saya', textAlign: TextAlign.center)),
          ],
        ),
      ),
    ],
  );

  Widget _kontrolJarak() {
    final radius = _jarakTersedia ? _radius : RadiusPenawaran.semua;
    final urutan = _jarakTersedia ? _urutan : UrutanPenawaran.terbaru;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: PopupMenuButton<RadiusPenawaran>(
                key: const ValueKey('radius-penawaran'),
                enabled: _jarakTersedia,
                tooltip: 'Filter radius',
                initialValue: radius,
                onSelected: _pilihRadius,
                itemBuilder: (context) => [
                  for (final pilihan in RadiusPenawaran.values)
                    PopupMenuItem(value: pilihan, child: Text(pilihan.label)),
                ],
                child: _tombolJarak(
                  ikon: Icons.location_on_outlined,
                  label: radius.label,
                  disorot: radius != RadiusPenawaran.semua,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PopupMenuButton<UrutanPenawaran>(
                key: const ValueKey('urutan-penawaran'),
                enabled: _jarakTersedia,
                tooltip: 'Urutkan penawaran',
                initialValue: urutan,
                onSelected: _pilihUrutan,
                itemBuilder: (context) => [
                  for (final pilihan in UrutanPenawaran.values)
                    PopupMenuItem(value: pilihan, child: Text(pilihan.label)),
                ],
                child: _tombolJarak(ikon: Icons.swap_vert, label: urutan.label),
              ),
            ),
          ],
        ),
        if (!_jarakTersedia && (_halaman?.jumlah ?? 0) > 0) ...[
          const SizedBox(height: 6),
          const Text(
            'Jarak belum tersedia. Periksa lokasi bawaan di Profil.',
            style: TextStyle(fontSize: 12, color: GayaBerbagi.sekunder),
          ),
        ],
      ],
    );
  }

  Widget _tombolJarak({
    required IconData ikon,
    required String label,
    bool disorot = false,
  }) {
    final warna = _jarakTersedia ? GayaBerbagi.utama : GayaBerbagi.sekunder;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: disorot ? const Color(0xFFE1F1EF) : Colors.white,
        border: Border.all(
          color: disorot ? GayaBerbagi.utama : GayaBerbagi.garis,
        ),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 16, color: warna),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: warna,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down, size: 16, color: warna),
        ],
      ),
    );
  }

  Widget _chipKategori(KategoriPenawaran? kategori) {
    final dipilih = _kategori == kategori;
    return ChoiceChip(
      label: Text(kategori?.label ?? 'Semua'),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: dipilih ? Colors.white : GayaBerbagi.sekunder,
      ),
      selected: dipilih,
      selectedColor: GayaBerbagi.utama,
      backgroundColor: Colors.white,
      shape: const StadiumBorder(),
      side: BorderSide(color: dipilih ? GayaBerbagi.utama : GayaBerbagi.garis),
      showCheckmark: false,
      onSelected: (_) => _pilihKategori(kategori),
    );
  }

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
      final dalamRadius = _jarakTersedia && _radius != RadiusPenawaran.semua;
      final pesan = _kataKunci.isNotEmpty || _kategori != null || dalamRadius
          ? 'Tidak ada penawaran yang cocok.'
          : _milikSaya
          ? 'Belum ada penawaran aktif milikmu.'
          : 'Belum ada penawaran aktif.';
      return PesanBerbagi(pesan: pesan);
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
