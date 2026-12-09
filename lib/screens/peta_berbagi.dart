import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../domain/repositories.dart';
import '../models/penawaran.dart';
import '../models/saved_location.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/editorial_card.dart';
import '../widgets/komponen_peta.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/peta_kanvas.dart';
import 'detail_penawaran.dart';
import 'lokasi_tersimpan.dart';

/// Halaman Peta Berbagi interaktif berbasis tile OpenStreetMap (Web Mercator)
/// yang menampilkan pin penawaran dalam klaster 3 desimal secara presisi.
class PetaBerbagi extends StatefulWidget {
  const PetaBerbagi({super.key, this.callbacks, this.api, this.focusOfferId});

  final TitikRouteCallbacks? callbacks;
  final SharedPostRepository? api;
  final String? focusOfferId;

  @override
  State<PetaBerbagi> createState() => _PetaBerbagiState();
}

class _PetaBerbagiState extends State<PetaBerbagi> {
  static const double _latBawaan = -6.364500;
  static const double _lonBawaan = 106.828600;
  static const int _zoomAwal = 14;

  double? _centerLat;
  double? _centerLon;
  int _zoom = _zoomAwal;
  int _zoomSaatMulaiPinch = _zoomAwal;
  Offset? _titikSentuhTerakhir;
  String? _idLokasiBawaanTerakhir;

  String? _kunciKlasterTerpilih;
  int _indeksPinTerpilih = 0;
  String? _idFokusTerakhir;
  bool _bannerTutup = false;
  bool _sedangMuatUlang = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _muatUlangPin(AppStateScope.read(context));
    });
  }

  void _pusatkanKeKoordinat(double lat, double lon, {int? zoom}) {
    setState(() {
      _centerLat = lat;
      _centerLon = lon;
      if (zoom != null) {
        _zoom = zoom.clamp(ProyeksiMercator.minZoom, ProyeksiMercator.maxZoom);
      }
    });
  }

  void _ubahZoom(int delta) {
    final next = (_zoom + delta).clamp(
      ProyeksiMercator.minZoom,
      ProyeksiMercator.maxZoom,
    );
    if (next == _zoom) return;
    setState(() => _zoom = next);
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
    if (!mounted) return;
    await _muatUlangPin(state);
    if (!mounted) return;
    final bawaan = state.defaultLocation;
    if (bawaan != null) {
      _idLokasiBawaanTerakhir = bawaan.id;
      _pusatkanKeKoordinat(bawaan.latitude, bawaan.longitude, zoom: _zoomAwal);
    }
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
            'Privasi terjaga: pin peta dibulatkan ke 3 angka desimal (~110 m), bukan alamat lengkap.',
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
    final labelPusat = lokasiBawaan?.areaName ?? 'Area UI Depok';
    final idPengguna = appState.userId;

    // Sinkronkan pusat awal ke lokasi bawaan pengguna saat pertama kali dibuka
    // atau saat lokasi bawaan berubah.
    if (_centerLat == null || _centerLon == null) {
      _centerLat = latPusat;
      _centerLon = lonPusat;
      _idLokasiBawaanTerakhir = lokasiBawaan?.id;
    } else if (lokasiBawaan?.id != _idLokasiBawaanTerakhir &&
        lokasiBawaan != null &&
        (widget.focusOfferId ?? appState.focusedOfferIdForMap) == null) {
      _idLokasiBawaanTerakhir = lokasiBawaan.id;
      _centerLat = lokasiBawaan.latitude;
      _centerLon = lokasiBawaan.longitude;
    }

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
          _centerLat = klasterCocok.latitude;
          _centerLon = klasterCocok.longitude;
          _zoom = 15;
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

    final tampilkanDrawer =
        widget.focusOfferId == null || !Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const MainAppBar(title: 'Peta Berbagi'),
      drawer: tampilkanDrawer ? LeftDrawer() : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = Size(
            math.max(constraints.maxWidth, 1),
            math.max(constraints.maxHeight, 1),
          );
          final proyeksi = ProyeksiMercator(
            centerLat: _centerLat ?? latPusat,
            centerLon: _centerLon ?? lonPusat,
            zoom: _zoom,
            viewportSize: viewport,
          );
          final posPusat = proyeksi.latLonToViewport(latPusat, lonPusat);

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: () => _ubahZoom(1),
                  onScaleStart: (details) {
                    _zoomSaatMulaiPinch = _zoom;
                    _titikSentuhTerakhir = details.localFocalPoint;
                  },
                  onScaleUpdate: (details) {
                    final prev = _titikSentuhTerakhir;
                    _titikSentuhTerakhir = details.localFocalPoint;
                    var nextLat = _centerLat ?? latPusat;
                    var nextLon = _centerLon ?? lonPusat;
                    var nextZoom = _zoom;

                    if (prev != null) {
                      final delta = details.localFocalPoint - prev;
                      if (delta != Offset.zero) {
                        final shifted = proyeksi.panByScreenDelta(delta);
                        nextLat = shifted.lat;
                        nextLon = shifted.lon;
                      }
                    }

                    if ((details.scale - 1.0).abs() > 0.18) {
                      final zoomDelta =
                          (math.log(details.scale) / math.ln2).round();
                      nextZoom = (_zoomSaatMulaiPinch + zoomDelta).clamp(
                        ProyeksiMercator.minZoom,
                        ProyeksiMercator.maxZoom,
                      );
                    }

                    if (nextLat != _centerLat ||
                        nextLon != _centerLon ||
                        nextZoom != _zoom) {
                      setState(() {
                        _centerLat = nextLat;
                        _centerLon = nextLon;
                        _zoom = nextZoom;
                      });
                    }
                  },
                  onScaleEnd: (_) => _titikSentuhTerakhir = null,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: LapisanTilePeta(
                          proyeksi: proyeksi,
                          pusatLokasi: posPusat,
                        ),
                      ),
                      if (posPusat.dx >= -40 &&
                          posPusat.dx <= viewport.width + 40 &&
                          posPusat.dy >= -40 &&
                          posPusat.dy <= viewport.height + 40)
                        Positioned(
                          left: posPusat.dx - 11,
                          top: posPusat.dy - 11,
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
                                klasterTerpilih?.clusterKey ==
                                klaster.clusterKey;
                            final posisi = proyeksi.latLonToViewport(
                              klaster.latitude,
                              klaster.longitude,
                            );
                            if (posisi.dx < -60 ||
                                posisi.dx > viewport.width + 60 ||
                                posisi.dy < -60 ||
                                posisi.dy > viewport.height + 60) {
                              return const SizedBox.shrink();
                            }
                            final adaMilikSaya =
                                idPengguna != null &&
                                klaster.pins.any(
                                  (p) =>
                                      appState.getOfferById(p.id)?.pemilikId ==
                                      idPengguna,
                                );

                            return Positioned(
                              left: posisi.dx - (terpilih ? 28 : 22),
                              top: posisi.dy - (terpilih ? 28 : 22),
                              child: PinKlasterPeta(
                                nomorPin: i + 1,
                                jumlahKlaster: klaster.count,
                                adaMilikSaya: adaMilikSaya,
                                terpilih: terpilih,
                                onTap: () {
                                  setState(() {
                                    _kunciKlasterTerpilih = klaster.clusterKey;
                                    _indeksPinTerpilih = 0;
                                    _centerLat = klaster.latitude;
                                    _centerLon = klaster.longitude;
                                  });
                                  appState.focusOfferOnMap(
                                    klaster.pins.first.id,
                                  );
                                },
                              ),
                            );
                          },
                        ),
                    ],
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
                              onPressed: () => _pusatkanKeKoordinat(
                                latPusat,
                                lonPusat,
                                zoom: _zoomAwal,
                              ),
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
                                color: AppColors.warningFg.withValues(
                                  alpha: 0.35,
                                ),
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
                right: AppSpacing.lg,
                top: viewport.height * 0.34,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _tombolBulatPeta(
                      key: const Key('map-zoom-in-btn'),
                      tooltip: 'Perbesar peta',
                      onPressed: _zoom < ProyeksiMercator.maxZoom
                          ? () => _ubahZoom(1)
                          : null,
                      ikon: const Icon(
                        Icons.add_rounded,
                        size: 20,
                        color: AppColors.tealDeep,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _tombolBulatPeta(
                      key: const Key('map-zoom-out-btn'),
                      tooltip: 'Perkecil peta',
                      onPressed: _zoom > ProyeksiMercator.minZoom
                          ? () => _ubahZoom(-1)
                          : null,
                      ikon: const Icon(
                        Icons.remove_rounded,
                        size: 20,
                        color: AppColors.tealDeep,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.lg,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Text(
                          '© OpenStreetMap contributors',
                          style: AppTheme.bodyStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      klasterTerpilih == null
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
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tombolBulatPeta({
    Key? key,
    required String tooltip,
    required VoidCallback? onPressed,
    required Widget ikon,
  }) => Material(
    key: key,
    color: AppColors.surface,
    shape: const CircleBorder(),
    elevation: 1,
    shadowColor: AppColors.shadow,
    child: IconButton(tooltip: tooltip, onPressed: onPressed, icon: ikon),
  );
}
