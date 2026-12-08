import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/penawaran.dart';
import '../models/saved_location.dart';
import '../domain/repositories.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/editorial_card.dart';
import '../widgets/peta_kanvas.dart';
import '../widgets/komponen_peta.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import 'detail_penawaran.dart';
import 'lokasi_tersimpan.dart';

/// Halaman Peta Berbagi interaktif yang menampilkan pin penawaran dalam klaster 3 desimal.
class PetaBerbagi extends StatefulWidget {
  const PetaBerbagi({super.key, this.callbacks, this.api, this.focusOfferId});

  final TitikRouteCallbacks? callbacks;
  final SharedPostRepository? api;
  final String? focusOfferId;

  @override
  State<PetaBerbagi> createState() => _PetaBerbagiState();
}

class _PetaBerbagiState extends State<PetaBerbagi> {
  static const double _lebarKanvas = 860;
  static const double _tinggiKanvas = 860;
  static const double _latBawaan = -6.366000;
  static const double _lonBawaan = 106.818000;

  final _controllerPeta = TransformationController();

  String? _kunciKlasterTerpilih;
  int _indeksPinTerpilih = 0;
  String? _idFokusTerakhir;
  bool _bannerTutup = false;
  bool _sudahPusatAwal = false;
  bool _sedangMuatUlang = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _muatUlangPin(AppStateScope.read(context));
    });
  }

  @override
  void dispose() {
    _controllerPeta.dispose();
    super.dispose();
  }

  void _pusatkanKeTitik(Offset normalisasi) {
    final renderBox = context.findRenderObject();
    final ukuranLayar = renderBox is RenderBox && renderBox.hasSize
        ? renderBox.size
        : const Size(390, 760);

    const skala = 1.05;
    final tx =
        (ukuranLayar.width / 2) - (normalisasi.dx * _lebarKanvas * skala);
    final ty =
        (ukuranLayar.height * 0.42) - (normalisasi.dy * _tinggiKanvas * skala);
    final minTx = ukuranLayar.width - (_lebarKanvas * skala);
    final minTy = ukuranLayar.height - (_tinggiKanvas * skala);

    _controllerPeta.value = Matrix4.identity()
      ..translateByDouble(
        tx.clamp(minTx < 0 ? minTx : 0.0, 0.0),
        ty.clamp(minTy < 0 ? minTy : 0.0, 0.0),
        0,
        1,
      )
      ..scaleByDouble(skala, skala, 1, 1);
  }

  Future<void> _bukaLokasiTersimpan() async {
    if (widget.callbacks?.onOpenLocations != null) {
      widget.callbacks!.onOpenLocations!();
      return;
    }
    final state = AppStateScope.read(context);
    await openAppPage<void>(
      context,
      '${AppRoutes.locations}?manage=1',
      fallback: (_) => const LokasiTersimpan(tampilkanDrawer: false),
    );
    if (mounted) await _muatUlangPin(state);
  }

  Future<void> _bukaDetailPin(AppState appState, MapPin pin) async {
    final ownOffer = appState.getOfferById(pin.id);
    final penawaran = Penawaran(
      id: int.tryParse(pin.id) ?? 0,
      namaMakanan: pin.title,
      area: pin.areaName,
      petunjuk: pin.description,
      kedaluwarsa:
          ownOffer?.kedaluwarsa ?? DateTime.now().add(const Duration(days: 1)),
      aktif: true,
      pemilikId: ownOffer?.pemilikId,
      namaPemilik: ownOffer?.namaPemilik,
      lokasiId: ownOffer?.lokasiId,
      pin: PinPenawaran(
        kategori: pin.foodCategory.label,
        foto: pin.normalizedPhotoUrl != null
            ? Uri.tryParse(pin.normalizedPhotoUrl!)
            : null,
        jarakKm: pin.distanceKm,
      ),
    );

    if (penawaran.id <= 0) return;
    void refreshIfOpen() {
      if (mounted) _muatUlangPin(appState);
    }

    final hasil = await openAppPage<HasilPenawaran>(
      context,
      AppRoutes.offerDetail(penawaran.id),
      extra: OfferRoutePreview(penawaran, onUnavailable: refreshIfOpen),
      fallback: (_) => DetailPenawaran(
        api: widget.api ?? appState.sharedPosts,
        ringkasan: penawaran,
        userId: appState.userId,
        onTidakTersedia: refreshIfOpen,
      ),
    );

    if (hasil != null && mounted) await _muatUlangPin(appState);
  }

  Future<void> _muatUlangPin(AppState appState) async {
    if (_sedangMuatUlang) return;
    setState(() => _sedangMuatUlang = true);
    try {
      await appState.refreshMapPins();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal menyegarkan pin peta. Coba lagi sebentar.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _sedangMuatUlang = false);
    }
  }

  void _tampilkanInfoPrivasi() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Privasi terjaga: pin peta dibulatkan ke 3 angka desimal (area umum), bukan alamat lengkap.',
          ),
        ),
      );
  }

  (MapPinCluster? klaster, int indeksPin) _cariPinDiKlaster(
    List<MapPinCluster> daftarKlaster,
    String idPin,
  ) {
    for (final klaster in daftarKlaster) {
      for (var i = 0; i < klaster.pins.length; i++) {
        if (klaster.pins[i].id == idPin) return (klaster, i);
      }
    }
    return (null, 0);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final daftarKlaster = appState.clusteredMapPins;
    final lokasiBawaan = appState.defaultLocation;
    final latPusat = lokasiBawaan?.latitude ?? _latBawaan;
    final lonPusat = lokasiBawaan?.longitude ?? _lonBawaan;
    final labelPusat = lokasiBawaan?.areaName ?? 'Area Depok';
    final idPengguna = appState.userId;

    final proyeksi = _ProyeksiPeta.dariKlaster(
      daftarKlaster: daftarKlaster,
      latPusat: latPusat,
      lonPusat: lonPusat,
    );
    final pusatNormalisasi = proyeksi.proyeksikan(latPusat, lonPusat);

    final idFokus = widget.focusOfferId ?? appState.focusedOfferIdForMap;
    var tampilkanBannerTidakTersedia = false;

    if (idFokus == null) {
      _idFokusTerakhir = null;
      _bannerTutup = false;
    } else {
      final (klasterCocok, indeksCocok) = _cariPinDiKlaster(
        daftarKlaster,
        idFokus,
      );
      if (klasterCocok != null) {
        if (idFokus != _idFokusTerakhir) {
          _idFokusTerakhir = idFokus;
          _kunciKlasterTerpilih = klasterCocok.clusterKey;
          _indeksPinTerpilih = indeksCocok;
          _bannerTutup = false;
          final posisiTarget = proyeksi.proyeksikan(
            klasterCocok.latitude,
            klasterCocok.longitude,
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _pusatkanKeTitik(posisiTarget);
          });
        }
      } else {
        if (idFokus != _idFokusTerakhir) {
          _idFokusTerakhir = idFokus;
          _bannerTutup = false;
        }
        tampilkanBannerTidakTersedia = !_bannerTutup;
      }
    }

    MapPinCluster? klasterTerpilih;
    if (daftarKlaster.isNotEmpty) {
      final aktif = daftarKlaster.firstWhere(
        (k) => k.clusterKey == _kunciKlasterTerpilih,
        orElse: () => daftarKlaster.first,
      );
      klasterTerpilih = aktif;
      _kunciKlasterTerpilih = aktif.clusterKey;
      if (_indeksPinTerpilih >= aktif.pins.length) _indeksPinTerpilih = 0;
    }

    if (!_sudahPusatAwal) {
      _sudahPusatAwal = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pusatkanKeTitik(pusatNormalisasi);
      });
    }

    final tampilkanDrawer =
        widget.focusOfferId == null || !Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const MainAppBar(title: 'Peta Berbagi'),
      drawer: tampilkanDrawer ? LeftDrawer() : null,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _controllerPeta,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(48),
              minScale: 0.75,
              maxScale: 2.8,
              child: SizedBox(
                width: _lebarKanvas,
                height: _tinggiKanvas,
                child: Stack(
                  children: [
                    CustomPaint(
                      size: const Size(_lebarKanvas, _tinggiKanvas),
                      painter: KanvasPetaDepok(
                        pusatNormalisasi: pusatNormalisasi,
                      ),
                    ),
                    Positioned(
                      left: pusatNormalisasi.dx * _lebarKanvas - 11,
                      top: pusatNormalisasi.dy * _tinggiKanvas - 11,
                      child: IgnorePointer(
                        child: Tooltip(
                          message: 'Pusat: $labelPusat',
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: AppColors.lime,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.tealDeep,
                                width: 2.5,
                              ),
                              boxShadow: AppColors.cardShadow,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (var i = 0; i < daftarKlaster.length; i++)
                      Builder(
                        builder: (_) {
                          final klaster = daftarKlaster[i];
                          final terpilih =
                              klasterTerpilih?.clusterKey == klaster.clusterKey;
                          final posisi = proyeksi.proyeksikan(
                            klaster.latitude,
                            klaster.longitude,
                          );
                          final adaMilikSaya =
                              idPengguna != null &&
                              klaster.pins.any(
                                (p) =>
                                    appState.getOfferById(p.id)?.pemilikId ==
                                    idPengguna,
                              );

                          return Positioned(
                            left:
                                posisi.dx * _lebarKanvas - (terpilih ? 28 : 22),
                            top:
                                posisi.dy * _tinggiKanvas -
                                (terpilih ? 28 : 22),
                            child: PinKlasterPeta(
                              nomorPin: i + 1,
                              jumlahKlaster: klaster.count,
                              adaMilikSaya: adaMilikSaya,
                              terpilih: terpilih,
                              onTap: () {
                                setState(() {
                                  _kunciKlasterTerpilih = klaster.clusterKey;
                                  _indeksPinTerpilih = 0;
                                });
                                appState.focusOfferOnMap(klaster.pins.first.id);
                              },
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppColors.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.lime,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.tealDeep,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Pusat: $labelPusat',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.bodyStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _tombolBulatPeta(
                          tooltip: 'Pusatkan ke lokasi bawaan',
                          onPressed: () => _pusatkanKeTitik(pusatNormalisasi),
                          ikon: const Icon(
                            Icons.my_location_rounded,
                            size: 20,
                            color: AppColors.teal,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _tombolBulatPeta(
                          tooltip: 'Muat ulang pin',
                          onPressed: _sedangMuatUlang
                              ? null
                              : () => _muatUlangPin(appState),
                          ikon: _sedangMuatUlang
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh_rounded,
                                  size: 20,
                                  color: AppColors.teal,
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChipOverlayPeta(
                            ikon: Icons.edit_location_alt_outlined,
                            label: 'Atur lokasi bawaan',
                            warnaLatar: AppColors.surface,
                            warnaTeks: AppColors.tealDeep,
                            onTap: _bukaLokasiTersimpan,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          ChipOverlayPeta(
                            ikon: Icons.shield_outlined,
                            label: 'Pin menunjukkan area umum',
                            warnaLatar: AppColors.olive,
                            warnaTeks: AppColors.oliveDark,
                            onTap: _tampilkanInfoPrivasi,
                          ),
                        ],
                      ),
                    ),
                    if (tampilkanBannerTidakTersedia) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          border: Border.all(
                            color: AppColors.warningFg.withValues(alpha: 0.35),
                          ),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: AppColors.warningFg,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Penawaran tidak lagi tersedia di peta',
                                style: AppTheme.bodyStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.warningFg,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tutup pesan',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              onPressed: () {
                                setState(() => _bannerTutup = true);
                                appState.focusOfferOnMap(null);
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.warningFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.lg,
            child: SafeArea(
              top: false,
              child: klasterTerpilih == null
                  ? EditorialCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Belum ada penawaran makanan aktif di peta saat ini.',
                              style: AppTheme.bodyStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _muatUlangPin(appState),
                            child: const Text('Muat ulang'),
                          ),
                        ],
                      ),
                    )
                  : KartuPratinjauKlaster(
                      klaster: klasterTerpilih,
                      indeksPinTerpilih: _indeksPinTerpilih,
                      onPilihIndeksPin: (idx) =>
                          setState(() => _indeksPinTerpilih = idx),
                      onTekanDetail: () => _bukaDetailPin(
                        appState,
                        klasterTerpilih!.pins[_indeksPinTerpilih],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tombolBulatPeta({
    required String tooltip,
    required VoidCallback? onPressed,
    required Widget ikon,
  }) => Material(
    color: AppColors.surface,
    shape: const CircleBorder(),
    elevation: 1,
    shadowColor: AppColors.shadow,
    child: IconButton(tooltip: tooltip, onPressed: onPressed, icon: ikon),
  );
}

class _ProyeksiPeta {
  const _ProyeksiPeta({
    required this.minLat,
    required this.maxLat,
    required this.minLon,
    required this.maxLon,
  });

  final double minLat, maxLat, minLon, maxLon;

  factory _ProyeksiPeta.dariKlaster({
    required List<MapPinCluster> daftarKlaster,
    required double latPusat,
    required double lonPusat,
  }) {
    var minLat = -6.3820,
        maxLat = -6.3540,
        minLon = 106.8050,
        maxLon = 106.8400;
    void sertakan(double lat, double lon) {
      if (lat < minLat) minLat = lat - 0.004;
      if (lat > maxLat) maxLat = lat + 0.004;
      if (lon < minLon) minLon = lon - 0.004;
      if (lon > maxLon) maxLon = lon + 0.004;
    }

    sertakan(latPusat, lonPusat);
    for (final k in daftarKlaster) {
      sertakan(k.latitude, k.longitude);
    }
    return _ProyeksiPeta(
      minLat: minLat,
      maxLat: maxLat,
      minLon: minLon,
      maxLon: maxLon,
    );
  }

  Offset proyeksikan(double lat, double lon) => Offset(
    ((lon - minLon) / math.max(maxLon - minLon, 0.001)).clamp(0.08, 0.92),
    ((maxLat - lat) / math.max(maxLat - minLat, 0.001)).clamp(0.08, 0.92),
  );
}
