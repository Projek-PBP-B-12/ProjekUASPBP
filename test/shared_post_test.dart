import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projekuaspbp/main.dart';
import 'package:projekuaspbp/models/penawaran.dart';
import 'package:projekuaspbp/models/saved_location.dart';
import 'package:projekuaspbp/screens/beranda.dart';
import 'package:projekuaspbp/screens/lokasi_tersimpan.dart';
import 'package:projekuaspbp/screens/makananku/makananku.dart';
import 'package:projekuaspbp/screens/papan_berbagi.dart';
import 'package:projekuaspbp/screens/peta_berbagi.dart';
import 'package:projekuaspbp/services/shared_post_api.dart';
import 'package:projekuaspbp/services/session_storage.dart';
import 'package:projekuaspbp/state/app_state.dart';
import 'package:projekuaspbp/widgets/penawaran_card.dart';
import 'package:projekuaspbp/widgets/status_badge.dart';

final _tanggalKedaluwarsa = DateTime.now()
    .toUtc()
    .add(const Duration(days: 3, hours: 7))
    .toIso8601String()
    .split('T')
    .first;

Map<String, Object> penawaran(int id, String nama, String petunjuk) => {
  'id': id,
  'food_name': nama,
  'area_name': 'Beji',
  'description': petunjuk,
  'expiration_date': _tanggalKedaluwarsa,
  'is_active': true,
};

http.Response jsonResponse(Object isi, [int status = 200]) => http.Response(
  jsonEncode(isi),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('tautan WhatsApp hanya dibuat untuk nomor internasional yang valid', () {
    const kontak = KontakDonor(namaPengguna: 'donor', whatsapp: '628123456789');
    expect(kontak.tautanWhatsApp, Uri.https('wa.me', '/628123456789'));

    for (final nomor in [
      null,
      '',
      '08123456789',
      '+628123456789',
      '628/123456',
    ]) {
      expect(
        KontakDonor(namaPengguna: 'donor', whatsapp: nomor).tautanWhatsApp,
        isNull,
      );
    }
  });

  test(
    'radius dan Terdekat memperhitungkan penawaran dari seluruh halaman',
    () async {
      final halamanDiminta = <String>[];
      var pinDiminta = 0;
      final api = SharedPostApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/locations/pins/') {
            pinDiminta++;
            return jsonResponse([
              {'id': 1, 'distance_km': 4.5},
              {'id': 2, 'distance_km': 1.8},
              {'id': 3, 'distance_km': 0.6},
              {'id': 4, 'distance_km': 2.0},
              {'id': 5, 'distance_km': null},
              {'id': 6, 'distance_km': 1.8},
            ]);
          }
          final query = request.url.queryParameters;
          expect(query['search'], 'sayur');
          expect(query['category'], 'VEGETABLE');
          expect(query['mine'], '1');
          final halaman = query['page']!;
          halamanDiminta.add(halaman);
          final ids = halaman == '1' ? [1, 2] : [3, 4, 5, 6];
          return jsonResponse({
            'count': 6,
            'next': halaman == '1' ? '/api/posts/?page=2' : null,
            'results': [
              for (final id in ids)
                penawaran(id, 'Sayur $id', 'Ambil di lobi.'),
            ],
          });
        }),
      );

      final hasil = await api.daftar(
        kataKunci: 'sayur',
        kategori: KategoriPenawaran.sayuran,
        milikSaya: true,
        radius: RadiusPenawaran.dua,
        urutan: UrutanPenawaran.terdekat,
      );
      expect(halamanDiminta, ['1', '2']);
      expect(pinDiminta, 1);
      expect(hasil.jarakTersedia, isTrue);
      expect(hasil.penawaran.map((item) => item.id), [3, 2, 6, 4]);
      expect(hasil.jumlah, 4);
      expect(hasil.halamanBerikutnya, isNull);

      final semua = await api.daftar(
        kataKunci: 'sayur',
        kategori: KategoriPenawaran.sayuran,
        milikSaya: true,
        urutan: UrutanPenawaran.terdekat,
        pinSebelumnya: hasil.pin,
      );
      expect(semua.penawaran.map((item) => item.id), [3, 2, 6, 4, 1, 5]);
      expect(pinDiminta, 1);
    },
  );

  testWidgets(
    'papan memakai 2 km lalu dapat menampilkan semua area dengan urutan Terbaru',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 1100);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final api = SharedPostApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/locations/pins/') {
            return jsonResponse([
              {'id': 1, 'distance_km': 4.5},
              {'id': 2, 'distance_km': 1.2},
              {'id': 3, 'distance_km': 0.5},
            ]);
          }
          return jsonResponse({
            'count': 3,
            'next': null,
            'results': [
              penawaran(1, 'Sup jauh', 'Ambil di lobi.'),
              penawaran(2, 'Nasi sedang', 'Ambil di lobi.'),
              penawaran(3, 'Roti dekat', 'Ambil di lobi.'),
            ],
          });
        }),
      );

      await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
      await tester.pumpAndSettle();
      expect(find.text('Radius 2 km'), findsOneWidget);
      expect(find.text('Terdekat'), findsOneWidget);
      expect(find.text('Semua Penawaran (2)'), findsOneWidget);
      expect(find.text('Sup jauh'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Roti dekat')).dy,
        lessThan(tester.getTopLeft(find.text('Nasi sedang')).dy),
      );

      await tester.tap(find.byKey(const ValueKey('urutan-penawaran')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(PopupMenuItem<UrutanPenawaran>, 'Terbaru'),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Nasi sedang')).dy,
        lessThan(tester.getTopLeft(find.text('Roti dekat')).dy),
      );

      await tester.tap(find.byKey(const ValueKey('radius-penawaran')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(PopupMenuItem<RadiusPenawaran>, 'Semua area'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Semua Penawaran (3)'), findsOneWidget);
      expect(find.text('Sup jauh'), findsOneWidget);
    },
  );

  testWidgets(
    'pencarian menunda permintaan dan mengabaikan hasil yang terlambat',
    (tester) async {
      final hasilLambat = Completer<http.Response>();
      final pencarian = <String>[];
      final api = SharedPostApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/locations/pins/') {
            return jsonResponse([]);
          }
          final kata = request.url.queryParameters['search'] ?? '';
          pencarian.add(kata);
          if (kata == 'roti') return hasilLambat.future;
          return jsonResponse({
            'count': 1,
            'next': null,
            'results': [
              penawaran(
                1,
                kata.isEmpty ? 'Penawaran awal' : 'Sup Beji',
                'Ambil di lobi.',
              ),
            ],
          });
        }),
      );

      await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
      await tester.pumpAndSettle();
      expect(pencarian, ['']);

      final kolom = find.byKey(const ValueKey('cari-penawaran'));
      await tester.enterText(kolom, 'r');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.enterText(kolom, '  roti  ');
      await tester.pump(const Duration(milliseconds: 349));
      expect(pencarian, ['']);
      await tester.pump(const Duration(milliseconds: 1));
      expect(pencarian, ['', 'roti']);

      await tester.enterText(kolom, 'Beji');
      hasilLambat.complete(
        jsonResponse({
          'count': 1,
          'next': null,
          'results': [penawaran(2, 'Roti lama', 'Ambil di lobi.')],
        }),
      );
      await tester.pump();
      expect(find.text('Roti lama'), findsNothing);
      expect(pencarian, ['', 'roti']);

      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(pencarian, ['', 'roti', 'Beji']);
      expect(find.text('Sup Beji'), findsOneWidget);
      expect(find.text('Roti lama'), findsNothing);

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(pencarian.last, '');
      expect(find.text('Penawaran awal'), findsOneWidget);
    },
  );

  testWidgets(
    'filter kategori dan milik saya tetap berlaku saat paginasi diulang',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 950);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final permintaan = <Map<String, String>>[];
      var gagalHalamanDua = true;
      final api = SharedPostApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/locations/pins/') {
            return jsonResponse([]);
          }
          final query = request.url.queryParameters;
          permintaan.add(query);
          final milik = query['mine'] == '1';
          final halamanDua = query['page'] == '2';
          if (halamanDua && gagalHalamanDua) {
            gagalHalamanDua = false;
            return jsonResponse({}, 500);
          }
          return jsonResponse({
            'count': milik ? 2 : 1,
            'next': milik && !halamanDua ? '/api/posts/?page=2' : null,
            'results': [
              if (milik)
                penawaran(
                  halamanDua ? 3 : 2,
                  halamanDua ? 'Kangkung saya' : 'Bayam saya',
                  'Ambil di lobi.',
                )
              else
                penawaran(
                  1,
                  query.containsKey('category')
                      ? 'Bayam tetangga'
                      : 'Roti tetangga',
                  'Ambil di lobi.',
                ),
            ],
          });
        }),
      );

      await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
      await tester.pumpAndSettle();
      expect(find.text('Roti tetangga'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Sayuran'));
      await tester.pumpAndSettle();
      expect(permintaan.last, {'page': '1', 'category': 'VEGETABLE'});
      expect(find.text('Bayam tetangga'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tab-penawaran-1')));
      await tester.pumpAndSettle();
      expect(permintaan.last, {
        'page': '1',
        'category': 'VEGETABLE',
        'mine': '1',
      });
      expect(find.text('Bayam saya'), findsOneWidget);
      expect(find.text('Bayam tetangga'), findsNothing);

      await tester.tap(find.text('Lihat lebih banyak penawaran'));
      await tester.pumpAndSettle();
      expect(find.text('Penawaran gagal dimuat.'), findsOneWidget);
      expect(find.text('Bayam saya'), findsOneWidget);
      final cobaLagi = find.text('Coba lagi');
      await tester.ensureVisible(cobaLagi);
      await tester.pumpAndSettle();
      await tester.tap(cobaLagi.hitTestable());
      await tester.pumpAndSettle();
      expect(permintaan.sublist(permintaan.length - 2), [
        {'page': '2', 'category': 'VEGETABLE', 'mine': '1'},
        {'page': '2', 'category': 'VEGETABLE', 'mine': '1'},
      ]);
      expect(find.text('Kangkung saya'), findsOneWidget);

      final semuaPenawaran = find.byKey(const ValueKey('tab-penawaran-0'));
      await tester.ensureVisible(semuaPenawaran);
      await tester.pumpAndSettle();
      await tester.tap(semuaPenawaran.hitTestable());
      await tester.pumpAndSettle();
      expect(permintaan.last, {'page': '1', 'category': 'VEGETABLE'});
      expect(find.text('Bayam tetangga'), findsOneWidget);
      expect(find.text('Bayam saya'), findsNothing);
    },
  );

  testWidgets('kategori bisa diseret dengan mouse pada layar sempit', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = SharedPostApi(
      client: MockClient(
        (request) async => jsonResponse(
          request.url.path == '/api/locations/pins/'
              ? []
              : {'count': 0, 'next': null, 'results': []},
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();

    final kategori = find.byKey(const ValueKey('kategori-penawaran'));
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: kategori, matching: find.byType(Scrollable)),
    );
    expect(scroll.position.pixels, 0);
    await tester.drag(
      kategori,
      const Offset(-180, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, greaterThan(0));
  });

  testWidgets('ukuran tombol Papan Berbagi mengikuti frame Figma 390', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final api = SharedPostApi(
      client: MockClient(
        (request) async => jsonResponse(
          request.url.path == '/api/locations/pins/'
              ? []
              : {
                  'count': 2,
                  'next': '/api/posts/?page=2',
                  'results': [penawaran(1, 'Roti', 'Ambil di lobi.')],
                },
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();

    expect(
      {
        'Tawarkan': tester
            .getSize(find.widgetWithText(FilledButton, '+ Tawarkan'))
            .height,
        'Lihat Detail': tester
            .getSize(find.widgetWithText(FilledButton, 'Lihat Detail'))
            .height,
        'Kategori aktif': tester
            .getSize(find.widgetWithText(ChoiceChip, 'Semua'))
            .height,
        'Kategori biasa': tester
            .getSize(find.widgetWithText(ChoiceChip, 'Buah'))
            .height,
        'Semua Penawaran': tester.getSize(
          find.byKey(const ValueKey('tab-penawaran-0')),
        ),
        'Penawaran Saya': tester.getSize(
          find.byKey(const ValueKey('tab-penawaran-1')),
        ),
        'Paginasi': tester.getSize(
          find.widgetWithText(OutlinedButton, 'Lihat lebih banyak penawaran'),
        ),
      },
      {
        'Tawarkan': 25.0,
        'Lihat Detail': 25.0,
        'Kategori aktif': 27.0,
        'Kategori biasa': 29.0,
        'Semua Penawaran': const Size(171, 32),
        'Penawaran Saya': const Size(171, 32),
        'Paginasi': const Size(350, 34),
      },
    );
  });

  for (final (label, tujuan) in [
    ('Beranda', Beranda),
    ('Makananku', MakanankuScreen),
    ('Peta Berbagi', PetaBerbagi),
  ]) {
    testWidgets('sidebar membuka $label', (tester) async {
      final state = AppState(
        storage: MemorySessionStorage(
          const SessionData(token: 'uji', userId: 1, username: 'donor'),
        ),
        httpClient: MockClient((request) async {
          expect(request.headers['authorization'], 'Token uji');
          return jsonResponse(switch (request.url.path) {
            '/api/profile/' => {'id': 1, 'username': 'donor'},
            '/api/locations/pins/' => [],
            _ => {'count': 0, 'next': null, 'results': []},
          });
        }),
      );
      await state.restoreSession();
      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Papan Berbagi'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, label));
      await tester.pumpAndSettle();

      expect(find.byType(tujuan), findsOneWidget);
      expect(find.byType(PapanBerbagi), findsNothing);
    });
  }

  testWidgets('form bisa dicoba ulang lalu memvalidasi dan menerbitkan', (
    tester,
  ) async {
    var sudahTerbit = false;
    var publikasi = 0;
    var permintaanMakanan = 0;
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
            if (++permintaanMakanan == 1) return jsonResponse({}, 503);
            return jsonResponse({
              'next': null,
              'results': [
                {
                  'id': 4,
                  'name': 'Sup sayur',
                  'category': 'VEGETABLE',
                  'expiration_date': _tanggalKedaluwarsa,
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
                {
                  'id': 3,
                  'area_name': 'Beji',
                  'latitude': '-6.36100',
                  'longitude': '106.82100',
                },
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
    await tester.tap(find.text('+ Tawarkan'));
    await tester.pumpAndSettle();
    expect(find.text('Buat penawaran'), findsNothing);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(permintaanMakanan, 2);

    Future<void> geserKe(Finder target, {double delta = 160}) async {
      await tester.scrollUntilVisible(
        target,
        delta,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    final tombol = find.text('Buat penawaran');
    await geserKe(tombol);
    await tester.tap(tombol.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Masukkan minimal 10 karakter.'), findsOneWidget);
    expect(publikasi, 0);

    final makanan = find.byKey(const ValueKey('food_item'));
    await geserKe(makanan, delta: -160);
    await tester.tap(makanan.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Nasi lama'), findsNothing);
    expect(find.text('Nasi ditawarkan'), findsNothing);
    await tester.tap(find.textContaining('Sup sayur (Sayuran •').last);
    await tester.pumpAndSettle();

    final lokasi = find.byKey(const ValueKey('location'));
    await tester.ensureVisible(lokasi);
    await tester.pumpAndSettle();
    await tester.tap(lokasi.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beji (-6.361, 106.821)').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField),
      '  Ambil di lobi depan.  ',
    );
    final kelolaLokasi = find.text('+ Tambah / Kelola Lokasi Tersimpan');
    await tester.ensureVisible(kelolaLokasi);
    await tester.pumpAndSettle();
    await tester.tap(kelolaLokasi.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(LokasiTersimpan), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(permintaanMakanan, 3);

    await geserKe(tombol);
    await tester.tap(tombol.hitTestable());
    await tester.pumpAndSettle();

    expect(publikasi, 1);
    expect(find.text('Penawaran diterbitkan.'), findsOneWidget);
    expect(find.text('Sup sayur'), findsOneWidget);
  });

  testWidgets('pemilik melihat status sementara dan dipulihkan jika gagal', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var lokasiId = 3;
    var petunjuk = 'Ambil di lobi lama.';
    var aktif = true;
    final selesaiPertama = Completer<http.Response>();
    var percobaanSelesai = 0;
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
            if (++percobaanSelesai == 1) return selesaiPertama.future;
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
    expect(find.text('Roti sendiri'), findsOneWidget);
    expect(find.text('Lihat Detail'), findsOneWidget);

    await tester.ensureVisible(find.text('Edit'));
    await tester.pumpAndSettle();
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

    await tester.ensureVisible(find.text('Roti sendiri'));
    await tester.tap(find.text('Roti sendiri'));
    await tester.pumpAndSettle();
    expect(find.text('Hubungi donor'), findsNothing);
    await tester.ensureVisible(find.text('Tandai sudah diambil'));
    await tester.tap(find.text('Tandai sudah diambil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(percobaanSelesai, 1);
    expect(aktif, isTrue);
    expect(find.text('Penawaran ditutup'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Tandai sudah diambil'),
          )
          .onPressed,
      isNull,
    );

    selesaiPertama.complete(jsonResponse({'detail': 'Coba lagi nanti.'}, 409));
    await tester.pumpAndSettle();
    expect(find.text('Masih tersedia'), findsOneWidget);
    expect(find.text('Coba lagi nanti.'), findsOneWidget);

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

  testWidgets('pemilik bisa membatalkan lalu mengonfirmasi hapus', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var dihapus = false;
    final tawaran = {
      ...penawaran(8, 'Roti sendiri', 'Ambil di lobi.'),
      'owner': 12,
    };
    final api = SharedPostApi(
      client: MockClient((request) async {
        switch ((request.method, request.url.path)) {
          case ('GET', '/api/posts/'):
            return jsonResponse({
              'count': dihapus ? 0 : 1,
              'next': null,
              'results': [if (!dihapus) tawaran],
            });
          case ('GET', '/api/locations/pins/'):
            return jsonResponse([]);
          case ('GET', '/api/posts/8/'):
            return jsonResponse(tawaran);
          case ('DELETE', '/api/posts/8/'):
            expect(dihapus, isFalse);
            dihapus = true;
            return http.Response('', 204);
          default:
            throw StateError('${request.method} ${request.url}');
        }
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: PapanBerbagi(api: api, userId: 12),
      ),
    );
    await tester.pumpAndSettle();
    final hapus = find.text('Hapus');
    await tester.scrollUntilVisible(
      hapus,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(hapus.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Hapus penawaran'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(dihapus, isFalse);
    expect(find.text('Roti sendiri'), findsOneWidget);

    await tester.tap(hapus.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Hapus'),
      ),
    );
    await tester.pumpAndSettle();
    expect(dihapus, isTrue);
    expect(find.text('Penawaran dihapus.'), findsOneWidget);
    expect(find.text('Roti sendiri'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Belum ada penawaran aktif.'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Belum ada penawaran aktif.'), findsOneWidget);
  });

  testWidgets('Lihat Detail dan kontak donor memakai sesi yang sama', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    String? salinan;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        salinan = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    const pembukaTautan = MethodChannel('plugins.flutter.io/url_launcher');
    final tautanDibuka = <String>[];
    messenger.setMockMethodCallHandler(pembukaTautan, (call) async {
      expect(call.method, 'launch');
      final argumen = call.arguments as Map;
      expect(argumen['useWebView'], isFalse);
      tautanDibuka.add(argumen['url'] as String);
      return tautanDibuka.length > 1;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(pembukaTautan, null));

    final kontakPertama = Completer<http.Response>();
    var jumlahPermintaanKontak = 0;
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
            return jsonResponse({
              ...penawaran(8, 'Roti gandum', 'Ambil di pos satpam.'),
              'owner': 21,
              'location': 31,
            });
          case '/api/contacts/21/':
            expect(request.method, 'GET');
            if (++jumlahPermintaanKontak == 1) return kontakPertama.future;
            return jsonResponse({
              'username': 'donor-roti',
              'whatsapp_number': '628123456789',
              'line_id': 'donor.line',
            });
          default:
            throw StateError('Request tak terduga: ${request.url}');
        }
      }),
    );

    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('Semua Penawaran (1)'), findsOneWidget);
    expect(find.text('350 m'), findsOneWidget);
    expect(find.text('Roti gandum'), findsOneWidget);

    final lihatDetail = find.text('Lihat Detail');
    await tester.ensureVisible(lihatDetail);
    await tester.pumpAndSettle();
    await tester.tap(lihatDetail.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Detail Penawaran'), findsOneWidget);
    expect(find.text('Ambil di pos satpam.'), findsOneWidget);
    final ilustrasi = tester.widget<Image>(
      find.descendant(
        of: find.byType(FotoPenawaran),
        matching: find.byType(Image),
      ),
    );
    expect(ilustrasi.image, const AssetImage('assets/papan_berbagi/bread.png'));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Lihat lokasi di Peta'),
          )
          .onPressed,
      isNull,
    );
    expect(jumlahPermintaanKontak, 0);

    await tester.ensureVisible(find.text('Hubungi donor'));
    await tester.tap(find.text('Hubungi donor'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(jumlahPermintaanKontak, 1);

    kontakPertama.complete(jsonResponse({'detail': 'Not found.'}, 404));
    await tester.pumpAndSettle();
    expect(find.text('Kontak donor sudah tidak tersedia.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(jumlahPermintaanKontak, 2);
    expect(find.text('@donor-roti • Roti gandum'), findsOneWidget);
    expect(find.text('628123456789'), findsOneWidget);
    expect(find.text('donor.line'), findsOneWidget);

    final bukaWhatsApp = find.byTooltip('Buka WhatsApp');
    await tester.ensureVisible(bukaWhatsApp);
    await tester.pumpAndSettle();
    await tester.tap(bukaWhatsApp);
    await tester.pumpAndSettle();
    expect(tautanDibuka, ['https://wa.me/628123456789']);
    final gagalBuka = find.text(
      'WhatsApp tidak bisa dibuka. Salin nomor untuk menghubungi donor.',
    );
    expect(gagalBuka, findsOneWidget);

    await tester.tap(find.byTooltip('Salin WhatsApp'));
    await tester.pumpAndSettle();
    expect(salinan, '628123456789');
    expect(find.text('WhatsApp disalin.'), findsOneWidget);
    await tester.tap(bukaWhatsApp);
    await tester.pumpAndSettle();
    expect(tautanDibuka, List.filled(2, 'https://wa.me/628123456789'));
    expect(gagalBuka, findsNothing);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Penawaran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final berhasil in [true, false]) {
    testWidgets(
      berhasil
          ? 'daftar dan detail memakai foto dan batas waktu yang sama'
          : 'detail tetap memakai placeholder saat foto gagal dimuat',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(420, 950);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final url = 'https://test.example/foto-$berhasil.png';
        final sumber = NetworkImage(url);
        final frame = Completer<ImageInfo>();
        final cache = PaintingBinding.instance.imageCache;
        cache.putIfAbsent(
          sumber,
          () => OneFrameImageStreamCompleter(frame.future),
        );
        addTearDown(() => cache.evict(sumber));

        final tawaran = penawaran(8, 'Roti gandum', 'Ambil di lobi.');
        final api = SharedPostApi(
          client: MockClient((request) async {
            return switch (request.url.path) {
              '/api/posts/' => jsonResponse({
                'count': 1,
                'next': null,
                'results': [tawaran],
              }),
              '/api/locations/pins/' => jsonResponse([
                {'id': 8, 'photo_url': url},
              ]),
              '/api/posts/8/' => jsonResponse(tawaran),
              _ => throw StateError('Request tak terduga: ${request.url}'),
            };
          }),
        );

        await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
        await tester.pumpAndSettle();
        expect(find.text('3 hari · H-3'), findsOneWidget);
        final thumbnail = find.byWidgetPredicate(
          (widget) => widget is FotoPenawaran && widget.ringkas,
        );
        final badge = find.widgetWithText(StatusBadge, '3 hari · H-3');
        final judul = find.text('Roti gandum');
        expect(tester.getTopLeft(badge).dy, tester.getTopLeft(thumbnail).dy);
        expect(
          tester.getTopLeft(badge).dx,
          greaterThan(tester.getTopLeft(judul).dx),
        );
        expect(tester.getSize(thumbnail).height, 72);
        final gambarKartu = find.descendant(
          of: thumbnail,
          matching: find.byType(Image),
        );
        expect(tester.widget<Image>(gambarKartu).image, sumber);
        final lihatDetail = find.text('Lihat Detail');
        await tester.ensureVisible(lihatDetail);
        await tester.pumpAndSettle();
        await tester.tap(lihatDetail.hitTestable());
        await tester.pumpAndSettle();

        final foto = find.byType(FotoPenawaran);
        expect(tester.getSize(foto).height, 232);
        final gambar = find.descendant(of: foto, matching: find.byType(Image));
        final placeholder = find.descendant(
          of: foto,
          matching: find.byIcon(Icons.restaurant_outlined),
        );
        expect(find.text('Detail Penawaran'), findsOneWidget);
        expect(find.text('3 hari · H-3'), findsOneWidget);
        expect(tester.widget<Image>(gambar).image, sumber);
        expect(placeholder, findsOneWidget);

        if (berhasil) {
          final piksel = await tester.runAsync(
            () => createTestImage(width: 16, height: 9, cache: false),
          );
          frame.complete(ImageInfo(image: piksel!));
          await tester.pumpAndSettle();
          final gambarTerpasang = find.descendant(
            of: foto,
            matching: find.byType(RawImage),
          );
          expect(tester.widget<RawImage>(gambarTerpasang).image, isNotNull);
          expect(placeholder, findsNothing);
        } else {
          frame.completeError(StateError('Foto gagal dimuat.'));
          await tester.pumpAndSettle();
          expect(placeholder, findsOneWidget);
          expect(find.text('Buka foto'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('Lihat lokasi meneruskan ID penawaran ke navigasi peta', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 950);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final tawaran = {
      ...penawaran(8, 'Roti gandum', 'Ambil di lobi.'),
      'owner': 21,
      'owner_username': 'rani_kos',
      'location': 31,
    };
    final api = SharedPostApi(
      client: MockClient((request) async {
        return switch (request.url.path) {
          '/api/posts/' => jsonResponse({
            'count': 1,
            'next': null,
            'results': [tawaran],
          }),
          '/api/locations/pins/' => jsonResponse([]),
          '/api/posts/8/' => jsonResponse(tawaran),
          _ => throw StateError('Request tak terduga: ${request.url}'),
        };
      }),
    );
    final idUntukPeta = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: PapanBerbagi(api: api, onOpenMapForOffer: idUntukPeta.add),
      ),
    );
    await tester.pumpAndSettle();

    final lihatDetail = find.text('Lihat Detail');
    await tester.ensureVisible(lihatDetail);
    await tester.pumpAndSettle();
    await tester.tap(lihatDetail.hitTestable());
    await tester.pumpAndSettle();
    expect(idUntukPeta, isEmpty);
    expect(find.text('Diposting oleh @rani_kos • Aktif'), findsOneWidget);

    final lihatLokasi = find.text('Lihat lokasi di Peta');
    await tester.ensureVisible(lihatLokasi);
    await tester.pumpAndSettle();
    await tester.tap(lihatLokasi.hitTestable());
    await tester.pumpAndSettle();
    expect(idUntukPeta, ['8']);
    expect(find.text('Detail Penawaran'), findsOneWidget);
  });

  for (final status in [404, 200]) {
    testWidgets('detail $status menyegarkan daftar penawaran', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 950);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      var jumlahPermintaanDaftar = 0;
      var masihAktif = true;
      final penawaranLama = {
        ...penawaran(8, 'Roti gandum', 'Ambil di lobi.'),
        'owner': 21,
        'location': 31,
      };
      final api = SharedPostApi(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/posts/':
              jumlahPermintaanDaftar++;
              final hasil = [
                if (masihAktif) penawaranLama,
                penawaran(9, 'Sup sayur', 'Ambil di pos satpam.'),
              ];
              return jsonResponse({
                'count': hasil.length,
                'next': null,
                'results': hasil,
              });
            case '/api/locations/pins/':
              return jsonResponse([]);
            case '/api/posts/8/':
              masihAktif = false;
              return status == 404
                  ? jsonResponse({'detail': 'Not found.'}, 404)
                  : jsonResponse({...penawaranLama, 'is_active': false});
            default:
              throw StateError('Request tak terduga: ${request.url}');
          }
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PapanBerbagi(
            api: api,
            userId: status == 200 ? 21 : null,
            onOpenMapForOffer: (_) => fail('Penawaran sudah tidak tersedia.'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Semua Penawaran (2)'), findsOneWidget);

      final tombol = find
          .text(status == 404 ? 'Lihat Detail' : 'Roti gandum')
          .first;
      await tester.ensureVisible(tombol);
      await tester.pumpAndSettle();
      await tester.tap(tombol.hitTestable());
      await tester.pumpAndSettle();

      expect(
        find.text(
          status == 404
              ? 'Penawaran ini sudah tidak tersedia.'
              : 'Penawaran ditutup',
        ),
        findsOneWidget,
      );
      expect(find.text('Lihat lokasi di Peta'), findsNothing);
      expect(jumlahPermintaanDaftar, 2);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Semua Penawaran (1)'), findsOneWidget);
      expect(find.text('Roti gandum'), findsNothing);
      expect(find.text('Sup sayur'), findsOneWidget);
      expect(jumlahPermintaanDaftar, 2);
    });
  }

  testWidgets(
    'kesalahan daftar dapat dicoba lagi dan data pin bersifat opsional',
    (tester) async {
      var jumlahRequest = 0;
      var jumlahPin = 0;
      final api = SharedPostApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/locations/pins/') {
            jumlahPin++;
            return jumlahPin == 1
                ? jsonResponse({'detail': 'Tidak tersedia'}, 503)
                : jsonResponse([
                    {'id': 8, 'distance_km': 1.1},
                  ]);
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
      expect(find.text('Semua area'), findsOneWidget);
      expect(find.text('Terbaru'), findsOneWidget);
      final tombolRadius = tester.widget<PopupMenuButton<RadiusPenawaran>>(
        find.byKey(const ValueKey('radius-penawaran')),
      );
      expect(tombolRadius.enabled, isFalse);
      expect(jumlahRequest, 2);
      expect(
        find.text('Foto dan jarak penawaran gagal dimuat.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Foto dan jarak penawaran gagal dimuat.'), findsNothing);
      expect(find.text('Radius 2 km'), findsOneWidget);
      expect(find.text('Roti gandum'), findsOneWidget);
      expect(jumlahPin, 2);
    },
  );

  test('radius memakai jarak asli dan pencarian memakai frasa utuh', () async {
    final api = SharedPostApi(
      readDefaultLocation: () => const SavedLocation(
        id: '1',
        areaName: 'Beji',
        latitude: -0.000001,
        longitude: 0,
      ),
      client: MockClient((request) async {
        if (request.url.path == '/api/locations/pins/') {
          return jsonResponse([
            {'id': 1, 'latitude': '0.009', 'longitude': '0', 'distance_km': 1},
            {
              'id': 2,
              'latitude': '0.008',
              'longitude': '0',
              'distance_km': 0.89,
            },
          ]);
        }
        expect(request.url.queryParameters['search'], '"Roti, gandum"');
        return jsonResponse({
          'count': 2,
          'next': null,
          'results': [
            penawaran(1, 'Roti, gandum utara', 'Ambil di lobi.'),
            penawaran(2, 'Roti, gandum selatan', 'Ambil di lobi.'),
          ],
        });
      }),
    );

    final halaman = await api.daftar(
      kataKunci: '  Roti, gandum  ',
      radius: RadiusPenawaran.satu,
      urutan: UrutanPenawaran.terdekat,
    );
    expect(halaman.pin[1]?.jarakKm, greaterThan(1));
    expect(halaman.penawaran.single.id, 2);
  });

  test(
    'detail mengambil ulang pin dan hanya membaca makanan pemilik sesi',
    () async {
      const url = 'https://test.example/roti.png';
      final ringkasan = {
        ...penawaran(7, 'Roti', 'Ambil di lobi.'),
        'owner': 12,
        'food_item': 6,
      };
      var pinTersedia = false;
      var aksesMakanan = 0;
      final api = SharedPostApi(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/posts/7/':
              return jsonResponse(ringkasan);
            case '/api/locations/pins/':
              return pinTersedia
                  ? jsonResponse([
                      {'id': 7, 'photo_url': url},
                    ])
                  : jsonResponse({}, 503);
            case '/api/foods/6/':
              aksesMakanan++;
              return jsonResponse({'image_url': url});
            default:
              fail('Permintaan tak terduga: ${request.url.path}');
          }
        }),
      );

      final gagal = await api.detail(7, userId: 22);
      expect(gagal.pinGagal, isTrue);
      expect(aksesMakanan, 0);

      final pemilik = await api.detail(7, userId: 12);
      expect(pemilik.pin?.foto, Uri.parse(url));
      expect(pemilik.pinGagal, isFalse);
      expect(aksesMakanan, 1);

      pinTersedia = true;
      final pulih = await api.detail(7, userId: 22);
      expect(pulih.pin?.foto, Uri.parse(url));
      expect(pulih.pinGagal, isFalse);
      expect(aksesMakanan, 1);
    },
  );

  testWidgets('papan menampilkan enam kartu per klik', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 1600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final api = SharedPostApi(
      client: MockClient((request) async {
        if (request.url.path == '/api/locations/pins/') return jsonResponse([]);
        return jsonResponse({
          'count': 9,
          'next': null,
          'results': [
            for (var id = 1; id <= 9; id++)
              penawaran(id, 'Makanan $id', 'Ambil di lobi.'),
          ],
        });
      }),
    );
    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();
    expect(find.byType(PenawaranCard), findsNWidgets(6));
    await tester.tap(find.text('Lihat lebih banyak penawaran'));
    await tester.pumpAndSettle();
    expect(find.byType(PenawaranCard), findsNWidgets(9));
    expect(find.text('Lihat lebih banyak penawaran'), findsNothing);
  });

  testWidgets('tablet menaruh kartu dan informasi detail berdampingan', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final pertama = penawaran(41, 'Roti tablet', 'Ambil di lobi.');
    final kedua = penawaran(42, 'Nasi tablet', 'Ambil di meja.');
    final api = SharedPostApi(
      client: MockClient((request) async {
        return switch (request.url.path) {
          '/api/locations/pins/' => jsonResponse([]),
          '/api/posts/41/' => jsonResponse(pertama),
          '/api/posts/' => jsonResponse({
            'count': 2,
            'next': null,
            'results': [pertama, kedua],
          }),
          _ => fail('Permintaan tidak terduga: ${request.url.path}'),
        };
      }),
    );
    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();

    final kartu = find.byType(PenawaranCard);
    expect(kartu, findsNWidgets(2));
    final kiri = tester.getTopLeft(kartu.first);
    final kanan = tester.getTopLeft(kartu.last);
    expect(kiri.dx, lessThan(kanan.dx));
    expect(kiri.dy, kanan.dy);

    await tester.tap(find.text('Lihat Detail').first);
    await tester.pumpAndSettle();

    final foto = find.byType(FotoPenawaran);
    final judul = find.text('Roti tablet');
    final tombolKembali = find.byTooltip('Kembali');
    expect(tester.getSize(foto).height, 360);
    expect(tester.getTopRight(foto).dx, lessThan(tester.getTopLeft(judul).dx));
    expect(tester.getTopLeft(tombolKembali).dx, lessThan(40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('foto memakai Hero dan menghormati pengurangan gerakan', (
    tester,
  ) async {
    final tawaran = penawaran(41, 'Roti animasi', 'Ambil di lobi.');
    final api = SharedPostApi(
      client: MockClient((request) async {
        return switch (request.url.path) {
          '/api/locations/pins/' => jsonResponse([]),
          '/api/posts/41/' => jsonResponse(tawaran),
          '/api/posts/' => jsonResponse({
            'count': 1,
            'next': null,
            'results': [tawaran],
          }),
          _ => fail('Permintaan tidak terduga: ${request.url.path}'),
        };
      }),
    );

    await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
    await tester.pumpAndSettle();
    final heroDaftar = tester.widget<Hero>(find.byType(Hero));
    expect(heroDaftar.tag, ('foto-penawaran', 41));

    await tester.tap(find.text('Lihat Detail'));
    await tester.pumpAndSettle();
    final heroDetail = tester.widget<Hero>(find.byType(Hero));
    expect(heroDetail.tag, ('foto-penawaran', 41));

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: PapanBerbagi(api: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Hero), findsNothing);
    expect(
      GayaBerbagi.durasiAnimasi(tester.element(find.byType(PapanBerbagi))),
      Duration.zero,
    );
  });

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

  testWidgets(
    'papan dan detail memakai cache tersimpan saat jaringan terputus lalu pulih',
    (tester) async {
      var offline = false;
      var tokenAktif = 'token-satu';
      final tawaran = penawaran(51, 'Roti cache', 'Ambil di lobi utama.');
      final api = SharedPostApi(
        readToken: () => tokenAktif,
        client: MockClient((request) async {
          if (offline) throw http.ClientException('offline');
          return switch (request.url.path) {
            '/api/locations/pins/' => jsonResponse([]),
            '/api/posts/51/' => jsonResponse(tawaran),
            '/api/posts/' => jsonResponse({
              'count': 1,
              'next': null,
              'results': [tawaran],
            }),
            _ => fail('Permintaan tidak terduga: ${request.url.path}'),
          };
        }),
      );

      await tester.pumpWidget(MaterialApp(home: PapanBerbagi(api: api)));
      await tester.pumpAndSettle();
      expect(find.text('Roti cache'), findsOneWidget);
      expect(find.text('Menampilkan data tersimpan (offline).'), findsNothing);

      // Buka detail sekali agar detail juga tersimpan di cache.
      await tester.tap(find.text('Lihat Detail'));
      await tester.pumpAndSettle();
      expect(find.text('Ambil di lobi utama.'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // Simulasikan jaringan putus lalu tarik untuk segarkan.
      offline = true;
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 320),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Roti cache'), findsOneWidget);
      expect(find.text('Menampilkan data tersimpan (offline).'), findsOneWidget);

      // Detail tetap bisa dibuka dari cache offline.
      await tester.tap(find.text('Lihat Detail'));
      await tester.pumpAndSettle();
      expect(find.text('Ambil di lobi utama.'), findsOneWidget);
      expect(find.text('Menampilkan data tersimpan (offline).'), findsOneWidget);

      // Pulih saat jaringan kembali online.
      offline = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan data tersimpan (offline).'), findsNothing);

      // Pergantian sesi token tidak membocorkan cache akun sebelumnya.
      tokenAktif = 'token-dua';
      offline = true;
      await expectLater(api.daftar(), throwsA(isA<SharedPostException>()));
    },
  );

  testWidgets(
    'aksi kartu Papan Berbagi memperbarui secara optimistik dan memulihkan jika gagal',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 950);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final tungguSelesai = Completer<http.Response>();
      var percobaan = 0;
      var aktif = true;
      Map<String, Object> data(int id) => {
        ...penawaran(id, id == 61 ? 'Roti optimistik' : 'Sup tetap', 'Lobi.'),
        'owner': id == 61 ? 12 : 13,
      };
      final api = SharedPostApi(
        client: MockClient((request) async {
          switch ((request.method, request.url.path)) {
            case ('GET', '/api/posts/'):
              final hasil = [if (aktif) data(61), data(62)];
              return jsonResponse({
                'count': hasil.length,
                'next': null,
                'results': hasil,
              });
            case ('GET', '/api/locations/pins/'):
              return jsonResponse([]);
            case ('POST', '/api/posts/61/complete/'):
              if (++percobaan == 1) return tungguSelesai.future;
              aktif = false;
              return jsonResponse({...data(61), 'is_active': false});
            default:
              fail('Permintaan tidak terduga: ${request.method} ${request.url}');
          }
        }),
      );

      await tester.pumpWidget(
        MaterialApp(home: PapanBerbagi(api: api, userId: 12)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Roti optimistik'), findsOneWidget);
      expect(find.text('Semua Penawaran (2)'), findsOneWidget);

      await tester.tap(find.text('Tandai Diambil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // Kartu langsung hilang sebelum respons server tiba.
      expect(percobaan, 1);
      expect(find.text('Roti optimistik'), findsNothing);
      expect(find.text('Semua Penawaran (1)'), findsOneWidget);

      // Server menolak -> kartu dipulihkan kembali.
      tungguSelesai.complete(
        jsonResponse({'detail': 'Gagal menandai penawaran.'}, 409),
      );
      await tester.pumpAndSettle();
      expect(find.text('Roti optimistik'), findsOneWidget);
      expect(find.text('Semua Penawaran (2)'), findsOneWidget);
      expect(find.text('Gagal menandai penawaran.'), findsOneWidget);

      // Percobaan kedua berhasil.
      await tester.tap(find.text('Tandai Diambil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai'));
      await tester.pumpAndSettle();
      expect(aktif, isFalse);
      expect(find.text('Roti optimistik'), findsNothing);
      expect(find.text('Semua Penawaran (1)'), findsOneWidget);
      expect(find.text('Penawaran ditandai sudah diambil.'), findsOneWidget);
    },
  );
}
