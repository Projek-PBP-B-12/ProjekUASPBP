import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/penawaran.dart';
import '../domain/repositories.dart';
import '../domain/repository_failure.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'editorial_card.dart';
import 'penawaran_card.dart';

class KontakDonorDialog extends StatefulWidget {
  const KontakDonorDialog({
    super.key,
    required this.api,
    required this.pemilikId,
    required this.namaMakanan,
  });

  final SharedPostRepository api;
  final int pemilikId;
  final String namaMakanan;

  @override
  State<KontakDonorDialog> createState() => _KontakDonorDialogState();
}

class _KontakDonorDialogState extends State<KontakDonorDialog> {
  late Future<KontakDonor> _kontak = _muat();
  String? _pesanAksi;
  bool _membukaWhatsApp = false;

  Future<KontakDonor> _muat() => widget.api.kontakDonor(widget.pemilikId);

  Future<void> _bukaWhatsApp(Uri tautan) async {
    if (_membukaWhatsApp) return;
    setState(() {
      _membukaWhatsApp = true;
      _pesanAksi = null;
    });

    bool dibuka;
    try {
      dibuka = await launchUrl(tautan, mode: LaunchMode.externalApplication);
    } on PlatformException {
      dibuka = false;
    } on MissingPluginException {
      dibuka = false;
    }
    if (!mounted) return;
    setState(() {
      _membukaWhatsApp = false;
      if (!dibuka) {
        _pesanAksi =
            'WhatsApp tidak bisa dibuka. Salin nomor untuk menghubungi donor.';
      }
    });
  }

  Future<void> _salin(String label, String nilai) async {
    var pesan = '$label disalin.';
    try {
      await Clipboard.setData(ClipboardData(text: nilai));
    } on PlatformException {
      pesan = '$label tidak bisa disalin. Pilih teks untuk menyalin manual.';
    }
    if (mounted) setState(() => _pesanAksi = pesan);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Kontak Donor', style: GayaBerbagi.judul(22)),
          const SizedBox(height: 14),
          FutureBuilder<KontakDonor>(
            future: _kontak,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator(
                  color: AppColors.teal,
                  semanticsLabel: 'Memuat kontak donor',
                );
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return PesanBerbagi(
                  pesan: error is SharedPostException
                      ? error.pesan
                      : 'Kontak donor gagal dimuat.',
                  onRetry: () {
                    final kontak = _muat();
                    setState(() {
                      _kontak = kontak;
                    });
                  },
                );
              }
              return _isiKontak(snapshot.requireData);
            },
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: GayaBerbagi.tombol.copyWith(
              minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    ),
  );

  Widget _isiKontak(KontakDonor kontak) {
    final pengguna = kontak.namaPengguna.startsWith('@')
        ? kontak.namaPengguna
        : '@${kontak.namaPengguna}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$pengguna • ${widget.namaMakanan}',
          style: GayaBerbagi.isi(
            ukuran: 13,
            warna: AppColors.teal,
            bobot: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.tealTint,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              'Privasi: Email dan alamat persis donor tidak ditampilkan.',
              style: GayaBerbagi.isi().copyWith(height: 1.35),
            ),
          ),
        ),
        if (kontak.whatsapp case final whatsapp?) ...[
          const SizedBox(height: 14),
          _baris('WhatsApp', whatsapp, tautan: kontak.tautanWhatsApp),
        ],
        if (kontak.line case final line?) ...[
          const SizedBox(height: 14),
          _baris('ID LINE', line),
        ],
        if (kontak.whatsapp == null && kontak.line == null) ...[
          const SizedBox(height: 14),
          Text(
            'Donor belum menambahkan WhatsApp atau ID LINE.',
            style: GayaBerbagi.isi(),
          ),
        ],
        if (_pesanAksi case final pesan?) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(pesan, style: GayaBerbagi.isi()),
          ),
        ],
      ],
    );
  }

  Widget _baris(String label, String kontak, {Uri? tautan}) => EditorialCard(
    showShadow: false,
    radius: 16,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: Row(
      children: [
        Expanded(
          child: Column(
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
              SelectableText(
                kontak,
                style: GayaBerbagi.isi(
                  ukuran: 15,
                  bobot: FontWeight.w600,
                ).copyWith(height: 1.2),
              ),
              if (tautan != null)
                TextButton(
                  onPressed: _membukaWhatsApp
                      ? null
                      : () => _bukaWhatsApp(tautan),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.teal,
                    minimumSize: const Size(0, 13),
                    visualDensity: VisualDensity.standard,
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: GayaBerbagi.isi(ukuran: 11)
                        .copyWith(height: 13 / 11),
                  ),
                  child: Tooltip(
                    message: 'Buka WhatsApp',
                    child: Text('Tautan: $tautan'),
                  ),
                )
              else
                Text(
                  'Ketuk Salin untuk menyalin ${label == 'ID LINE' ? 'ID' : 'nomor'}',
                  style: GayaBerbagi.isi(
                    ukuran: 11,
                    warna: AppColors.teal,
                  ).copyWith(height: 13 / 11),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => _salin(label, kontak),
          style: GayaBerbagi.tombolKecil.copyWith(
            backgroundColor: const WidgetStatePropertyAll(AppColors.tealTint),
            foregroundColor: const WidgetStatePropertyAll(AppColors.teal),
            minimumSize: const WidgetStatePropertyAll(Size(0, 21)),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
          ),
          child: Tooltip(message: 'Salin $label', child: const Text('Salin')),
        ),
      ],
    ),
  );
}
