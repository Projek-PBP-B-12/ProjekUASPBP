import 'package:flutter/material.dart';

import '../models/penawaran.dart';
import '../services/shared_post_api.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/penawaran_card.dart';

class DetailPenawaran extends StatefulWidget {
  const DetailPenawaran({
    super.key,
    required this.api,
    required this.ringkasan,
  });

  final SharedPostApi api;
  final Penawaran ringkasan;

  @override
  State<DetailPenawaran> createState() => _DetailPenawaranState();
}

class _DetailPenawaranState extends State<DetailPenawaran> {
  late Future<Penawaran> _detail = _muat();

  Future<Penawaran> _muat() =>
      widget.api.detail(widget.ringkasan.id, pin: widget.ringkasan.pin);

  @override
  Widget build(BuildContext context) => Scaffold(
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
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: PesanBerbagi(
                    pesan: error is SharedPostException
                        ? error.pesan
                        : 'Detail penawaran gagal dimuat.',
                    onRetry: () => setState(() => _detail = _muat()),
                  ),
                );
              }
              return _isiDetail(snapshot.requireData);
            },
          ),
        ),
      ),
    ),
  );

  Widget _isiDetail(Penawaran penawaran) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: penawaran.tersedia
                ? const Color(0xFFE1F1EF)
                : GayaBerbagi.garis,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              penawaran.tersedia ? 'Masih tersedia' : 'Penawaran ditutup',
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
              const SizedBox(height: 16),
              _BarisDetail('Petunjuk pengambilan', penawaran.petunjuk),
            ],
          ),
        ),
      ),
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
