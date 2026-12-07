import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/penawaran.dart';
import '../services/shared_post_api.dart';

class KontakDonorDialog extends StatefulWidget {
  const KontakDonorDialog({
    super.key,
    required this.api,
    required this.pemilikId,
  });

  final SharedPostApi api;
  final int pemilikId;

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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Hubungi donor'),
    scrollable: true,
    content: SizedBox(
      width: 340,
      child: FutureBuilder<KontakDonor>(
        future: _kontak,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator(
              semanticsLabel: 'Memuat kontak donor',
            );
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error is SharedPostException
                      ? error.pesan
                      : 'Kontak donor gagal dimuat.',
                ),
                TextButton(
                  onPressed: () {
                    final kontak = _muat();
                    setState(() {
                      _kontak = kontak;
                    });
                  },
                  child: const Text('Coba lagi'),
                ),
              ],
            );
          }
          return _isiKontak(snapshot.requireData);
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Tutup'),
      ),
    ],
  );

  Widget _isiKontak(KontakDonor kontak) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(kontak.namaPengguna, style: Theme.of(context).textTheme.titleMedium),
      if (kontak.whatsapp case final whatsapp?) _baris('WhatsApp', whatsapp),
      if (kontak.tautanWhatsApp case final tautan?)
        TextButton.icon(
          onPressed: _membukaWhatsApp ? null : () => _bukaWhatsApp(tautan),
          icon: const Icon(Icons.open_in_new),
          label: const Text('Buka WhatsApp'),
        ),
      if (kontak.line case final line?) _baris('ID LINE', line),
      if (kontak.whatsapp == null && kontak.line == null) ...[
        const SizedBox(height: 8),
        const Text('Donor belum menambahkan WhatsApp atau ID LINE.'),
      ],
      if (_pesanAksi case final pesan?) ...[
        const SizedBox(height: 8),
        Semantics(liveRegion: true, child: Text(pesan)),
      ],
    ],
  );

  Widget _baris(String label, String kontak) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: SelectableText(kontak),
    trailing: IconButton(
      tooltip: 'Salin $label',
      onPressed: () => _salin(label, kontak),
      icon: const Icon(Icons.copy_outlined),
    ),
  );
}
