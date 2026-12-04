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
  testWidgets('publikasi memvalidasi masukan dan memuat ulang papan', (
    tester,
  ) async {
    var sudahTerbit = false;
    var publikasi = 0;
    final api = SharedPostApi(
      readToken: () => 'token-pemilik',
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Token token-pemilik');
        switch ((request.method, request.url.path)) {
          case ('GET', '/api/posts/'):
            return jsonResponse({
              'count': sudahTerbit ? 1 : 0,
              'next': null,
              'results': [
                if (sudahTerbit)
                  penawaran(10, 'Sup sayur', 'Ambil di lobi depan.'),
              ],
            });
          case ('GET', '/api/foods/'):
            return jsonResponse({
              'next': null,
              'results': [
                {
                  'id': 4,
                  'name': 'Sup sayur',
                  'status': 'STORED',
                  'is_expired': false,
                },
                {
                  'id': 5,
                  'name': 'Nasi lama',
                  'status': 'STORED',
                  'is_expired': true,
                },
                {
                  'id': 6,
                  'name': 'Nasi ditawarkan',
                  'status': 'OFFERED',
                  'is_expired': false,
                },
              ],
            });
          case ('GET', '/api/locations/'):
            return jsonResponse({
              'next': null,
              'results': [
                {'id': 3, 'area_name': 'Beji'},
              ],
            });
          case ('GET', '/api/locations/pins/'):
            return jsonResponse([]);
          case ('POST', '/api/posts/'):
            expect(jsonDecode(request.body), {
              'food_item': 4,
              'location': 3,
              'description': 'Ambil di lobi depan.',
            });
            publikasi++;
            sudahTerbit = true;
            return jsonResponse(
              penawaran(10, 'Sup sayur', 'Ambil di lobi depan.'),
              201,
            );
          default:
            throw StateError(
              'Request tak terduga: ${request.method} ${request.url}',
            );
        }
      }),
    );

    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat Penawaran'));
    await tester.pumpAndSettle();

    final tombol = find.text('Terbitkan penawaran');
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan minimal 10 karakter.'), findsOneWidget);
    expect(publikasi, 0);

    final makanan = find.byKey(const ValueKey('food_item'));
    await tester.ensureVisible(makanan);
    await tester.tap(makanan);
    await tester.pumpAndSettle();
    expect(find.text('Nasi lama'), findsNothing);
    expect(find.text('Nasi ditawarkan'), findsNothing);
    await tester.tap(find.text('Sup sayur').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('location')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beji').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField),
      '  Ambil di lobi depan.  ',
    );
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    expect(publikasi, 1);
    expect(find.text('Penawaran diterbitkan.'), findsOneWidget);
    expect(find.text('Sup sayur'), findsOneWidget);
  });

  testWidgets('pemilik mengedit lokasi lalu menandai penawaran sudah diambil', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var lokasiId = 3;
    var petunjuk = 'Ambil di lobi lama.';
    var aktif = true;
    Map<String, Object> data(int id) => {
      ...penawaran(id, id == 8 ? 'Roti sendiri' : 'Roti tetangga', petunjuk),
      'owner': id == 8 ? 12 : 13,
      'location': lokasiId,
      'is_active': id != 8 || aktif,
    };
    final api = SharedPostApi(
      client: MockClient((request) async {
        switch ((request.method, request.url.path)) {
          case ('GET', '/api/posts/'):
            final daftar = [if (aktif) data(8), data(9)];
            return jsonResponse({
              'count': daftar.length,
              'next': null,
              'results': daftar,
            });
          case ('GET', '/api/posts/8/'):
            return jsonResponse(data(8));
          case ('GET', '/api/locations/'):
            return jsonResponse({
              'next': null,
              'results': [
                {'id': 3, 'area_name': 'Beji'},
                {'id': 7, 'area_name': 'Pondok Cina'},
              ],
            });
          case ('PATCH', '/api/posts/8/'):
            expect(jsonDecode(request.body), {
              'location': 7,
              'description': 'Ambil dekat gerbang baru.',
            });
            lokasiId = 7;
            petunjuk = 'Ambil dekat gerbang baru.';
            return jsonResponse(data(8));
          case ('POST', '/api/posts/8/complete/'):
            aktif = false;
            return jsonResponse(data(8));
          case ('GET', '/api/locations/pins/'):
            return jsonResponse([]);
          default:
            throw StateError(
              'Request tak terduga: ${request.method} ${request.url}',
            );
        }
      }),
    );

    await tester.pumpWidget(
      MaterialApp(home: PapanBerbagi(api: api, userId: 12)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kelola'), findsOneWidget);
    expect(find.text('Klaim'), findsOneWidget);
    await tester.ensureVisible(find.text('Kelola'));
    await tester.tap(find.text('Kelola'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('food_item')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('location')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pondok Cina').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField),
      'Ambil dekat gerbang baru.',
    );
    await tester.ensureVisible(find.text('Simpan perubahan'));
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(lokasiId, 7);

    await tester.ensureVisible(find.text('Kelola'));
    await tester.tap(find.text('Kelola'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tandai sudah diambil'));
    await tester.tap(find.text('Tandai sudah diambil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai'));
    await tester.pumpAndSettle();
    expect(aktif, isFalse);
    expect(find.text('Penawaran ditandai sudah diambil.'), findsOneWidget);
    expect(find.text('Roti sendiri'), findsNothing);
  });

  test(
    'hapus menerima respons kosong dan validasi DRF dipetakan ke kolom',
    () async {
      final api = SharedPostApi(
        client: MockClient((request) async {
          expect(request.url.path, '/api/posts/8/');
          if (request.method == 'DELETE') return http.Response('', 204);
          expect(request.method, 'PATCH');
          return jsonResponse({
            'description': ['Petunjuk terlalu pendek.'],
          }, 400);
        }),
      );

      await api.hapus(8);
      await expectLater(
        api.ubah(8, lokasiId: 3, petunjuk: 'pendek'),
        throwsA(
          isA<SharedPostException>().having(
            (error) => error.kesalahanKolom['description'],
            'pesan kolom petunjuk',
            'Petunjuk terlalu pendek.',
          ),
        ),
      );
    },
  );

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
