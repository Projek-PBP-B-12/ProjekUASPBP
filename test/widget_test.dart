import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projekuaspbp/main.dart';
import 'package:projekuaspbp/screens/beranda.dart';
import 'package:projekuaspbp/screens/auth/login_screen.dart';
import 'package:projekuaspbp/screens/detail_penawaran.dart';
import 'package:projekuaspbp/screens/form_penawaran.dart';
import 'package:projekuaspbp/screens/landing_page.dart';
import 'package:projekuaspbp/screens/makananku/makananku.dart';
import 'package:projekuaspbp/screens/makananku/tambah_makanan.dart';
import 'package:projekuaspbp/screens/papan_berbagi.dart';
import 'package:projekuaspbp/theme/app_spacing.dart';
import 'package:projekuaspbp/theme/app_theme.dart';
import 'package:projekuaspbp/widgets/left_drawer.dart';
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

    expect(find.byType(Beranda), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final drawer = scaffold.drawer! as LeftDrawer;
    final menu = drawer.drawerItems.singleWhere(
      (item) => item.title == 'Papan Berbagi',
    );
    expect(menu.page, isA<PapanBerbagi>());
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
}
