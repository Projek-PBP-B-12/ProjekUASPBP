import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/food_item.dart';
import '../models/penawaran.dart';
import '../domain/repositories.dart';
import '../domain/repository_failure.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/editorial_card.dart';
import '../widgets/info_callout.dart';
import '../widgets/penawaran_card.dart';
import 'lokasi_tersimpan.dart';

typedef _PilihanForm = ({
  List<PilihanPenawaran> makanan,
  List<PilihanPenawaran> lokasi,
});

class FormPenawaran extends StatefulWidget {
  const FormPenawaran({
    super.key,
    required this.api,
    this.penawaran,
    this.makananAwalId,
  });

  final SharedPostRepository api;
  final Penawaran? penawaran;
  final int? makananAwalId;

  @override
  State<FormPenawaran> createState() => _FormPenawaranState();
}

class _FormPenawaranState extends State<FormPenawaran> {
  final _formKey = GlobalKey<FormState>();
  late final _petunjuk = TextEditingController(
    text: widget.penawaran?.petunjuk,
  );
  late Future<_PilihanForm> _pilihan = _muatPilihan();
  late int? _lokasiId =
      widget.penawaran?.lokasiId ??
      int.tryParse(AppStateScope.maybeRead(context)?.defaultLocation?.id ?? '');
  int? _makananId;
  bool _menyimpan = false;
  String? _pesanGagal;
  Map<String, String> _kesalahanKolom = {};

  bool get _edit => widget.penawaran != null;

  Future<_PilihanForm> _muatPilihan() async {
    final [lokasi, makanan] = await Future.wait([
      widget.api.pilihanLokasi(),
      if (_edit)
        Future.value(<PilihanPenawaran>[])
      else
        widget.api.pilihanMakanan(),
    ]);
    if (!_edit &&
        _makananId == null &&
        makanan.any((item) => item.id == widget.makananAwalId)) {
      _makananId = widget.makananAwalId;
    }
    if (_lokasiId != null && !lokasi.any((item) => item.id == _lokasiId)) {
      _lokasiId = null;
    }
    return (makanan: makanan, lokasi: lokasi);
  }

  @override
  void dispose() {
    _petunjuk.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_menyimpan || !_formKey.currentState!.validate()) return;
    final lokasiId = _lokasiId!;
    final penawaran = widget.penawaran;
    final petunjuk = _petunjuk.text.trim();
    setState(() {
      _menyimpan = true;
      _pesanGagal = null;
      _kesalahanKolom.clear();
    });
    try {
      if (penawaran == null) {
        await widget.api.buat(
          makananId: _makananId!,
          lokasiId: lokasiId,
          petunjuk: petunjuk,
        );
      } else {
        await widget.api.ubah(
          penawaran.id,
          lokasiId: lokasiId,
          petunjuk: petunjuk,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(
          penawaran == null ? HasilPenawaran.dibuat : HasilPenawaran.diubah,
        );
      }
    } on SharedPostException catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanGagal = error.pesan;
        _kesalahanKolom = Map.of(error.kesalahanKolom);
      });
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final judul = _edit ? 'Edit Penawaran' : 'Buat Penawaran';
    return PopScope(
      canPop: !_menyimpan,
      child: Scaffold(
        appBar: GayaBerbagi.appBar(context, judul, bisaKembali: !_menyimpan),
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: FutureBuilder<_PilihanForm>(
                future: _pilihan,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.teal,
                        semanticsLabel: 'Memuat pilihan penawaran',
                      ),
                    );
                  }
                  final error = snapshot.error;
                  if (error != null) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: PesanBerbagi(
                        pesan: error is SharedPostException
                            ? error.pesan
                            : 'Pilihan formulir gagal dimuat.',
                        onRetry: () {
                          final pilihan = _muatPilihan();
                          setState(() {
                            _pilihan = pilihan;
                          });
                        },
                      ),
                    );
                  }
                  return _isiForm(snapshot.requireData);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _kelolaLokasi() async {
    await openAppPage<void>(
      context,
      '${AppRoutes.locations}?manage=1',
      fallback: (_) => const LokasiTersimpan(tampilkanDrawer: false),
    );
    if (!mounted) return;
    final pilihan = _muatPilihan();
    final bawaanBaru = int.tryParse(
      AppStateScope.maybeRead(context)?.defaultLocation?.id ?? '',
    );
    setState(() {
      _lokasiId ??= bawaanBaru;
      _pilihan = pilihan;
    });
  }

  Widget _isiForm(_PilihanForm pilihan) {
    final bisaDisimpan =
        !_menyimpan &&
        (_edit || pilihan.makanan.isNotEmpty) &&
        pilihan.lokasi.isNotEmpty;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        Text(
          _edit
              ? 'Perbarui lokasi atau petunjuk pengambilan.'
              : 'Pilih makanan dan lokasi tersimpan milikmu.',
          style: GayaBerbagi.isi(warna: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        EditorialCard(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          showShadow: false,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Makanan yang dibagikan'),
                if (widget.penawaran case final penawaran?)
                  InputDecorator(
                    decoration: _dekorasi('food_item'),
                    child: Text(
                      penawaran.namaMakanan,
                      style: GayaBerbagi.isi(),
                    ),
                  )
                else ...[
                  _dropdown(
                    kolom: 'food_item',
                    label: 'Makanan',
                    pilihan: pilihan.makanan,
                    id: _makananId,
                    jikaKosong:
                        'Belum ada makanan tersimpan yang bisa dibagikan.',
                    onChanged: (id) => _makananId = id,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Hanya makanan tersimpan dan belum kedaluwarsa.',
                    style: GayaBerbagi.isi(ukuran: 11, warna: AppColors.teal),
                  ),
                ],
                const SizedBox(height: 12),
                _label('Lokasi pengambilan'),
                _dropdown(
                  kolom: 'location',
                  label: 'Lokasi pengambilan',
                  pilihan: pilihan.lokasi,
                  id: _lokasiId,
                  jikaKosong: 'Tambahkan lokasi di menu Lokasi Tersimpan.',
                  onChanged: (id) => _lokasiId = id,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _menyimpan ? null : _kelolaLokasi,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.teal,
                      minimumSize: const Size(0, 36),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: GayaBerbagi.isi(ukuran: 11),
                    ),
                    child: const Text('+ Tambah / Kelola Lokasi Tersimpan'),
                  ),
                ),
                _label('Petunjuk pengambilan (10–1.000 karakter)'),
                TextFormField(
                  controller: _petunjuk,
                  enabled: !_menyimpan,
                  minLines: 4,
                  maxLines: 5,
                  style: GayaBerbagi.isi().copyWith(height: 1.45),
                  decoration: _dekorasi('description').copyWith(
                    constraints: const BoxConstraints(minHeight: 86),
                    hintText: 'Contoh: Ambil di lobi kos sore hari. Hubungi saya sebelum datang.',
                  ),
                  onChanged: (_) {
                    if (_kesalahanKolom.containsKey('description')) {
                      setState(() => _kesalahanKolom.remove('description'));
                    }
                  },
                  validator: (nilai) {
                    final panjang = (nilai ?? '').trim().runes.length;
                    if (panjang < 10) return 'Masukkan minimal 10 karakter.';
                    if (panjang > 1000) {
                      return 'Masukkan maksimal 1.000 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const InfoCallout(
                  title: 'Privasi lokasi',
                  body: 'Peta publik membulatkan koordinat menjadi 3 desimal (~110 m).',
                  tone: InfoCalloutTone.tealTint,
                  compact: true,
                ),
                if (_pesanGagal case final pesan?) ...[
                  const SizedBox(height: 12),
                  Text(
                    pesan,
                    style: GayaBerbagi.isi(warna: AppColors.dangerFg),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 11,
              child: OutlinedButton(
                onPressed: _menyimpan
                    ? null
                    : () => Navigator.of(context).pop(),
                style: GayaBerbagi.tombolGaris(),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 23,
              child: FilledButton(
                onPressed: bisaDisimpan ? _simpan : null,
                style: GayaBerbagi.tombol.copyWith(
                  minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
                ),
                child: Text(
                  _menyimpan
                      ? 'Menyimpan…'
                      : _edit
                      ? 'Simpan perubahan'
                      : 'Buat penawaran',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _label(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(teks, style: GayaBerbagi.isi(bobot: FontWeight.w600)),
  );

  InputDecoration _dekorasi(String kolom) {
    const radius = BorderRadius.all(Radius.circular(AppSpacing.radiusMd));
    const batas = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      constraints: const BoxConstraints(minHeight: 42),
      filled: true,
      fillColor: AppColors.canvas,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      errorText: _kesalahanKolom[kolom],
      errorMaxLines: 3,
      helperStyle: GayaBerbagi.isi(ukuran: 11, warna: AppColors.textSecondary),
      hintStyle: GayaBerbagi.isi(warna: AppColors.textSecondary),
      border: batas,
      enabledBorder: batas,
      disabledBorder: batas,
      focusedBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.teal, width: 1.5),
      ),
    );
  }

  Widget _dropdown({
    required String kolom,
    required String label,
    required List<PilihanPenawaran> pilihan,
    required int? id,
    required String jikaKosong,
    required ValueChanged<int?> onChanged,
  }) => Semantics(
    label: label,
    child: DropdownButtonFormField<int>(
      key: ValueKey(kolom),
      initialValue: pilihan.any((item) => item.id == id) ? id : null,
      isExpanded: true,
      style: GayaBerbagi.isi(),
      dropdownColor: AppColors.surface,
      icon: const Icon(
        Icons.keyboard_arrow_down,
        size: 16,
        color: AppColors.textSecondary,
      ),
      decoration: _dekorasi(kolom).copyWith(
        helperText: pilihan.isEmpty ? jikaKosong : null,
        helperMaxLines: 3,
      ),
      hint: Text(
        'Pilih ${label.toLowerCase()}',
        style: GayaBerbagi.isi(warna: AppColors.textSecondary),
      ),
      onChanged: _menyimpan || pilihan.isEmpty
          ? null
          : (nilai) => setState(() {
              onChanged(nilai);
              _kesalahanKolom.remove(kolom);
            }),
      validator: (nilai) => nilai == null ? '$label wajib dipilih.' : null,
      items: [
        for (final item in pilihan)
          DropdownMenuItem(
            value: item.id,
            child: Text(_labelPilihan(item), overflow: TextOverflow.ellipsis),
          ),
      ],
    ),
  );

  String _labelPilihan(PilihanPenawaran item) {
    if (item.koordinat case final titik?) {
      return '${item.nama} (${titik.lintang.toStringAsFixed(3)}, ${titik.bujur.toStringAsFixed(3)})';
    }
    final keterangan = [
      if (item.kategori case final kategori?)
        FoodCategory.fromApiCode(kategori).label,
      if (item.kedaluwarsa case final tanggal?) GayaBerbagi.batas(tanggal),
    ];
    return keterangan.isEmpty
        ? item.nama
        : '${item.nama} (${keterangan.join(' • ')})';
  }
}
