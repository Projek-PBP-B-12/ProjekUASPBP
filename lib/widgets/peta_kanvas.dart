import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'food_artwork.dart';

/// Proyeksi Web Mercator (EPSG:3857) standar OpenStreetMap untuk memetakan
/// koordinat lintang/bujur ke piksel layar secara akurat di seluruh dunia.
class ProyeksiMercator {
  const ProyeksiMercator({
    required this.centerLat,
    required this.centerLon,
    required this.zoom,
    required this.viewportSize,
    this.anchorY = 0.44,
  });

  static const double tileSize = 256.0;
  static const int minZoom = 5;
  static const int maxZoom = 18;
  static const double _maxLat = 85.05112878;

  final double centerLat;
  final double centerLon;
  final int zoom;
  final Size viewportSize;
  final double anchorY;

  Offset get anchor =>
      Offset(viewportSize.width / 2, viewportSize.height * anchorY);

  Offset get centerWorld => latLonToWorld(centerLat, centerLon, zoom);

  Offset get originWorld => centerWorld - anchor;

  /// Mengubah `(lat, lon)` ke koordinat piksel dunia pada tingkat [zoom].
  static Offset latLonToWorld(double lat, double lon, int zoom) {
    final scale = tileSize * (1 << zoom);
    final clampedLat = lat.clamp(-_maxLat, _maxLat);
    final latRad = clampedLat * math.pi / 180.0;
    final mercN = math.log(math.tan(latRad) + 1.0 / math.cos(latRad));
    final x = ((lon + 180.0) / 360.0) * scale;
    final y = ((1.0 - mercN / math.pi) / 2.0) * scale;
    return Offset(x, y);
  }

  /// Mengubah koordinat piksel dunia kembali menjadi `(lat, lon)`.
  static ({double lat, double lon}) worldToLatLon(Offset world, int zoom) {
    final scale = tileSize * (1 << zoom);
    final lon = ((world.dx / scale) * 360.0 - 180.0).clamp(-180.0, 180.0);
    final n = math.pi - 2.0 * math.pi * (world.dy / scale);
    final lat =
        ((180.0 / math.pi) * math.atan(0.5 * (math.exp(n) - math.exp(-n))))
            .clamp(-_maxLat, _maxLat);
    return (lat: lat, lon: lon);
  }

  /// Jumlah meter nyata per piksel pada lintang [lat] dan [zoom].
  static double metersPerPixel(double lat, int zoom) {
    final rad = lat.clamp(-_maxLat, _maxLat) * math.pi / 180.0;
    return 156543.03392 * math.cos(rad) / (1 << zoom);
  }

  /// Menghitung posisi layar (viewport) dari koordinat `(lat, lon)`.
  Offset latLonToViewport(double lat, double lon) =>
      latLonToWorld(lat, lon, zoom) - originWorld;

  /// Mengonversi jarak meter nyata menjadi radius piksel pada viewport saat ini.
  double metersToPixels(double meters, {double? atLat}) =>
      meters / metersPerPixel(atLat ?? centerLat, zoom);

  /// Menggeser pusat peta berdasarkan delta piksel layar (saat pengguna menggeser).
  ({double lat, double lon}) panByScreenDelta(Offset delta) =>
      worldToLatLon(centerWorld - delta, zoom);

  /// Menentukan tingkat zoom terbaik agar seluruh titik terlihat dalam viewport.
  static int idealZoomForBounds({
    required double minLat,
    required double maxLat,
    required double minLon,
    required double maxLon,
    required Size viewportSize,
    int fallbackZoom = 14,
  }) {
    if ((maxLat - minLat).abs() < 0.0005 && (maxLon - minLon).abs() < 0.0005) {
      return fallbackZoom;
    }
    final usableW = math.max(viewportSize.width - 96, 160.0);
    final usableH = math.max(viewportSize.height * 0.48, 160.0);
    for (var z = 16; z >= minZoom; z--) {
      final nw = latLonToWorld(maxLat, minLon, z);
      final se = latLonToWorld(minLat, maxLon, z);
      if ((se.dx - nw.dx).abs() <= usableW &&
          (se.dy - nw.dy).abs() <= usableH) {
        return z;
      }
    }
    return minZoom;
  }
}

/// Lapisan peta berbasis tile OpenStreetMap asli dengan fallback
/// grid bersih saat jaringan tidak tersedia atau saat pengujian otomatis.
class LapisanTilePeta extends StatelessWidget {
  const LapisanTilePeta({
    super.key,
    required this.proyeksi,
    required this.pusatLokasi,
    this.radiusMeter = 2000,
  });

  static const Map<String, String> _tileHeaders = {
    'User-Agent':
        'TitikLaparMobile/1.0 (https://justin-evan-titiklapar.pws.cs.ui.ac.id)',
  };

  final ProyeksiMercator proyeksi;
  final Offset pusatLokasi;
  final double radiusMeter;

  static String tileUrl(int zoom, int x, int y) =>
      'https://tile.openstreetmap.org/$zoom/$x/$y.png';

  @override
  Widget build(BuildContext context) {
    final origin = proyeksi.originWorld;
    final view = proyeksi.viewportSize;
    final zoom = proyeksi.zoom;
    final tileCount = 1 << zoom;

    final minTx = (origin.dx / ProyeksiMercator.tileSize).floor();
    final maxTx = ((origin.dx + view.width) / ProyeksiMercator.tileSize).floor();
    final minTy = (origin.dy / ProyeksiMercator.tileSize).floor();
    final maxTy =
        ((origin.dy + view.height) / ProyeksiMercator.tileSize).floor();

    final radiusPx = proyeksi.metersToPixels(radiusMeter);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _GridLatarPeta(originWorld: origin),
          ),
          if (FoodArtwork.enableNetworkImages)
            for (var tx = minTx; tx <= maxTx; tx++)
              for (var ty = minTy; ty <= maxTy; ty++)
                if (ty >= 0 && ty < tileCount)
                  Positioned(
                    left: tx * ProyeksiMercator.tileSize - origin.dx,
                    top: ty * ProyeksiMercator.tileSize - origin.dy,
                    width: ProyeksiMercator.tileSize + 0.5,
                    height: ProyeksiMercator.tileSize + 0.5,
                    child: Image.network(
                      tileUrl(
                        zoom,
                        ((tx % tileCount) + tileCount) % tileCount,
                        ty,
                      ),
                      headers: kIsWeb ? null : _tileHeaders,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
          IgnorePointer(
            child: CustomPaint(
              painter: _LingkaranRadiusPeta(
                pusat: pusatLokasi,
                radiusPx: radiusPx,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridLatarPeta extends CustomPainter {
  const _GridLatarPeta({required this.originWorld});

  final Offset originWorld;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF3F3EA));
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    const step = 64.0;
    final startX = -(originWorld.dx % step);
    final startY = -(originWorld.dy % step);
    for (var x = startX; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = startY; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridLatarPeta oldDelegate) =>
      oldDelegate.originWorld != originWorld;
}

class _LingkaranRadiusPeta extends CustomPainter {
  const _LingkaranRadiusPeta({required this.pusat, required this.radiusPx});

  final Offset pusat;
  final double radiusPx;

  @override
  void paint(Canvas canvas, Size size) {
    if (radiusPx < 8 || radiusPx > size.longestSide * 3) return;
    canvas.drawCircle(
      pusat,
      radiusPx,
      Paint()..color = AppColors.teal.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      pusat,
      radiusPx,
      Paint()
        ..color = AppColors.teal.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _LingkaranRadiusPeta oldDelegate) =>
      oldDelegate.pusat != pusat || oldDelegate.radiusPx != radiusPx;
}
