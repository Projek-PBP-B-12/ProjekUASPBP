import 'package:flutter/material.dart';

import '../models/penawaran.dart';
import '../services/shared_post_api.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/penawaran_card.dart';

typedef _PilihanForm = ({
  List<PilihanPenawaran> makanan,
  List<PilihanPenawaran> lokasi,
});

class FormPenawaran extends StatefulWidget {
  const FormPenawaran({super.key, required this.api, this.penawaran});

  final SharedPostApi api;
  final Penawaran? penawaran;

  @override
  State<FormPenawaran> createState() => _FormPenawaranState();
}

class _FormPenawaranState extends State<FormPenawaran> {
  final _formKey = GlobalKey<FormState>();
  late final _petunjuk = TextEditingController(
    text: widget.penawaran?.petunjuk,
  );
  late Future<_PilihanForm> _pilihan = _muatPilihan();
  late int? _lokasiId = widget.penawaran?.lokasiId;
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
        appBar: MainAppBar(title: judul),
        backgroundColor: const Color(0xFFF7F7F0),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: FutureBuilder<_PilihanForm>(
                future: _pilihan,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(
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
                  return _isiForm(judul, snapshot.requireData);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _isiForm(String judul, _PilihanForm pilihan) {
    final bisaDisimpan =
        !_menyimpan &&
        (_edit || pilihan.makanan.isNotEmpty) &&
        pilihan.lokasi.isNotEmpty;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(24),
      children: [
        Text(judul, style: GayaBerbagi.judul(32)),
        const SizedBox(height: 8),
        Text(
          _edit
              ? 'Perbarui area atau petunjuk pengambilan.'
              : 'Pilih makanan dari inventori dan tulis cara pengambilannya.',
        ),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: GayaBerbagi.garis),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.penawaran case final penawaran?)
                    InputDecorator(
                      decoration: _dekorasi('Makanan', 'food_item'),
                      child: Text(penawaran.namaMakanan),
                    )
                  else
                    _dropdown(
                      kolom: 'food_item',
                      label: 'Makanan dari inventori',
                      pilihan: pilihan.makanan,
                      id: _makananId,
                      jikaKosong:
                          'Belum ada makanan tersimpan yang bisa dibagikan.',
                      onChanged: (id) => _makananId = id,
                    ),
                  const SizedBox(height: 16),
                  _dropdown(
                    kolom: 'location',
                    label: 'Area pengambilan',
                    pilihan: pilihan.lokasi,
                    id: _lokasiId,
                    jikaKosong: 'Tambahkan lokasi di menu Lokasi Tersimpan.',
                    onChanged: (id) => _lokasiId = id,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _petunjuk,
                    enabled: !_menyimpan,
                    minLines: 3,
                    maxLines: 5,
                    decoration: _dekorasi('Petunjuk pengambilan', 'description')
                        .copyWith(
                          hintText:
                              'Hubungi saya untuk menentukan waktu bertemu.',
                          helperText: '10–1.000 karakter',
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
                  const Text(
                    'Cantumkan area umum. Sepakati alamat dan waktu temu melalui pesan pribadi.',
                    style: TextStyle(fontSize: 13, color: GayaBerbagi.sekunder),
                  ),
                  if (_pesanGagal case final pesan?) ...[
                    const SizedBox(height: 12),
                    Text(
                      pesan,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: bisaDisimpan ? _simpan : null,
                        style: GayaBerbagi.tombol,
                        child: Text(
                          _menyimpan
                              ? 'Menyimpan…'
                              : _edit
                              ? 'Simpan perubahan'
                              : 'Terbitkan penawaran',
                        ),
                      ),
                      TextButton(
                        onPressed: _menyimpan
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _dekorasi(String label, String kolom) => InputDecoration(
    labelText: label,
    errorText: _kesalahanKolom[kolom],
    errorMaxLines: 3,
    border: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    ),
  );

  Widget _dropdown({
    required String kolom,
    required String label,
    required List<PilihanPenawaran> pilihan,
    required int? id,
    required String jikaKosong,
    required ValueChanged<int?> onChanged,
  }) => DropdownButtonFormField<int>(
    key: ValueKey(kolom),
    initialValue: pilihan.any((item) => item.id == id) ? id : null,
    isExpanded: true,
    decoration: _dekorasi(label, kolom).copyWith(
      helperText: pilihan.isEmpty ? jikaKosong : null,
      helperMaxLines: 3,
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
          child: Text(item.nama, overflow: TextOverflow.ellipsis),
        ),
    ],
  );
}
