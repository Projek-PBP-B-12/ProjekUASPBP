import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projekuaspbp/main.dart';
import 'package:projekuaspbp/screens/beranda.dart';
import 'package:projekuaspbp/screens/auth/login_screen.dart';
import 'package:projekuaspbp/screens/detail_penawaran.dart';
import 'package:projekuaspbp/screens/form_penawaran.dart';
import 'package:projekuaspbp/screens/landing_page.dart';
import 'package:projekuaspbp/screens/lokasi_tersimpan.dart';
import 'package:projekuaspbp/screens/makananku/makananku.dart';
import 'package:projekuaspbp/screens/makananku/tambah_makanan.dart';
import 'package:projekuaspbp/screens/papan_berbagi.dart';
import 'package:projekuaspbp/screens/peta_berbagi.dart';
import 'package:projekuaspbp/screens/profile/edit_profil_screen.dart';
import 'package:projekuaspbp/theme/app_spacing.dart';
import 'package:projekuaspbp/theme/app_theme.dart';
import 'package:projekuaspbp/widgets/left_drawer.dart';
import 'package:projekuaspbp/widgets/peta_kanvas.dart';
import 'package:projekuaspbp/services/api_config.dart';
import 'package:projekuaspbp/services/session_storage.dart';
import 'package:projekuaspbp/state/app_state.dart';

void main() {
  for (final (label, screen) in [
    ('kategori Tambah Makanan', const TambahMakananScreen()),
    ('filter Makananku', const MakanankuScreen()),
  ]) {
    testWidgets('$label memberi jarak antarbaris di layar sempit', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final state = AppState(
        httpClient: MockClient(
          (_) async => http.Response('{"results":[]}', 200),
        ),
      );
      await tester.pumpWidget(
        AppStateScope(
          state: state,
          child: MaterialApp(theme: AppTheme.light, home: screen),
        ),
      );
      await tester.pumpAndSettle();

      final chips = find.byType(ChoiceChip);
      final rows = <double, double>{};
      for (final index in Iterable<int>.generate(chips.evaluate().length)) {
        final bounds = tester.getRect(chips.at(index));
        rows.update(
          bounds.top,
          (bottom) => bottom > bounds.bottom ? bottom : bounds.bottom,
          ifAbsent: () => bounds.bottom,
        );
      }
      final tops = rows.keys.toList()..sort();
      expect(tops.length, greaterThan(1));
      for (var index = 1; index < tops.length; index++) {
        expect(
          tops[index] - rows[tops[index - 1]]!,
          greaterThanOrEqualTo(AppSpacing.sm),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Beranda menyediakan rute Papan Berbagi di drawer', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(Beranda), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final drawer = scaffold.drawer! as LeftDrawer;
    final menu = drawer.drawerItems.singleWhere(
      (item) => item.title == 'Papan Berbagi',
    );
    expect(menu.path, '/sharing');
  });

  testWidgets(
    'Tamu melihat contoh di Beranda dan harus masuk ke Papan Berbagi',
    (tester) async {
      final state = AppState(
        httpClient: MockClient(
          (_) async =>
              throw StateError('Tamu tidak perlu mengakses API privat.'),
        ),
      );
      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();
      expect(find.byType(LandingPage), findsOneWidget);

      final preview = find.text('Lihat contoh penawaran');
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(find.text('Contoh penawaran'), findsOneWidget);
      expect(find.text('Roti gandum'), findsOneWidget);
      await tester.tap(find.text('Roti gandum'));
      await tester.pumpAndSettle();
      expect(find.byType(DetailPenawaran), findsNothing);
      expect(find.byType(FormPenawaran), findsNothing);

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Papan Berbagi'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(PapanBerbagi), findsNothing);
    },
  );

  testWidgets(
    'Login dari menu membuka papan dan sesi yang sama menandai notifikasi',
    (tester) async {
      final paths = <String>[];
      final notification = {
        'id': 12,
        'title': 'Pengingat H-3: Roti uji',
        'message': 'Kedaluwarsa dalam tiga hari.',
        'is_read': false,
        'created_at': '2026-12-08T10:00:00Z',
      };
      final state = AppState(
        httpClient: MockClient((request) async {
          final path = request.url.path;
          paths.add('${request.method} $path');
          expect(
            request.headers['authorization'],
            path == '/api/auth/login/' ? null : 'Token token-uji',
          );
          final payload = switch (path) {
            '/api/auth/login/' => {
              'token': 'token-uji',
              'user_id': 1,
              'username': 'donor',
            },
            '/api/profile/' => {'id': 1, 'username': 'donor'},
            '/api/locations/pins/' => [],
            '/api/notifications/' => {
              'results': [notification],
            },
            '/api/notifications/12/read/' => {...notification, 'is_read': true},
            '/api/locations/' ||
            '/api/posts/' => {'count': 0, 'next': null, 'results': []},
            _ => throw StateError('Rute tidak dikenal $path'),
          };
          return http.Response(jsonEncode(payload), 200);
        }),
      );
      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Papan Berbagi'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'donor');
      await tester.enterText(fields.at(1), 'password-uji');
      final login = find.widgetWithText(FilledButton, 'Masuk');
      await tester.ensureVisible(login);
      await tester.tap(login);
      await tester.pumpAndSettle();
      expect(find.byType(PapanBerbagi), findsOneWidget);
      expect(paths, contains('GET /api/posts/'));

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Notifikasi'));
      await tester.pumpAndSettle();
      final mark = find.text('Tandai sudah dibaca');
      await tester.ensureVisible(mark);
      await tester.tap(mark);
      await tester.pumpAndSettle();
      expect(paths, contains('POST /api/notifications/12/read/'));
      expect(find.text('0 belum dibaca'), findsOneWidget);
    },
  );

  testWidgets('deep link detail meminta login dan membuka ID tujuan', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.defaultRouteNameTestValue = '/sharing/42';
    addTearDown(dispatcher.clearDefaultRouteNameTestValue);
    final requestedPaths = <String>[];
    final state = AppState(
      httpClient: MockClient((request) async {
        final path = request.url.path;
        requestedPaths.add(path);
        if (path != '/api/auth/login/') {
          expect(request.headers['authorization'], 'Token deep-link');
        }
        final payload = switch (path) {
          '/api/auth/login/' => {
            'token': 'deep-link',
            'user_id': 9,
            'username': 'penerima',
          },
          '/api/profile/' => {'id': 9, 'username': 'penerima'},
          '/api/locations/' ||
          '/api/posts/' => {'count': 0, 'next': null, 'results': []},
          '/api/locations/pins/' => [],
          '/api/posts/42/' => {
            'id': 42,
            'food_name': 'Sup dari deep link',
            'area_name': 'Beji',
            'description': 'Ambil di lobi depan.',
            'expiration_date': '2099-01-01',
            'is_active': true,
            'owner': 11,
          },
          _ => fail('Rute tidak dikenal $path'),
        };
        return http.Response(jsonEncode(payload), 200);
      }),
    );
    await tester.pumpWidget(MyApp(state: state));
    await tester.pumpAndSettle();
    final login = find.byType(LoginScreen);
    expect(login, findsOneWidget);
    final router = GoRouter.of(tester.element(login));
    final loginUri = router.routeInformationProvider.value.uri;
    expect(loginUri.path, '/login');
    expect(loginUri.queryParameters['next'], '/sharing/42');
    expect(requestedPaths, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'penerima');
    await tester.enterText(fields.at(1), 'sandi-uji');
    final submit = find.widgetWithText(FilledButton, 'Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/sharing/42');
    expect(find.text('Sup dari deep link'), findsOneWidget);
    expect(requestedPaths, contains('/api/posts/42/'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('deep link tetap tersimpan saat sesi awal dipulihkan', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.defaultRouteNameTestValue = '/sharing/42';
    addTearDown(dispatcher.clearDefaultRouteNameTestValue);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final login = find.byType(LoginScreen);
    expect(login, findsOneWidget);
    final router = GoRouter.of(tester.element(login));
    expect(
      router.routeInformationProvider.value.uri.queryParameters['next'],
      '/sharing/42',
    );
  });

  testWidgets('Profil membuka Onboarding melalui GoRouter', (tester) async {
    final state = AppState(
      initialConfig: const ApiConfig(mode: ApiMode.localDemo),
      storage: MemorySessionStorage(),
    );
    await state.login(username: 'nadia', password: 'TitikLapar2026!');

    await tester.pumpWidget(MyApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    final profilMenu = find.widgetWithText(ListTile, 'Profil');
    await tester.scrollUntilVisible(
      profilMenu,
      160,
      scrollable: find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(profilMenu);
    await tester.pumpAndSettle();

    final onboardingBtn = find.byKey(const Key('profile-onboarding-btn'));
    await tester.scrollUntilVisible(
      onboardingBtn,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(onboardingBtn);
    await tester.pumpAndSettle();
    await tester.tap(onboardingBtn.hitTestable());
    await tester.pumpAndSettle();

    final landing = find.byType(LandingPage);
    expect(landing, findsOneWidget);
    final router = GoRouter.of(tester.element(landing));
    expect(router.routeInformationProvider.value.uri.path, '/onboarding');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'EditProfilScreen membuka Kelola lokasi dengan BackButton dan menyinkronkan lokasi bawaan',
    (tester) async {
      final state = AppState(
        initialConfig: const ApiConfig(mode: ApiMode.localDemo),
        storage: MemorySessionStorage(),
      );
      await state.login(username: 'nadia', password: 'TitikLapar2026!');

      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();

      GoRouter.of(tester.element(find.byType(Beranda))).go('/profile/edit');
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilScreen), findsOneWidget);

      final kelola = find.text('Kelola lokasi');
      await tester.ensureVisible(kelola);
      await tester.pumpAndSettle();
      await tester.tap(kelola);
      await tester.pumpAndSettle();

      expect(find.byType(LokasiTersimpan), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(DrawerButton), findsNothing);

      final baru = await state.createLocation(
        areaName: 'Kukusan Baru Uji',
        latitude: -6.3645,
        longitude: 106.8286,
        makeDefault: true,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfilScreen), findsOneWidget);
      expect(find.text('Kukusan Baru Uji'), findsOneWidget);

      final saveBtn = find.byKey(const Key('edit-profile-save-btn'));
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn.hitTestable());
      await tester.pumpAndSettle();

      expect(state.profile.defaultLocationId, baru.id);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DetailPenawaran membuka PetaBerbagi dengan tombol kembali ke detail',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.defaultRouteNameTestValue = '/sharing/42';
      addTearDown(dispatcher.clearDefaultRouteNameTestValue);
      final state = AppState(
        httpClient: MockClient((request) async {
          final payload = switch (request.url.path) {
            '/api/auth/login/' => {
              'token': 'map-back',
              'user_id': 9,
              'username': 'penerima',
            },
            '/api/profile/' => {'id': 9, 'username': 'penerima'},
            '/api/locations/' ||
            '/api/posts/' => {'count': 0, 'next': null, 'results': []},
            '/api/locations/pins/' => [
              {
                'id': 42,
                'food_name': 'Sup Peta Uji',
                'category': 'OTHER',
                'area_name': 'Beji',
                'latitude': -6.365,
                'longitude': 106.828,
                'description': 'Ambil di gerbang depan.',
              },
            ],
            '/api/posts/42/' => {
              'id': 42,
              'food_name': 'Sup Peta Uji',
              'area_name': 'Beji',
              'location': 5,
              'description': 'Ambil di gerbang depan.',
              'expiration_date': '2099-01-01',
              'is_active': true,
              'owner': 11,
            },
            _ => fail('Rute tidak dikenal ${request.url.path}'),
          };
          return http.Response(jsonEncode(payload), 200);
        }),
      );
      await state.login(username: 'penerima', password: 'sandi-uji');

      await tester.pumpWidget(MyApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(DetailPenawaran), findsOneWidget);
      final mapBtn = find.text('Lihat lokasi di Peta');
      await tester.ensureVisible(mapBtn);
      await tester.pumpAndSettle();
      await tester.tap(mapBtn);
      await tester.pumpAndSettle();

      expect(find.byType(PetaBerbagi), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(DrawerButton), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(DetailPenawaran), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('ProyeksiMercator memetakan arah koordinat dan round-trip secara presisi', () {
    const p = ProyeksiMercator(
      centerLat: -6.3645,
      centerLon: 106.8286,
      zoom: 14,
      viewportSize: Size(400, 800),
    );
    final pusat = p.latLonToViewport(-6.3645, 106.8286);
    expect(pusat.dx, closeTo(200, 0.01));
    expect(pusat.dy, closeTo(800 * 0.44, 0.01));

    // Titik lebih utara -> dy lebih kecil; lebih timur -> dx lebih besar.
    final utaraTimur = p.latLonToViewport(-6.3545, 106.8386);
    expect(utaraTimur.dy, lessThan(pusat.dy));
    expect(utaraTimur.dx, greaterThan(pusat.dx));

    // Round-trip world <-> lat/lon presisi.
    final world = ProyeksiMercator.latLonToWorld(-6.3645, 106.8286, 15);
    final back = ProyeksiMercator.worldToLatLon(world, 15);
    expect(back.lat, closeTo(-6.3645, 1e-6));
    expect(back.lon, closeTo(106.8286, 1e-6));

    // Skala meter nyata pada ekuator/Depok (~9.5 m/px di zoom 14 -> 2000m ~210px).
    final radius2km = p.metersToPixels(2000);
    expect(radius2km, inInclusiveRange(190, 230));
  });

  testWidgets('PetaBerbagi menampilkan kontrol zoom dan atribusi OpenStreetMap', (
    tester,
  ) async {
    final state = AppState(
      initialConfig: const ApiConfig(mode: ApiMode.localDemo),
      storage: MemorySessionStorage(),
    );
    await state.login(username: 'nadia', password: 'TitikLapar2026!');

    await tester.pumpWidget(
      AppStateScope(
        state: state,
        child: MaterialApp(theme: AppTheme.light, home: const PetaBerbagi()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LapisanTilePeta), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.byKey(const Key('map-zoom-in-btn')), findsOneWidget);
    expect(find.byKey(const Key('map-zoom-out-btn')), findsOneWidget);

    await tester.tap(find.byKey(const Key('map-zoom-in-btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('map-zoom-out-btn')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
