import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projekuaspbp/models/user_profile.dart';
import 'package:projekuaspbp/screens/profil.dart';
import 'package:projekuaspbp/screens/profile/delete_account_sheet.dart';
import 'package:projekuaspbp/screens/profile/edit_profil_screen.dart';
import 'package:projekuaspbp/services/api_config.dart';
import 'package:projekuaspbp/state/app_state.dart';
import 'package:projekuaspbp/widgets/donor_contact_sheet.dart';

http.Response _jsonResponse(Object? body, {int statusCode = 200}) {
  return http.Response(
    body == null ? '' : jsonEncode(body),
    statusCode,
    headers: const <String, String>{
      'content-type': 'application/json; charset=utf-8',
    },
  );
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _wrapWithAppState(AppState state, Widget child) {
  return AppStateScope(
    state: state,
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Profil screen tests (390x844 viewport)', () {
    testWidgets(
      'Profil renders guest view with AppStateScope and standalone, and opens ServerSettingsSheet',
      (tester) async {
        _setPhoneViewport(tester);

        // 1. Standalone without AppStateScope in ancestor tree.
        await tester.pumpWidget(
          const MaterialApp(home: Profil(showDrawer: false)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum masuk ke akun'), findsOneWidget);
        expect(
          find.byKey(const Key('profile-guest-login-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('profile-guest-register-btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // 2. Scoped with AppStateScope.
        final state = AppState();
        await tester.pumpWidget(
          _wrapWithAppState(state, const Profil(showDrawer: false)),
        );
        await tester.pumpAndSettle();

        final serverBtn = find.byKey(const Key('profile-server-settings-btn'));
        await tester.ensureVisible(serverBtn);
        await tester.tap(serverBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pengaturan Server & Mode'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Profil displays authenticated demo profile, toggles reminders, and logs out to guest state',
      (tester) async {
        _setPhoneViewport(tester);
        final state = AppState(
          initialConfig: const ApiConfig(mode: ApiMode.localDemo),
        );
        await state.login(username: 'nadia', password: 'TitikLapar2026!');

        await tester.pumpWidget(
          _wrapWithAppState(state, const Profil(showDrawer: false)),
        );
        await tester.pumpAndSettle();

        expect(find.text('NP'), findsOneWidget);
        expect(find.text('Nadia Putri'), findsOneWidget);
        expect(find.text('@nadia'), findsNWidgets(2));
        expect(find.text('nadia@ui.ac.id'), findsOneWidget);
        expect(find.text('6281234567890'), findsOneWidget);
        expect(find.text('nadia_pbp'), findsOneWidget);
        expect(find.text('Beji, Depok'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final remindersSwitch = find.byKey(
          const Key('profile-reminders-switch'),
        );
        await tester.ensureVisible(remindersSwitch);
        await tester.tap(remindersSwitch);
        await tester.pumpAndSettle();
        expect(state.profile.expiryRemindersEnabled, isFalse);

        final logoutBtn = find.byKey(const Key('profile-logout-btn'));
        await tester.ensureVisible(logoutBtn);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();

        expect(state.isAuthenticated, isFalse);
        expect(find.text('Belum masuk ke akun'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Profil pull-to-refresh fetches updated GET /api/profile/', (
      tester,
    ) async {
      _setPhoneViewport(tester);
      var profileFetches = 0;

      final state = AppState(
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/auth/login/') {
            return _jsonResponse(<String, dynamic>{
              'token': 'tok-refresh',
              'user_id': 1,
              'username': 'nadia',
            });
          }
          if (request.url.path == '/api/profile/' && request.method == 'GET') {
            profileFetches += 1;
            return _jsonResponse(<String, dynamic>{
              'username': 'nadia',
              'email': profileFetches == 1
                  ? 'nadia@ui.ac.id'
                  : 'nadia.baru@ui.ac.id',
              'whatsapp_number': '6281234567890',
              'line_id': 'nadia_pbp',
              'default_location': 1,
            });
          }
          if (request.url.path == '/api/locations/') {
            return _jsonResponse(<String, dynamic>{
              'count': 1,
              'next': null,
              'results': <Map<String, dynamic>>[
                <String, dynamic>{'id': 1, 'area_name': 'Beji, Depok'},
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{}, statusCode: 404);
        }),
      );
      await state.login(username: 'nadia', password: 'TitikLapar2026!');

      await tester.pumpWidget(
        _wrapWithAppState(state, const Profil(showDrawer: false)),
      );
      await tester.pumpAndSettle();
      expect(find.text('nadia@ui.ac.id'), findsOneWidget);

      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 320),
        1000,
      );
      await tester.pumpAndSettle();

      expect(profileFetches, 2);
      expect(find.text('nadia.baru@ui.ac.id'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('EditProfilScreen tests (390x844 viewport)', () {
    testWidgets(
      'EditProfilScreen pre-fills, validates client/server rules, preserves fallback location, and saves PATCH',
      (tester) async {
        _setPhoneViewport(tester);
        var rejectWaOnServer = true;
        Map<String, dynamic>? lastPatchBody;

        final state = AppState(
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/auth/login/') {
              return _jsonResponse(<String, dynamic>{
                'token': 'tok-edit',
                'user_id': 1,
                'username': 'nadia',
              });
            }
            if (request.url.path == '/api/profile/' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'username': 'nadia',
                'email': 'nadia@ui.ac.id',
                'whatsapp_number': '6281234567890',
                'line_id': 'nadia_pbp',
                'default_location': 77,
              });
            }
            if (request.url.path == '/api/locations/') {
              // Return empty locations to verify fallback `Lokasi #77`.
              return _jsonResponse(<String, dynamic>{
                'count': 0,
                'next': null,
                'results': <Object?>[],
              });
            }
            if (request.url.path == '/api/profile/' &&
                request.method == 'PATCH') {
              lastPatchBody = jsonDecode(request.body) as Map<String, dynamic>;
              if (rejectWaOnServer) {
                return _jsonResponse(<String, dynamic>{
                  'whatsapp_number': <String>[
                    'Nomor WhatsApp ditolak oleh server.',
                  ],
                }, statusCode: 400);
              }
              return _jsonResponse(<String, dynamic>{
                'username': 'nadia',
                ...lastPatchBody!,
              });
            }
            return _jsonResponse(<String, dynamic>{}, statusCode: 404);
          }),
        );
        await state.login(username: 'nadia', password: 'TitikLapar2026!');

        bool? popResult;
        await tester.pumpWidget(
          _wrapWithAppState(
            state,
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => const EditProfilScreen(),
                        ),
                      );
                    },
                    child: const Text('Buka Edit'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Edit'));
        await tester.pumpAndSettle();

        // Verify pre-fill and fallback location item.
        expect(find.text('nadia@ui.ac.id'), findsOneWidget);
        expect(find.text('6281234567890'), findsOneWidget);
        expect(find.text('nadia_pbp'), findsOneWidget);
        expect(find.text('Lokasi #77'), findsOneWidget);

        final emailField = find.byKey(const Key('edit-profile-email-field'));
        final waField = find.byKey(const Key('edit-profile-whatsapp-field'));
        final lineField = find.byKey(const Key('edit-profile-line-field'));
        final saveBtn = find.byKey(const Key('edit-profile-save-btn'));

        // Client validation checks: invalid email, +62 / 08 WA, Line > 100 chars.
        await tester.enterText(
          find.descendant(of: emailField, matching: find.byType(TextFormField)),
          'email-salah',
        );
        await tester.enterText(
          find.descendant(of: waField, matching: find.byType(TextFormField)),
          '+6281234567890',
        );
        await tester.enterText(
          find.descendant(of: lineField, matching: find.byType(TextFormField)),
          'a' * 101,
        );
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
        expect(
          find.text(
            'Gunakan 8–15 digit angka tanpa + atau spasi (cth. 6281234567890).',
          ),
          findsOneWidget,
        );
        expect(find.text('ID Line maksimal 100 karakter.'), findsOneWidget);

        // Leading 0 WA is also invalid.
        await tester.enterText(
          find.descendant(of: waField, matching: find.byType(TextFormField)),
          '081234567890',
        );
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Gunakan 8–15 digit angka tanpa + atau spasi (cth. 6281234567890).',
          ),
          findsOneWidget,
        );

        // Valid client inputs -> hits server -> surfaces 400 fieldError.
        await tester.enterText(
          find.descendant(of: emailField, matching: find.byType(TextFormField)),
          'nadia.baru@ui.ac.id',
        );
        await tester.enterText(
          find.descendant(of: waField, matching: find.byType(TextFormField)),
          '6289911223344',
        );
        await tester.enterText(
          find.descendant(of: lineField, matching: find.byType(TextFormField)),
          'nadia_baru',
        );
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Nomor WhatsApp ditolak oleh server.'),
          findsOneWidget,
        );

        // Clear default_location to null and succeed.
        rejectWaOnServer = false;
        final dropdown = find.byKey(
          const Key('edit-profile-location-dropdown'),
        );
        await tester.ensureVisible(dropdown);
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Belum memilih lokasi bawaan').last);
        await tester.pumpAndSettle();

        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(popResult, isTrue);
        expect(lastPatchBody, <String, dynamic>{
          'email': 'nadia.baru@ui.ac.id',
          'whatsapp_number': '6289911223344',
          'line_id': 'nadia_baru',
          'default_location': null,
        });
        expect(state.profile.email, 'nadia.baru@ui.ac.id');
        expect(state.profile.defaultLocationId, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('DeleteAccountSheet tests (390x844 viewport)', () {
    testWidgets(
      'DeleteAccountSheet validates inputs, keeps session on 400/409, and deletes on 204',
      (tester) async {
        _setPhoneViewport(tester);
        var deleteBehavior = '400';

        final state = AppState(
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/auth/login/') {
              return _jsonResponse(<String, dynamic>{
                'token': 'tok-del',
                'user_id': 1,
                'username': 'nadia',
              });
            }
            if (request.url.path == '/api/profile/' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'username': 'nadia',
                'email': 'nadia@ui.ac.id',
                'whatsapp_number': '',
                'line_id': '',
                'default_location': null,
              });
            }
            if (request.url.path == '/api/locations/') {
              return _jsonResponse(<String, dynamic>{
                'count': 0,
                'next': null,
                'results': <Object?>[],
              });
            }
            if (request.url.path == '/api/profile/' &&
                request.method == 'DELETE') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body['confirm'], isTrue);
              if (deleteBehavior == '400') {
                return _jsonResponse(<String, dynamic>{
                  'password': <String>['Kata sandi tidak sesuai.'],
                }, statusCode: 400);
              }
              if (deleteBehavior == '409') {
                return _jsonResponse(<String, dynamic>{
                  'detail': 'Akun masih memiliki data terkait yang harus diselesaikan.',
                }, statusCode: 409);
              }
              return http.Response('', 204);
            }
            return _jsonResponse(<String, dynamic>{}, statusCode: 404);
          }),
        );
        await state.login(username: 'nadia', password: 'TitikLapar2026!');

        bool? deleteResult;
        await tester.pumpWidget(
          _wrapWithAppState(
            state,
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      deleteResult = await showDeleteAccountSheet(context);
                    },
                    child: const Text('Buka Hapus'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Hapus'));
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const Key('delete-account-submit-btn'));
        final passwordField = find.byKey(
          const Key('delete-account-password-field'),
        );
        final confirmBox = find.byKey(
          const Key('delete-account-confirm-checkbox'),
        );

        // 1. Empty password validation.
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Kata sandi wajib diisi untuk konfirmasi.'),
          findsOneWidget,
        );

        // 2. Unchecked confirmation box validation.
        await tester.enterText(
          find.descendant(
            of: passwordField,
            matching: find.byType(TextFormField),
          ),
          'TitikLapar2026!',
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Centang kotak konfirmasi penghapusan permanen terlebih dahulu.',
          ),
          findsOneWidget,
        );

        // 3. Check box -> server 400 wrong password keeps session active.
        await tester.ensureVisible(confirmBox);
        await tester.tap(confirmBox);
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi tidak sesuai.'), findsOneWidget);
        expect(state.isAuthenticated, isTrue);

        // 4. Server 409 ProtectedError conflict keeps session active.
        deleteBehavior = '409';
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Akun masih memiliki data terkait yang harus diselesaikan.',
          ),
          findsOneWidget,
        );
        expect(state.isAuthenticated, isTrue);

        // 5. Server 204 deletes account, closes sheet with `true`, clears session.
        deleteBehavior = '204';
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(deleteResult, isTrue);
        expect(state.isAuthenticated, isFalse);
        expect(state.hasProfile, isFalse);
        expect(state.profile.username, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('DonorContactSheet tests (390x844 viewport)', () {
    testWidgets(
      'DonorContactSheet loads GET /api/contacts/2/, hides email, handles copy, empty, and 404 retry',
      (tester) async {
        _setPhoneViewport(tester);
        String? copiedText;
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        var contactBehavior = '404';

        final state = AppState(
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/auth/login/') {
              return _jsonResponse(<String, dynamic>{
                'token': 'tok-contact',
                'user_id': 1,
                'username': 'nadia',
              });
            }
            if (request.url.path == '/api/profile/') {
              return _jsonResponse(<String, dynamic>{
                'username': 'nadia',
                'email': 'nadia@ui.ac.id',
                'whatsapp_number': '',
                'line_id': '',
                'default_location': null,
              });
            }
            if (request.url.path == '/api/locations/') {
              return _jsonResponse(<String, dynamic>{
                'count': 0,
                'next': null,
                'results': <Object?>[],
              });
            }
            if (request.url.path == '/api/contacts/2/') {
              if (contactBehavior == '404') {
                return _jsonResponse(<String, dynamic>{
                  'detail': 'Donor tidak ditemukan.',
                }, statusCode: 404);
              }
              if (contactBehavior == 'empty') {
                return _jsonResponse(<String, dynamic>{
                  'username': 'tanpa_kontak',
                  'whatsapp_number': '',
                  'line_id': '',
                });
              }
              return _jsonResponse(<String, dynamic>{
                'username': 'bima_kos',
                'whatsapp_number': '6285711112222',
                'line_id': 'bima.depok',
                'email': 'bima@ui.ac.id',
              });
            }
            return _jsonResponse(<String, dynamic>{}, statusCode: 404);
          }),
        );
        await state.login(username: 'nadia', password: 'TitikLapar2026!');

        await tester.pumpWidget(
          _wrapWithAppState(
            state,
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => showDonorContactSheet(
                      context,
                      userId: 2,
                      foodName: 'Roti Gandum',
                    ),
                    child: const Text('Buka Kontak'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Kontak'));
        await tester.pumpAndSettle();

        // 1. 404 error shows retry button.
        expect(find.text('Donor tidak ditemukan.'), findsOneWidget);
        expect(find.text('Coba lagi'), findsOneWidget);

        // 2. Retry succeeds and shows public contacts only (never email).
        contactBehavior = 'ok';
        await tester.tap(find.text('Coba lagi'));
        await tester.pumpAndSettle();

        expect(find.text('@bima_kos · Roti Gandum'), findsOneWidget);
        expect(find.text('6285711112222'), findsOneWidget);
        expect(find.text('https://wa.me/6285711112222'), findsOneWidget);
        expect(find.text('bima.depok'), findsOneWidget);
        expect(find.text('bima@ui.ac.id'), findsNothing);

        final copyWaBtn = find.byKey(const Key('donor-copy-whatsapp-btn'));
        await tester.ensureVisible(copyWaBtn);
        await tester.pumpAndSettle();
        await tester.tap(copyWaBtn);
        await tester.pumpAndSettle();
        expect(copiedText, '6285711112222');
        expect(find.text('WhatsApp disalin.'), findsOneWidget);

        // 3. Close and reopen for empty-contact state.
        await tester.tap(find.text('Tutup').last);
        await tester.pumpAndSettle();

        contactBehavior = 'empty';
        await tester.tap(find.text('Buka Kontak'));
        await tester.pumpAndSettle();

        expect(
          find.text('Donor belum menambahkan WhatsApp atau ID Line.'),
          findsOneWidget,
        );
        expect(UserProfile.isValidWhatsapp(''), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AppState stays compatible with PR #10 SavedLocation, LokasiTersimpan, and PetaBerbagi',
      (tester) async {
        _setPhoneViewport(tester);
        final state = AppState(
          initialConfig: const ApiConfig(mode: ApiMode.localDemo),
        );
        await state.login(username: 'nadia', password: 'TitikLapar2026!');
        expect(state.defaultLocation?.latitude, closeTo(-6.366, 0.001));

        await state.setDefaultLocation('2');
        expect(state.profile.defaultLocationId, '2');
        expect(state.defaultLocation?.areaName, 'Kukusan, Depok');

        state.focusOfferOnMap('99');
        expect(state.focusedOfferIdForMap, '99');

        await tester.pumpWidget(
          const MaterialApp(home: Builder(builder: _buildScopeFallbackCheck)),
        );
        expect(find.text('fallback-ok'), findsOneWidget);
      },
    );
  });
}

Widget _buildScopeFallbackCheck(BuildContext context) {
  final state = AppStateScope.of(context);
  return Text(state.isAuthenticated ? 'auth' : 'fallback-ok');
}
