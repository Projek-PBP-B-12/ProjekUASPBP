import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/penawaran.dart';
import '../domain/repositories.dart';
import '../domain/repository_failure.dart';
import '../theme/app_colors.dart';
import '../widgets/editorial_card.dart';
import '../widgets/info_callout.dart';
import '../widgets/kontak_donor_dialog.dart';
import '../widgets/penawaran_card.dart';
import '../widgets/status_badge.dart';
import 'form_penawaran.dart';

class DetailPenawaran extends StatefulWidget {
  const DetailPenawaran({
    super.key,
    required this.api,
    this.id,
    this.ringkasan,
    this.userId,
    this.onTidakTersedia,
    this.onOpenMapForOffer,
  }) : assert(id != null || ringkasan != null);

  final SharedPostRepository api;
  final int? id;
  final Penawaran? ringkasan;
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
        widget.id ?? widget.ringkasan!.id,
        pin: widget.ringkasan?.pin,
        userId: widget.userId,
      );
      if (mounted && !penawaran.tersedia) widget.onTidakTersedia?.call();
      return penawaran;
    } on SharedPostException catch (error) {
      if (mounted && error.tidakDitemukan) widget.onTidakTersedia?.call();
      rethrow;
    }
  }

  void _muatUlang() {
    final detail = _muat();
    setState(() {
      _detail = detail;
    });
  }

  void _hubungiDonor(int pemilikId, String namaMakanan) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.canvas,
      barrierColor: AppColors.tealDeep.withValues(alpha: 0.24),
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => KontakDonorDialog(
        api: widget.api,
        pemilikId: pemilikId,
        namaMakanan: namaMakanan,
      ),
    );
  }

  Future<void> _edit(Penawaran penawaran) async {
    final hasil = await openAppPage<HasilPenawaran>(
      context,
      AppRoutes.offerEdit(penawaran.id),
      extra: penawaran,
      fallback: (_) => FormPenawaran(api: widget.api, penawaran: penawaran),
    );
    if (mounted && hasil != null) Navigator.of(context).pop(hasil);
  }

  Future<void> _konfirmasi(Penawaran penawaran, {required bool hapus}) async {
    final setuju = await konfirmasiAksiPenawaran(
      context,
      penawaran,
      hapus: hapus,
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
      appBar: GayaBerbagi.appBar(
        context,
        'Detail Penawaran',
        bisaKembali: !_menyimpan,
        adaptif: true,
      ),
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: FutureBuilder<Penawaran>(
              future: _detail,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  const loading = Center(
                    child: CircularProgressIndicator(
                      color: AppColors.teal,
                      semanticsLabel: 'Memuat detail penawaran',
                    ),
                  );
                  final summary = widget.ringkasan;
                  return summary == null
                      ? loading
                      : _layoutDetail(summary, const [
                          SizedBox(height: 88, child: loading),
                        ]);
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

  Widget _isiDetail(Penawaran penawaran, {required bool tersedia}) {
    final bukaPeta = widget.onOpenMapForOffer;
    final punyaLokasi = tersedia && (penawaran.lokasiId ?? 0) > 0;
    final milikSendiri =
        widget.userId != null && widget.userId == penawaran.pemilikId;
    final pemilik = penawaran.namaPemilik;
    final status = tersedia ? 'Aktif' : 'Penawaran ditutup';

    return _layoutDetail(penawaran, [
      if (penawaran.dariCache) ...[
        PesanBerbagi(
          pesan: 'Menampilkan data tersimpan (offline).',
          onRetry: _muatUlang,
        ),
        const SizedBox(height: 12),
      ],
      Text(penawaran.namaMakanan, style: GayaBerbagi.judul(22)),
      const SizedBox(height: 12),
      AnimatedSwitcher(
        duration: GayaBerbagi.durasiAnimasi(context),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...previousChildren, ?currentChild],
        ),
        child: Text(
          pemilik == null
              ? (tersedia ? 'Masih tersedia' : status)
              : 'Diposting oleh ${pemilik.startsWith('@') ? pemilik : '@$pemilik'} • $status',
          key: ValueKey((pemilik, tersedia)),
          style: GayaBerbagi.isi(
            warna: tersedia ? AppColors.teal : AppColors.textSecondary,
            bobot: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 12),
      EditorialCard(
        padding: const EdgeInsets.all(14),
        radius: 18,
        showShadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BarisDetail('Area', penawaran.area),
            const SizedBox(height: 10),
            _BarisDetail(
              'Perkiraan batas',
              GayaBerbagi.tanggal(penawaran.kedaluwarsa),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusBadge.batasPenawaran(
                Penawaran.hariKeBatas(penawaran.kedaluwarsa),
              ),
            ),
            const SizedBox(height: 10),
            _BarisDetail('Petunjuk', penawaran.petunjuk),
          ],
        ),
      ),
      const SizedBox(height: 14),
      InfoCallout(
        title: 'Lokasi umum',
        body: 'Titik di peta menunjukkan area umum, bukan alamat persis.',
        tone: InfoCalloutTone.tealTint,
        compact: true,
        ctaLabel: punyaLokasi ? 'Lihat lokasi di Peta' : null,
        onCtaPressed: punyaLokasi && bukaPeta != null && !_menyimpan
            ? () => bukaPeta(penawaran.id.toString())
            : null,
      ),
      if (penawaran.pemilikId case final pemilikId?
          when tersedia && pemilikId > 0 && !milikSendiri) ...[
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () => _hubungiDonor(pemilikId, penawaran.namaMakanan),
          style: GayaBerbagi.tombol,
          child: const Text('Hubungi donor'),
        ),
      ],
      if (milikSendiri) ...[
        const SizedBox(height: 14),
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
                style: GayaBerbagi.tombolGaris(),
                child: const Text('Edit'),
              ),
            ],
            OutlinedButton(
              onPressed: _menyimpan
                  ? null
                  : () => _konfirmasi(penawaran, hapus: true),
              style: GayaBerbagi.tombolGaris(warna: AppColors.dangerFg),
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
    ]);
  }

  Widget _layoutDetail(Penawaran penawaran, List<Widget> informasi) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final lebar = GayaBerbagi.layoutLebar(context, constraints.maxWidth);
          final foto = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FotoPenawaran(penawaran: penawaran, tinggi: lebar ? 360 : 232),
              if (penawaran.pinGagal) ...[
                const SizedBox(height: 8),
                PesanBerbagi(
                  pesan: 'Foto penawaran gagal dimuat.',
                  onRetry: _muatUlang,
                ),
              ],
            ],
          );
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: lebar ? 1080 : 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  if (lebar)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: foto),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: informasi,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    foto,
                    const SizedBox(height: 14),
                    ...informasi,
                  ],
                ],
              ),
            ),
          );
        },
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
        style: GayaBerbagi.isi(
          ukuran: 11,
          warna: AppColors.textSecondary,
          bobot: FontWeight.w600,
        ).copyWith(height: 13 / 11),
      ),
      const SizedBox(height: 2),
      Text(nilai, style: GayaBerbagi.isi(ukuran: 13).copyWith(height: 18 / 13)),
    ],
  );
}

Future<bool?> konfirmasiAksiPenawaran(
  BuildContext context,
  Penawaran penawaran, {
  required bool hapus,
}) {
  final label = hapus ? 'Hapus penawaran' : 'Tandai sudah diambil';
  return showDialog<bool>(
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
}
