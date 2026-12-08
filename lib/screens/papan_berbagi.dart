import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/penawaran.dart';
import '../domain/repositories.dart';
import '../domain/repository_failure.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/penawaran_card.dart';
import 'detail_penawaran.dart';
import 'form_penawaran.dart';
import 'peta_berbagi.dart';

class PapanBerbagi extends StatefulWidget {
  const PapanBerbagi({
    super.key,
    this.api,
    this.userId,
    this.onOpenMapForOffer,
  });

  final SharedPostRepository? api;
  final int? userId;
  final OfferIdCallback? onOpenMapForOffer;

  @override
  State<PapanBerbagi> createState() => _PapanBerbagiState();
}

class _PapanBerbagiState extends State<PapanBerbagi> {
  static const _jedaPencarian = Duration(milliseconds: 350);
  static const _ukuranHalaman = 6;
  late final AppState? _session = AppStateScope.maybeRead(context);
  late final SharedPostRepository _api =
      widget.api ?? AppStateScope.read(context).sharedPosts;
  int? get _userId => widget.userId ?? _session?.userId;
  final _kolomCari = TextEditingController();
  final _penawaran = <int, Penawaran>{};
  final _diproses = <int>{};
  Timer? _jedaMuat;
  String _kataKunci = '';
  KategoriPenawaran? _kategori;
  bool _milikSaya = false;
  RadiusPenawaran _radius = RadiusPenawaran.dua;
  UrutanPenawaran _urutan = UrutanPenawaran.terdekat;
  bool _jarakTersedia = false;
  bool _pinGagal = false;
  bool _dariCache = false;
  int _batasTampil = _ukuranHalaman;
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
        _batasTampil = _ukuranHalaman;
        _pinGagal = false;
        _dariCache = false;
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
        if (!lanjutan) {
          _pinGagal = hasil.pinGagal;
          _dariCache = hasil.dariCache;
        }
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

  void _tampilkanLanjutan() {
    setState(() => _batasTampil += _ukuranHalaman);
    if (_penawaran.length < _batasTampil) _muat(lanjutan: true);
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
    AppRoutes.offerDetail(penawaran.id),
    (context) => DetailPenawaran(
      api: _api,
      ringkasan: penawaran,
      userId: _userId,
      onOpenMapForOffer:
          widget.onOpenMapForOffer ?? (_session == null ? null : _bukaPeta),
      onTidakTersedia: _segarkanPapan,
    ),
    extra: OfferRoutePreview(penawaran, onUnavailable: _segarkanPapan),
  );

  void _segarkanPapan() {
    if (mounted) _muat(mulaiUlang: true);
  }

  Future<void> _bukaPeta(String offerId) async {
    await openAppPage<void>(
      context,
      AppRoutes.focusOnMap(offerId),
      fallback: (_) => PetaBerbagi(focusOfferId: offerId),
    );
    if (mounted) await _muat(mulaiUlang: true);
  }

  Future<void> _bukaForm() =>
      _bukaHalaman(AppRoutes.createOffer, (_) => FormPenawaran(api: _api));

  Future<void> _bukaHalaman(
    String path,
    WidgetBuilder builder, {
    Object? extra,
  }) async {
    final hasil = await openAppPage<HasilPenawaran>(
      context,
      path,
      extra: extra,
      fallback: builder,
    );
    if (!mounted || hasil == null) return;
    await _setelahPerubahan(hasil);
  }

  Future<void> _ubahPenawaran(
    Penawaran penawaran, {
    required bool hapus,
  }) async {
    if (_diproses.contains(penawaran.id)) return;
    final setuju = await konfirmasiAksiPenawaran(
      context,
      penawaran,
      hapus: hapus,
    );
    if (!mounted || setuju != true || _diproses.contains(penawaran.id)) return;

    final sebelum = _penawaran.entries.toList(growable: false);
    final halamanSebelum = _halaman;
    final permintaanSaatAksi = _nomorMuat;
    setState(() {
      _diproses.add(penawaran.id);
      _penawaran.remove(penawaran.id);
      if (_halaman case final halaman?) {
        _halaman = halaman.salin(
          jumlah: halaman.jumlah > 0 ? halaman.jumlah - 1 : 0,
        );
      }
    });
    try {
      if (hapus) {
        await _api.hapus(penawaran.id);
      } else {
        await _api.selesaikan(penawaran.id);
      }
      if (!mounted) return;
      await _setelahPerubahan(
        hapus ? HasilPenawaran.dihapus : HasilPenawaran.diambil,
      );
    } on SharedPostException catch (error) {
      if (mounted) {
        setState(() {
          if (permintaanSaatAksi == _nomorMuat) {
            _penawaran
              ..clear()
              ..addEntries(sebelum);
            _halaman = halamanSebelum;
          }
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.pesan)));
      }
    } finally {
      if (mounted) setState(() => _diproses.remove(penawaran.id));
    }
  }

  Future<void> _setelahPerubahan(HasilPenawaran hasil) async {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(hasil.pesan)));
    await _muat(mulaiUlang: true);
  }

  @override
  Widget build(BuildContext context) {
    final penawaran = _penawaran.values.take(_batasTampil).toList();
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const MainAppBar(title: 'TitikLapar'),
      drawer: LeftDrawer(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final lebar = GayaBerbagi.layoutLebar(
              context,
              constraints.maxWidth,
            );
            final jumlahBaris = lebar
                ? (penawaran.length + 1) ~/ 2
                : penawaran.length;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: lebar ? 1080 : 560),
                child: RefreshIndicator(
                  color: AppColors.teal,
                  onRefresh: () => _muat(mulaiUlang: true),
                  child: ListView.builder(
                    key: const PageStorageKey('papan-berbagi'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    itemCount: jumlahBaris + 2,
                    itemBuilder: (context, indeks) {
                      if (indeks == 0) return _judulPapan();
                      if (indeks > jumlahBaris) return _bagianBawah();
                      if (!lebar) return _kartu(penawaran[indeks - 1]);
                      final pertama = (indeks - 1) * 2;
                      final kedua = pertama + 1;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _kartu(penawaran[pertama])),
                          const SizedBox(width: 16),
                          Expanded(
                            child: kedua < penawaran.length
                                ? _kartu(penawaran[kedua])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _kartu(Penawaran item) {
    final menunggu = _diproses.contains(item.id);
    final sendiri = _userId != null && _userId == item.pemilikId;
    return Padding(
      key: ValueKey(item.id),
      padding: const EdgeInsets.only(bottom: 10),
      child: PenawaranCard(
        penawaran: item,
        milikSendiri: sendiri,
        onOpen: menunggu ? null : () => _bukaDetail(item),
        onTandai: sendiri && !menunggu
            ? () => _ubahPenawaran(item, hapus: false)
            : null,
        onEdit: sendiri && !menunggu
            ? () => _bukaHalaman(
                AppRoutes.offerEdit(item.id),
                (_) => FormPenawaran(api: _api, penawaran: item),
                extra: item,
              )
            : null,
        onHapus: sendiri && !menunggu
            ? () => _ubahPenawaran(item, hapus: true)
            : null,
      ),
    );
  }

  Widget _judulPapan() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Text('Papan Berbagi', style: GayaBerbagi.judul(24))),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _bukaForm,
            style: GayaBerbagi.tombolKecil,
            child: const Text('+ Tawarkan'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        'Yang berlebih di kosmu, mungkin dibutuhkan di sebelah.',
        style: GayaBerbagi.isi(warna: AppColors.textSecondary),
      ),
      const SizedBox(height: 10),
      _kolomPencarian(),
      const SizedBox(height: 10),
      _kontrolJarak(),
      const SizedBox(height: 8),
      _kategoriMakanan(),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _tab(
              0,
              _milikSaya || _halaman == null
                  ? 'Semua Penawaran'
                  : 'Semua Penawaran (${_halaman!.jumlah})',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _tab(1, 'Penawaran Saya')),
        ],
      ),
      const SizedBox(height: 12),
      AnimatedSize(
        duration: GayaBerbagi.durasiAnimasi(context),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _dariCache && _penawaran.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PesanBerbagi(
                  pesan: 'Menampilkan data tersimpan (offline).',
                  onRetry: () => _muat(mulaiUlang: true),
                ),
              )
            : _pinGagal && _penawaran.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PesanBerbagi(
                  pesan: 'Foto dan jarak penawaran gagal dimuat.',
                  onRetry: () => _muat(mulaiUlang: true),
                ),
              )
            : const SizedBox.shrink(),
      ),
    ],
  );

  Widget _tab(int indeks, String label) {
    final aktif = _milikSaya == (indeks == 1);
    const padding = EdgeInsets.symmetric(horizontal: 14);
    return Semantics(
      key: ValueKey('tab-penawaran-$indeks'),
      selected: aktif,
      child: aktif
          ? FilledButton(
              style: GayaBerbagi.tombolKecil.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(0, 32)),
                padding: const WidgetStatePropertyAll(padding),
              ),
              onPressed: () => _pilihTab(indeks),
              child: Text(label, textAlign: TextAlign.center),
            )
          : OutlinedButton(
              style: GayaBerbagi.tombolGaris(
                tinggi: 32,
                ukuranTeks: 11,
                padding: padding,
              ),
              onPressed: () => _pilihTab(indeks),
              child: Text(label, textAlign: TextAlign.center),
            ),
    );
  }

  Widget _kolomPencarian() {
    const radius = BorderRadius.all(Radius.circular(AppSpacing.radiusPill));
    const batas = OutlineInputBorder(
      borderSide: BorderSide(color: AppColors.border),
      borderRadius: radius,
    );

    return TextField(
      key: const ValueKey('cari-penawaran'),
      controller: _kolomCari,
      textInputAction: TextInputAction.search,
      textAlignVertical: TextAlignVertical.center,
      onChanged: _ubahPencarian,
      onSubmitted: (_) {
        if (_jedaMuat?.isActive ?? false) _muat(mulaiUlang: true);
      },
      style: GayaBerbagi.isi(),
      decoration: InputDecoration(
        constraints: const BoxConstraints(minHeight: 38),
        hintText: 'Cari makanan atau area…',
        hintStyle: GayaBerbagi.isi(warna: AppColors.textSecondary),
        prefixIcon: Center(
          widthFactor: 1,
          child: GayaBerbagi.ikon('search', 15),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 36),
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: batas,
        enabledBorder: batas,
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.teal, width: 1.5),
          borderRadius: radius,
        ),
        suffixIconConstraints: const BoxConstraints(
          minWidth: 36,
          minHeight: 36,
        ),
        suffixIcon: _kataKunci.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 17),
                tooltip: 'Hapus pencarian',
                padding: EdgeInsets.zero,
                onPressed: () {
                  _kolomCari.clear();
                  _ubahPencarian('');
                },
              ),
      ),
    );
  }

  Widget _kategoriMakanan() {
    final perilaku = ScrollConfiguration.of(context);
    return ScrollConfiguration(
      behavior: perilaku.copyWith(
        dragDevices: {...perilaku.dragDevices, PointerDeviceKind.mouse},
      ),
      child: SingleChildScrollView(
        key: const ValueKey('kategori-penawaran'),
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _chipKategori(null),
            for (final kategori in {
              KategoriPenawaran.buah,
              KategoriPenawaran.sayuran,
              KategoriPenawaran.serealia,
              ...KategoriPenawaran.values,
            }) ...[const SizedBox(width: 6), _chipKategori(kategori)],
          ],
        ),
      ),
    );
  }

  Widget _kontrolJarak() {
    final radius = _jarakTersedia ? _radius : RadiusPenawaran.semua;
    final urutan = _jarakTersedia ? _urutan : UrutanPenawaran.terbaru;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            PopupMenuButton<RadiusPenawaran>(
              key: const ValueKey('radius-penawaran'),
              enabled: _jarakTersedia,
              tooltip: 'Filter radius',
              initialValue: radius,
              onSelected: _pilihRadius,
              itemBuilder: (context) => [
                for (final pilihan in RadiusPenawaran.values)
                  PopupMenuItem(value: pilihan, child: Text(pilihan.label)),
              ],
              child: _pilihanJarak(radius.label, Icons.radar_outlined),
            ),
            PopupMenuButton<UrutanPenawaran>(
              key: const ValueKey('urutan-penawaran'),
              enabled: _jarakTersedia,
              tooltip: 'Urutkan penawaran',
              initialValue: urutan,
              onSelected: _pilihUrutan,
              itemBuilder: (context) => [
                for (final pilihan in UrutanPenawaran.values)
                  PopupMenuItem(value: pilihan, child: Text(pilihan.label)),
              ],
              child: _pilihanJarak(urutan.label, Icons.sort_rounded),
            ),
          ],
        ),
        if (!_jarakTersedia && !_pinGagal && (_halaman?.jumlah ?? 0) > 0) ...[
          const SizedBox(height: 6),
          Text(
            'Jarak belum tersedia. Periksa lokasi bawaan di Profil.',
            style: GayaBerbagi.isi(ukuran: 11, warna: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  Widget _pilihanJarak(String label, IconData icon) {
    final warna = _jarakTersedia ? AppColors.tealDark : AppColors.textSecondary;
    return Ink(
      decoration: BoxDecoration(
        color: _jarakTersedia ? AppColors.tealTint : AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: warna),
          const SizedBox(width: 6),
          Text(
            label,
            style: GayaBerbagi.isi(warna: warna, bobot: FontWeight.w600),
          ),
          const SizedBox(width: 4),
          Icon(Icons.expand_more_rounded, size: 16, color: warna),
        ],
      ),
    );
  }

  Widget _chipKategori(KategoriPenawaran? kategori) {
    final dipilih = _kategori == kategori;
    final label = kategori == KategoriPenawaran.serealia
        ? 'Biji & Roti'
        : kategori?.label ?? 'Semua';
    return ChoiceChip(
      label: Text(label),
      labelStyle: GayaBerbagi.isi(
        warna: dipilih ? AppColors.surface : AppColors.textPrimary,
        bobot: dipilih ? FontWeight.w600 : FontWeight.w500,
      ).copyWith(height: 1.25, letterSpacing: 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      labelPadding: EdgeInsets.zero,
      selected: dipilih,
      selectedColor: AppColors.teal,
      backgroundColor: AppColors.surface,
      shape: const StadiumBorder(),
      side: dipilih
          ? BorderSide.none
          : const BorderSide(color: AppColors.border),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      // Bingkai 1 dp menambah tinggi kategori tidak aktif dari 27 ke 29 dp.
      visualDensity: const VisualDensity(vertical: -2.5),
      onSelected: (_) => _pilihKategori(kategori),
    );
  }

  Widget _bagianBawah() {
    final Widget isi;
    if (_pesanGagal case final pesan?) {
      isi = SizedBox(
        key: ValueKey(('gagal', pesan)),
        width: double.infinity,
        child: PesanBerbagi(
          pesan: pesan,
          onRetry: () => _muat(lanjutan: _gagalMuatLanjutan),
        ),
      );
    } else if (_memuat) {
      isi = const Padding(
        key: ValueKey('memuat'),
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(
            color: GayaBerbagi.utama,
            semanticsLabel: 'Memuat penawaran',
          ),
        ),
      );
    } else if (_penawaran.isEmpty) {
      final dalamRadius = _jarakTersedia && _radius != RadiusPenawaran.semua;
      final pesan = _kataKunci.isNotEmpty || _kategori != null || dalamRadius
          ? 'Tidak ada penawaran yang cocok.'
          : _milikSaya
          ? 'Belum ada penawaran aktif milikmu.'
          : 'Belum ada penawaran aktif.';
      isi = SizedBox(
        key: ValueKey(('kosong', pesan)),
        width: double.infinity,
        child: PesanBerbagi(pesan: pesan),
      );
    } else if (_penawaran.length > _batasTampil ||
        _halaman?.halamanBerikutnya != null) {
      isi = SizedBox(
        key: const ValueKey('lanjutan'),
        width: double.infinity,
        child: OutlinedButton(
          onPressed: _tampilkanLanjutan,
          style: GayaBerbagi.tombolGaris(
            tinggi: 34,
            warna: AppColors.teal,
            ukuranTeks: 12,
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: const Text('Lihat lebih banyak penawaran'),
        ),
      );
    } else {
      isi = const SizedBox.shrink(key: ValueKey('selesai'));
    }

    return AnimatedSwitcher(
      duration: GayaBerbagi.durasiAnimasi(context),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: isi,
    );
  }
}
