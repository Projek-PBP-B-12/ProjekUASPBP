import 'package:flutter/material.dart';

import '../models/penawaran.dart';

abstract final class GayaBerbagi {
  static const kanvas = Color(0xFFE6ECD9);
  static const utama = Color(0xFF176D70);
  static const teks = Color(0xFF20302B);
  static const sekunder = Color(0xFF52635D);
  static const garis = Color(0xFFD7DED5);

  static TextStyle judul(double ukuran) => TextStyle(
    fontFamily: 'serif',
    fontSize: ukuran,
    height: 1.2,
    color: teks,
  );

  static final tombol = FilledButton.styleFrom(
    backgroundColor: utama,
    foregroundColor: Colors.white,
    minimumSize: const Size(80, 48),
    shape: const StadiumBorder(),
  );

  static String tanggal(DateTime nilai) {
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${nilai.day} ${bulan[nilai.month - 1]} ${nilai.year}';
  }
}

class FotoPenawaran extends StatelessWidget {
  const FotoPenawaran({
    super.key,
    required this.penawaran,
    this.rasio = 342 / 144,
  });

  final Penawaran penawaran;
  final double rasio;

  @override
  Widget build(BuildContext context) {
    final foto = penawaran.pin?.foto;
    const placeholder = ColoredBox(
      color: Color(0xFFF2F5EB),
      child: Center(
        child: Icon(
          Icons.restaurant_outlined,
          size: 36,
          color: GayaBerbagi.utama,
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: rasio,
      child: foto == null
          ? placeholder
          : Image.network(
              foto.toString(),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) => placeholder,
              frameBuilder: (context, image, frame, synchronous) {
                if (!synchronous && frame == null) return placeholder;
                return Semantics(
                  image: true,
                  label: 'Foto ${penawaran.namaMakanan}',
                  child: image,
                );
              },
            ),
    );
  }
}

class PenawaranCard extends StatelessWidget {
  const PenawaranCard({
    super.key,
    required this.penawaran,
    required this.onOpen,
    this.milikSendiri = false,
  });

  final Penawaran penawaran;
  final VoidCallback onOpen;
  final bool milikSendiri;

  @override
  Widget build(BuildContext context) {
    final pin = penawaran.pin;
    final jarak = pin?.jarakKm;
    final jarakLabel = jarak == null
        ? null
        : jarak >= 1
        ? '${jarak.toStringAsFixed(1).replaceFirst('.', ',')} km'
        : '${(jarak * 1000).round()} m';
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (milikSendiri)
            const ColoredBox(
              color: Color(0xFFE1F1EF),
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Penawaran Saya',
                    style: TextStyle(color: GayaBerbagi.utama),
                  ),
                ),
              ),
            ),
          FotoPenawaran(penawaran: penawaran),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (pin?.kategori case final kategori?)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: GayaBerbagi.kanvas,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            kategori,
                            style: const TextStyle(color: GayaBerbagi.utama),
                          ),
                        ),
                      ),
                    Text(
                      'Hingga ${GayaBerbagi.tanggal(penawaran.kedaluwarsa)}',
                      style: const TextStyle(
                        color: GayaBerbagi.utama,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(penawaran.namaMakanan, style: GayaBerbagi.judul(22)),
                const SizedBox(height: 10),
                Text(
                  penawaran.petunjuk,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: GayaBerbagi.sekunder,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: GayaBerbagi.utama,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        jarakLabel == null
                            ? penawaran.area
                            : '${penawaran.area} · $jarakLabel',
                        style: const TextStyle(color: GayaBerbagi.sekunder),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: onOpen,
                      style: GayaBerbagi.tombol,
                      child: Text(milikSendiri ? 'Kelola' : 'Klaim'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PesanBerbagi extends StatelessWidget {
  const PesanBerbagi({super.key, required this.pesan, this.onRetry});

  final String pesan;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GayaBerbagi.teks),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    ),
  );
}
