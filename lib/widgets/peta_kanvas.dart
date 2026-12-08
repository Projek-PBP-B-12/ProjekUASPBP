import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// CustomPainter ilustrasi peta kawasan Depok, Kampus UI, dan Jl. Margonda Raya.
class KanvasPetaDepok extends CustomPainter {
  const KanvasPetaDepok({required this.pusatNormalisasi});

  final Offset pusatNormalisasi;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF3F3EA));

    final catTaman = Paint()..color = const Color(0xFFD9E4C7);
    final hutanUi = Path()
      ..moveTo(w * 0.42, h * 0.44)
      ..quadraticBezierTo(w * 0.56, h * 0.36, w * 0.78, h * 0.44)
      ..lineTo(w * 0.84, h * 0.80)
      ..quadraticBezierTo(w * 0.62, h * 0.86, w * 0.44, h * 0.78)
      ..close();
    canvas.drawPath(hutanUi, Paint()..color = AppColors.olive);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.14, w * 0.24, h * 0.18),
        const Radius.circular(28),
      ),
      catTaman,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.52, h * 0.52, w * 0.24, h * 0.24),
        const Radius.circular(36),
      ),
      catTaman,
    );

    final catBlok = Paint()..color = const Color(0xFFE9EBE0);
    for (final persegi in [
      Rect.fromLTWH(w * 0.10, h * 0.38, 120, 88),
      Rect.fromLTWH(w * 0.28, h * 0.28, 110, 80),
      Rect.fromLTWH(w * 0.12, h * 0.54, 130, 96),
      Rect.fromLTWH(w * 0.18, h * 0.70, 140, 86),
      Rect.fromLTWH(w * 0.62, h * 0.16, 130, 92),
      Rect.fromLTWH(w * 0.76, h * 0.28, 120, 90),
      Rect.fromLTWH(w * 0.42, h * 0.14, 118, 78),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(persegi, const Radius.circular(14)),
        catBlok,
      );
    }

    final catAir = Paint()..color = const Color(0xFFCDE6E4);
    final tepiAir = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final danauUi = Path()
      ..moveTo(w * 0.57, h * 0.56)
      ..cubicTo(w * 0.66, h * 0.52, w * 0.73, h * 0.60, w * 0.68, h * 0.68)
      ..cubicTo(w * 0.62, h * 0.74, w * 0.53, h * 0.66, w * 0.57, h * 0.56)
      ..close();
    final danauSalam = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(w * 0.49, h * 0.66),
          width: 72,
          height: 44,
        ),
      );
    for (final danau in [danauUi, danauSalam]) {
      canvas.drawPath(danau, catAir);
      canvas.drawPath(danau, tepiAir);
    }

    void gambarJalan(List<List<Offset>> jalur, double luar, double dalam) {
      final catLuar = Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = luar;
      final catDalam = Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = dalam;
      for (final titik in jalur) {
        final garis = Path()..moveTo(titik.first.dx, titik.first.dy);
        for (var i = 1; i < titik.length; i++) {
          garis.lineTo(titik[i].dx, titik[i].dy);
        }
        canvas.drawPath(garis, catLuar);
        canvas.drawPath(garis, catDalam);
      }
    }

    gambarJalan([
      [Offset(w * 0.04, h * 0.34), Offset(w * 0.44, h * 0.36), Offset(w * 0.68, h * 0.26)],
      [Offset(w * 0.06, h * 0.58), Offset(w * 0.38, h * 0.54), Offset(w * 0.54, h * 0.46)],
      [Offset(w * 0.24, h * 0.08), Offset(w * 0.26, h * 0.52), Offset(w * 0.32, h * 0.90)],
      [Offset(w * 0.40, h * 0.10), Offset(w * 0.42, h * 0.48), Offset(w * 0.42, h * 0.84)],
    ], 9, 6);

    gambarJalan([
      [Offset(w * 0.78, h * 0.04), Offset(w * 0.75, h * 0.42), Offset(w * 0.80, h * 0.94)],
      [Offset(w * 0.04, h * 0.74), Offset(w * 0.36, h * 0.68), Offset(w * 0.52, h * 0.46), Offset(w * 0.76, h * 0.38)],
      [Offset(w * 0.08, h * 0.20), Offset(w * 0.52, h * 0.22), Offset(w * 0.92, h * 0.18)],
    ], 14, 10);

    canvas.drawLine(
      Offset(w * 0.72, h * 0.04),
      Offset(w * 0.70, h * 0.94),
      Paint()
        ..color = AppColors.textSecondary.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final pusat = Offset(pusatNormalisasi.dx * w, pusatNormalisasi.dy * h);
    canvas.drawCircle(
      pusat,
      w * 0.24,
      Paint()..color = AppColors.teal.withValues(alpha: 0.06),
    );
    canvas.drawCircle(
      pusat,
      w * 0.24,
      Paint()
        ..color = AppColors.teal.withValues(alpha: 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    for (final (teks, posisi, ukuran, tebal, warna) in [
      ('Beji', Offset(w * 0.36, h * 0.24), 13.0, true, AppColors.textSecondary),
      ('Kukusan', Offset(w * 0.16, h * 0.49), 13.0, true, AppColors.textSecondary),
      ('Kukusan Teknik', Offset(w * 0.18, h * 0.79), 12.0, false, AppColors.textSecondary),
      ('Kampus UI', Offset(w * 0.50, h * 0.41), 13.0, true, AppColors.textSecondary),
      ('Danau UI', Offset(w * 0.58, h * 0.62), 11.5, false, AppColors.tealDark),
      ('Pondok Cina', Offset(w * 0.67, h * 0.20), 12.5, true, AppColors.textSecondary),
      ('Jl. Margonda Raya', Offset(w * 0.77, h * 0.48), 11.0, false, AppColors.textSecondary),
    ]) {
      (TextPainter(
        text: TextSpan(
          text: teks,
          style: TextStyle(
            fontSize: ukuran,
            fontWeight: tebal ? FontWeight.w700 : FontWeight.w500,
            color: warna.withValues(alpha: 0.82),
            letterSpacing: 0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout())
          .paint(canvas, posisi);
    }
  }

  @override
  bool shouldRepaint(covariant KanvasPetaDepok oldDelegate) =>
      oldDelegate.pusatNormalisasi != pusatNormalisasi;
}