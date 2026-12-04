import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projekuaspbp/screens/papan_berbagi.dart';
import 'package:projekuaspbp/services/shared_post_api.dart';

Map<String, Object> penawaran(int id, String nama, String petunjuk) => {
  'id': id,
  'food_name': nama,
  'area_name': 'Beji',
  'description': petunjuk,
  'expiration_date': '2026-12-09',
  'is_active': true,
};

http.Response jsonResponse(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets('daftar memakai token dan Klaim memuat detail terbaru', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = SharedPostApi(
      baseUrl: Uri.https('test.example'),
      readToken: () async => 'token-uji',
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Token token-uji');
        switch (request.url.path) {
          case '/api/posts/':
            expect(request.url.queryParameters['page'], '1');
            return jsonResponse({
              'count': 1,
              'next': null,
              'results': [penawaran(8, 'Roti gandum', 'Ambil di lobi.')],
            });
          case '/api/locations/pins/':
            return jsonResponse([
              {'id': 8, 'category': 'Roti', 'distance_km': 0.35},
            ]);
          case '/api/posts/8/':
            return jsonResponse(
              penawaran(8, 'Roti gandum', 'Ambil di pos satpam.'),
            );
          default:
            throw StateError('Request tak terduga: ${request.url}');
        }
      }),
    );

    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('1 penawaran aktif'), findsOneWidget);
    expect(find.text('Beji · 350 m'), findsOneWidget);
    expect(find.text('Roti gandum'), findsOneWidget);

    await tester.tap(find.text('Klaim'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Penawaran'), findsOneWidget);
    expect(find.text('Ambil di pos satpam.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'kesalahan daftar dapat dicoba lagi dan data pin bersifat opsional',
    (tester) async {
      var jumlahRequest = 0;
      final api = SharedPostApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/locations/pins/') {
            return jsonResponse({'detail': 'Tidak tersedia'}, 503);
          }
          jumlahRequest++;
          if (jumlahRequest == 1) return jsonResponse({}, 500);
          return jsonResponse({
            'count': 1,
            'next': null,
            'results': [penawaran(8, 'Roti gandum', 'Ambil di lobi.')],
          });
        }),
      );

      await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
      await tester.pumpAndSettle();
      expect(find.text('Penawaran gagal dimuat.'), findsOneWidget);

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Roti gandum'), findsOneWidget);
      expect(find.text('Beji'), findsOneWidget);
      expect(jumlahRequest, 2);
    },
  );

  test(
    'lanjutan halaman memakai host API dan menggunakan kembali pin',
    () async {
      var requestPin = 0;
      final api = SharedPostApi(
        baseUrl: Uri.https('test.example'),
        client: MockClient((request) async {
          expect(request.url.host, 'test.example');
          if (request.url.path == '/api/locations/pins/') {
            requestPin++;
            return jsonResponse([]);
          }
          final halaman = int.parse(request.url.queryParameters['page']!);
          return jsonResponse({
            'count': 2,
            'next': halaman == 1
                ? 'https://host-lain.example/api/posts/?page=2'
                : null,
            'results': [
              penawaran(halaman, 'Makanan $halaman', 'Ambil di lobi.'),
            ],
          });
        }),
      );

      final pertama = await api.daftar();
      final berikutnya = await api.daftar(
        halaman: pertama.halamanBerikutnya!,
        pinSebelumnya: pertama.pin,
      );
      expect(pertama.penawaran.single.id, 1);
      expect(berikutnya.penawaran.single.id, 2);
      expect(berikutnya.halamanBerikutnya, isNull);
      expect(requestPin, 1);
    },
  );
}
