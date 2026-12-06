import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/penawaran.dart';
import '../services/shared_post_api.dart';
import '../widgets/kontak_donor_dialog.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/penawaran_card.dart';
import 'form_penawaran.dart';

class DetailPenawaran extends StatefulWidget {
  const DetailPenawaran({
    super.key,
    required this.api,
    required this.ringkasan,
    this.userId,
    this.onTidakTersedia,
    this.onOpenMapForOffer,
  });

  final SharedPostApi api;
  final Penawaran ringkasan;
  final int? userId;
  final VoidCallback? onTidakTersedia;
  final OfferIdCallback? onOpenMapForOffer;

  @override
  State<DetailPenawaran> createState() => _DetailPenawaranState();
}

class _DetailPenawaranState extends State<DetailPenawaran> {
  late Future<Penawaran> _detail = _muat();
  bool _menyimpan = false;
  bool _menyelesaikan = false;

  Future<Penawaran> _muat() async {
    try {
      final penawaran = await widget.api.detail(
        widget.ringkasan.id,
        pin: widget.ringkasan.pin,
      );
      if (mounted && !penawaran.tersedia) widget.onTidakTersedia?.call();
      return penawaran;
    } on SharedPostException catch (error) {
      if (mounted && error.tidakDitemukan) widget.onTidakTersedia?.call();
      rethrow;
    }
  }

  void _hubungiDonor(int pemilikId) {
    showDialog<void>(
      context: context,
      builder: (context) =>
          KontakDonorDialog(api: widget.api, pemilikId: pemilikId),
    );
  }

  Future<void> _edit(Penawaran penawaran) async {
    final hasil = await Navigator.of(context).push<HasilPenawaran>(
      MaterialPageRoute(
        builder: (context) =>
            FormPenawaran(api: widget.api, penawaran: penawaran),
      ),
    );
    if (mounted && hasil != null) Navigator.of(context).pop(hasil);
  }

  Future<void> _konfirmasi(Penawaran penawaran, {required bool hapus}) async {
    final label = hapus ? 'Hapus penawaran' : 'Tandai sudah diambil';
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: Text(
          hapus
              ? 'Penawaran ${penawaran.namaMakanan} akan dihapus dari Papan Berbagi.'
              : 'Penawaran ${penawaran.namaMakanan} akan ditutup karena sudah diambil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(hapus ? 'Hapus' : 'Tandai'),
          ),
        ],
      ),
    );
    if (!mounted || setuju != true || _menyimpan) return;
    setState(() {
      _menyimpan = true;
      _menyelesaikan = !hapus;
    });
    var berhasil = false;
    try {
      if (hapus) {
        await widget.api.hapus(penawaran.id);
      } else {
        await widget.api.selesaikan(penawaran.id);
      }
      berhasil = true;
      if (mounted) {
        Navigator.of(context)
            .pop(hapus ? HasilPenawaran.dihapus : HasilPenawaran.diambil);
      }
    } on SharedPostException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.pesan)));
      }
    } finally {
      if (mounted && !berhasil) {
        setState(() {
          _menyimpan = false;
          _menyelesaikan = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_menyimpan,
    child: Scaffold(
      appBar: const MainAppBar(title: 'Detail Penawaran'),
      backgroundColor: const Color(0xFFF7F7F0),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: FutureBuilder<Penawaran>(
              future: _detail,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Memuat detail penawaran',
                    ),
                  );
                }
                final error = snapshot.error;
                if (error != null) {
                  final tidakDitemukan =
                      error is SharedPostException && error.tidakDitemukan;
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: PesanBerbagi(
                      pesan: error is SharedPostException
                          ? error.pesan
                          : 'Detail penawaran gagal dimuat.',
                      onRetry: tidakDitemukan
                          ? null
                          : () {
                              final detail = _muat();
                              setState(() {
                                _detail = detail;
                              });
                            },
                    ),
                  );
                }
                final penawaran = snapshot.requireData;
                return _isiDetail(
                  penawaran,
                  tersedia: penawaran.tersedia && !_menyelesaikan,
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _isiDetail(Penawaran penawaran, {required bool tersedia}) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tersedia ? const Color(0xFFE1F1EF) : GayaBerbagi.garis,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              tersedia ? 'Masih tersedia' : 'Penawaran ditutup',
              style: const TextStyle(
                color: GayaBerbagi.utama,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(penawaran.namaMakanan, style: GayaBerbagi.judul(36)),
      const SizedBox(height: 8),
      Text(
        'Ditawarkan gratis di area ${penawaran.area}.',
        style: const TextStyle(color: GayaBerbagi.sekunder),
      ),
      const SizedBox(height: 20),
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: FotoPenawaran(penawaran: penawaran, rasio: 16 / 9),
        ),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tentang makanan',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: GayaBerbagi.teks,
                ),
              ),
              const SizedBox(height: 20),
              if (penawaran.pin?.kategori case final kategori?) ...[
                _BarisDetail('Kategori', kategori),
                const SizedBox(height: 16),
              ],
              _BarisDetail(
                'Batas kedaluwarsa',
                GayaBerbagi.tanggal(penawaran.kedaluwarsa),
              ),
              const SizedBox(height: 16),
              _BarisDetail('Area', penawaran.area),
              if (widget.onOpenMapForOffer case final bukaPeta?
                  when tersedia && (penawaran.lokasiId ?? 0) > 0) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _menyimpan
                      ? null
                      : () => bukaPeta(penawaran.id.toString()),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Lihat lokasi'),
                ),
              ],
              const SizedBox(height: 16),
              _BarisDetail('Petunjuk pengambilan', penawaran.petunjuk),
            ],
          ),
        ),
      ),
      if (penawaran.pemilikId case final pemilikId?
          when tersedia && pemilikId > 0 && widget.userId != pemilikId) ...[
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _hubungiDonor(pemilikId),
            style: GayaBerbagi.tombol,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Hubungi donor'),
          ),
        ),
      ],
      if (widget.userId != null && widget.userId == penawaran.pemilikId) ...[
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (penawaran.aktif) ...[
              FilledButton(
                onPressed: _menyimpan
                    ? null
                    : () => _konfirmasi(penawaran, hapus: false),
                style: GayaBerbagi.tombol,
                child: const Text('Tandai sudah diambil'),
              ),
              OutlinedButton(
                onPressed: _menyimpan ? null : () => _edit(penawaran),
                child: const Text('Edit'),
              ),
            ],
            OutlinedButton(
              onPressed: _menyimpan
                  ? null
                  : () => _konfirmasi(penawaran, hapus: true),
              child: const Text('Hapus penawaran'),
            ),
          ],
        ),
        if (_menyimpan)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(
              semanticsLabel: 'Menyimpan perubahan',
            ),
          ),
      ],
    ],
  );
}

class _BarisDetail extends StatelessWidget {
  const _BarisDetail(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: GayaBerbagi.sekunder),
      ),
      const SizedBox(height: 4),
      Text(nilai, style: const TextStyle(color: GayaBerbagi.teks, height: 1.5)),
    ],
  );
}
