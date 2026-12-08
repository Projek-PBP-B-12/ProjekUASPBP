import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

import '../models/food_item.dart';
import '../models/penawaran.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'editorial_card.dart';
import 'status_badge.dart';

abstract final class GayaBerbagi {
  static const kanvas = AppColors.canvas;
  static const utama = AppColors.teal;
  static const teks = AppColors.textPrimary;
  static const sekunder = AppColors.textSecondary;
  static const garis = AppColors.border;

  static Image ikon(String nama, double ukuran) => Image.asset(
    'assets/papan_berbagi/$nama.png',
    width: ukuran,
    height: ukuran,
    excludeFromSemantics: true,
  );

  static TextStyle judul(double ukuran) =>
      AppTheme.editorialStyle(fontSize: ukuran, fontWeight: FontWeight.w600);

  static TextStyle isi({
    double ukuran = 12,
    Color warna = teks,
    FontWeight bobot = FontWeight.w400,
  }) => AppTheme.bodyStyle(fontSize: ukuran, color: warna, fontWeight: bobot);

  static final tombol = FilledButton.styleFrom(
    backgroundColor: utama,
    foregroundColor: AppColors.surface,
    minimumSize: const Size(0, 48),
    visualDensity: VisualDensity.standard,
    shape: const StadiumBorder(),
    textStyle: isi(ukuran: 13, bobot: FontWeight.w600),
  );

  static final tombolKecil = tombol.copyWith(
    minimumSize: const WidgetStatePropertyAll(Size(0, 25)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    textStyle: WidgetStatePropertyAll(
      isi(
        ukuran: 11,
        bobot: FontWeight.w600,
      ).copyWith(height: 13 / 11, letterSpacing: 0),
    ),
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  static ButtonStyle tombolGaris({
    double tinggi = 46,
    Color warna = teks,
    double ukuranTeks = 13,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 12),
  }) => OutlinedButton.styleFrom(
    foregroundColor: warna,
    backgroundColor: AppColors.surface,
    minimumSize: Size(0, tinggi),
    padding: padding,
    side: const BorderSide(color: garis),
    shape: const StadiumBorder(),
    textStyle: isi(
      ukuran: ukuranTeks,
      bobot: FontWeight.w600,
    ).copyWith(height: 1.2, letterSpacing: 0),
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  static PreferredSizeWidget appBar(
    BuildContext context,
    String judulHalaman, {
    required bool bisaKembali,
  }) => PreferredSize(
    preferredSize: const Size.fromHeight(52),
    child: Align(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AppBar(
          title: Text(judulHalaman),
          titleTextStyle: judul(22),
          centerTitle: false,
          backgroundColor: kanvas,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          foregroundColor: teks,
          toolbarHeight: 52,
          leadingWidth: 44,
          titleSpacing: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.chevron_left, size: 24),
            onPressed: bisaKembali ? () => Navigator.maybePop(context) : null,
          ),
        ),
      ),
    ),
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

  static String batas(DateTime nilai) {
    return switch (Penawaran.hariKeBatas(nilai)) {
      0 => 'Hari ini',
      1 => 'Besok',
      _ => tanggal(nilai),
    };
  }

  static String? jarak(double? km) {
    if (km == null) return null;
    return km >= 1
        ? "${km.toStringAsFixed(1).replaceFirst('.', ',')} km"
        : '${(km * 1000).round()} m';
  }
}

class FotoPenawaran extends StatelessWidget {
  const FotoPenawaran({
    super.key,
    required this.penawaran,
    this.ringkas = false,
  });

  final Penawaran penawaran;
  final bool ringkas;

  @override
  Widget build(BuildContext context) {
    final foto = normalizePhotoUrl(penawaran.pin?.foto?.toString());
    final jarak = GayaBerbagi.jarak(penawaran.pin?.jarakKm);
    final kategori = penawaran.pin?.kategori;
    final roti = switch (kategori?.trim().toLowerCase()) {
      'grain' || 'roti' || 'roti & serealia' || 'biji & roti' => true,
      _ => false,
    };
    final placeholder = ColoredBox(
      color: AppColors.olive,
      child: Align(
        alignment: ringkas ? Alignment.center : const Alignment(0, 0.61),
        child: roti
            ? GayaBerbagi.ikon('bread', ringkas ? 28 : 44)
            : Icon(
                Icons.restaurant_outlined,
                size: ringkas ? 26 : 38,
                color: AppColors.teal,
              ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(
        ringkas ? AppSpacing.radiusMd : AppSpacing.radiusLg,
      ),
      child: SizedBox(
        height: ringkas ? 72 : 232,
        width: ringkas ? 72 : double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (foto == null)
              placeholder
            else
              Image.network(
                foto,
                fit: BoxFit.cover,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                semanticLabel: 'Foto ${penawaran.namaMakanan}',
                errorBuilder: (_, _, _) => ringkas
                    ? placeholder
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          placeholder,
                          Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              child: Link(
                                uri: Uri.parse(foto),
                                target: LinkTarget.blank,
                                builder: (_, buka) => FilledButton.tonal(
                                  onPressed: buka,
                                  child: const Text('Buka foto'),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                frameBuilder: (context, image, frame, synchronous) =>
                    !synchronous && frame == null ? placeholder : image,
              ),
            if (!ringkas)
              Positioned(
                bottom: 14,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: kategori != null
                            ? _LabelPenawaran(
                                label: kategori,
                                warna: AppColors.surface,
                                teks: AppColors.textPrimary,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    if (jarak != null)
                      _LabelPenawaran(
                        label: jarak,
                        warna: AppColors.teal,
                        teks: AppColors.surface,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LabelPenawaran extends StatelessWidget {
  const _LabelPenawaran({
    required this.label,
    required this.warna,
    required this.teks,
  });

  final String label;
  final Color warna;
  final Color teks;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: GayaBerbagi.isi(ukuran: 11, warna: teks, bobot: FontWeight.w600),
      ),
    ),
  );
}

class PenawaranCard extends StatelessWidget {
  const PenawaranCard({
    super.key,
    required this.penawaran,
    required this.onOpen,
    this.milikSendiri = false,
    this.onTandai,
    this.onEdit,
    this.onHapus,
  });

  final Penawaran penawaran;
  final VoidCallback? onOpen;
  final bool milikSendiri;
  final VoidCallback? onTandai;
  final VoidCallback? onEdit;
  final VoidCallback? onHapus;

  @override
  Widget build(BuildContext context) {
    final jarak = GayaBerbagi.jarak(penawaran.pin?.jarakKm);
    return EditorialCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      radius: 18,
      highlighted: milikSendiri,
      showShadow: false,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FotoPenawaran(penawaran: penawaran, ringkas: true),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) => Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              penawaran.namaMakanan,
                              style: GayaBerbagi.judul(15),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * 0.65,
                            ),
                            child: StatusBadge.batasPenawaran(
                              Penawaran.hariKeBatas(penawaran.kedaluwarsa),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            penawaran.area,
                            style: GayaBerbagi.isi(
                              warna: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (milikSendiri || jarak != null) ...[
                      const SizedBox(height: 8),
                      _LabelPenawaran(
                        label: milikSendiri ? 'Penawaran Saya' : jarak!,
                        warna: milikSendiri
                            ? AppColors.lime
                            : AppColors.tealTint,
                        teks: milikSendiri
                            ? AppColors.textPrimary
                            : AppColors.teal,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (milikSendiri)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (penawaran.aktif) ...[
                  FilledButton(
                    onPressed: onTandai,
                    style: GayaBerbagi.tombolKecil,
                    child: const Text('Tandai Diambil'),
                  ),
                  OutlinedButton(
                    onPressed: onEdit,
                    style: GayaBerbagi.tombolGaris(
                      tinggi: 27,
                      ukuranTeks: 11,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                    ),
                    child: const Text('Edit'),
                  ),
                ],
                FilledButton(
                  onPressed: onHapus,
                  style: GayaBerbagi.tombolKecil.copyWith(
                    backgroundColor: const WidgetStatePropertyAll(
                      AppColors.dangerBg,
                    ),
                    foregroundColor: const WidgetStatePropertyAll(
                      AppColors.dangerFg,
                    ),
                  ),
                  child: const Text('Hapus'),
                ),
              ],
            )
          else
            FilledButton(
              onPressed: onOpen,
              style: GayaBerbagi.tombolKecil,
              child: const Text('Lihat Detail'),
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
  Widget build(BuildContext context) => EditorialCard(
    showShadow: false,
    child: Column(
      children: [
        Text(pesan, textAlign: TextAlign.center, style: GayaBerbagi.isi()),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            style: GayaBerbagi.tombolGaris(
              tinggi: 34,
              warna: AppColors.teal,
              ukuranTeks: 11,
            ),
            child: const Text('Coba lagi'),
          ),
        ],
      ],
    ),
  );
}
