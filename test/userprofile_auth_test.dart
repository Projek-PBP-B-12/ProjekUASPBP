import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projekuaspbp/models/donor_contact.dart';
import 'package:projekuaspbp/models/user_profile.dart';
import 'package:projekuaspbp/screens/auth/login_screen.dart';
import 'package:projekuaspbp/screens/auth/register_screen.dart';
import 'package:projekuaspbp/screens/landing_page.dart';
import 'package:projekuaspbp/screens/profile/server_settings_sheet.dart';
import 'package:projekuaspbp/services/api_client.dart';
import 'package:projekuaspbp/services/api_config.dart';
import 'package:projekuaspbp/services/session_storage.dart';
import 'package:projekuaspbp/services/user_profile_api.dart';
import 'package:projekuaspbp/state/app_state.dart';

http.Response _jsonResponse(
  Object? body, {
  int statusCode = 200,
  Map<String, String> headers = const <String, String>{},
}) {
  return http.Response(
    body == null ? '' : jsonEncode(body),
    statusCode,
    headers: <String, String>{
      'content-type': 'application/json; charset=utf-8',
      ...headers,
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
  group('Model & ApiConfig unit tests', () {
    test('UserProfile.fromJson parses int, string, null default_location, and userId override', () {
      final fromInt = UserProfile.fromJson(<String, dynamic>{
        'username': 'nadia',
        'email': 'nadia@ui.ac.id',
        'whatsapp_number': '6281234567890',
        'line_id': 'nadia_pbp',
        'default_location': 5,
      }, userId: 42);
      expect(fromInt.userId, 42);
      expect(fromInt.username, 'nadia');
      expect(fromInt.defaultLocationId, '5');
      expect(fromInt.defaultLocationIdInt, 5);
      expect(fromInt.toPatchJson(), <String, dynamic>{
        'email': 'nadia@ui.ac.id',
        'whatsapp_number': '6281234567890',
        'line_id': 'nadia_pbp',
        'default_location': 5,
      });

      final fromString = UserProfile.fromJson(<String, dynamic>{
        'username': 'bima',
        'email': 'bima@ui.ac.id',
        'whatsapp_number': '',
        'line_id': '',
        'default_location': '12',
      });
      expect(fromString.defaultLocationId, '12');

      final fromNull = UserProfile.fromJson(<String, dynamic>{
        'username': 'citra',
        'email': 'citra@ui.ac.id',
        'whatsapp_number': '',
        'line_id': '',
        'default_location': null,
      });
      expect(fromNull.defaultLocationId, isNull);
      expect(
        fromInt.copyWith(clearDefaultLocation: true).defaultLocationId,
        isNull,
      );
    });

    test('UserProfile WhatsApp validation, initials, contactLabel, and link helpers', () {
      expect(UserProfile.isValidWhatsapp(''), isTrue);
      expect(UserProfile.isValidWhatsapp('   '), isTrue);
      expect(UserProfile.isValidWhatsapp('6281234567890'), isTrue);
      expect(UserProfile.isValidWhatsapp('+6281234567890'), isFalse);
      expect(UserProfile.isValidWhatsapp('081234567890'), isFalse);
      expect(UserProfile.isValidWhatsapp('1234567'), isFalse);
      expect(UserProfile.isValidWhatsapp('1234567890123456'), isFalse);
      expect(UserProfile.isValidWhatsapp('62812 3456'), isFalse);

      const full = UserProfile(
        username: 'nadia_p',
        displayName: 'Nadia Putri',
        email: 'nadia@ui.ac.id',
        whatsappNumber: '6281234567890',
        lineId: 'nadia_pbp',
      );
      expect(full.initials, 'NP');
      expect(full.contactLabel, 'WhatsApp & Line');
      expect(full.whatsappLink, 'https://wa.me/6281234567890');
      expect(full.copyWith(lineId: '').contactLabel, 'WhatsApp');
      expect(full.copyWith(whatsappNumber: '').contactLabel, 'Line');
      expect(
        full.copyWith(whatsappNumber: '', lineId: '').contactLabel,
        'Belum diatur',
      );
    });

    test('DonorContact.fromJson exposes public contacts only and builds valid wa.me URL', () {
      final valid = DonorContact.fromJson(<String, dynamic>{
        'username': 'nadia',
        'whatsapp_number': '6281234567890',
        'line_id': 'nadia_pbp',
        'email': 'should_not_leak@ui.ac.id',
      });
      expect(valid.username, 'nadia');
      expect(valid.whatsappNumber, '6281234567890');
      expect(valid.lineId, 'nadia_pbp');
      expect(valid.whatsappUrl, 'https://wa.me/6281234567890');
      expect(valid.hasAnyContact, isTrue);

      final invalidWa = DonorContact.fromJson(<String, dynamic>{
        'username': 'anon',
        'whatsapp_number': '+6281',
        'line_id': '',
      });
      expect(invalidWa.whatsappUrl, isNull);

      final empty = DonorContact.fromJson(<String, dynamic>{
        'username': 'anon',
        'whatsapp_number': '',
        'line_id': '',
      });
      expect(empty.whatsappUrl, isNull);
      expect(empty.hasAnyContact, isFalse);
    });

    test(
      'ApiConfig.normalizedBaseUrl strips trailing slashes and /api suffix',
      () {
        const cfg1 = ApiConfig(baseUrl: 'http://127.0.0.1:8000///');
        expect(cfg1.normalizedBaseUrl, 'http://127.0.0.1:8000');

        const cfg2 = ApiConfig(
          baseUrl: 'https://justin-evan-titiklapar.pws.cs.ui.ac.id/api/',
        );
        expect(
          cfg2.normalizedBaseUrl,
          'https://justin-evan-titiklapar.pws.cs.ui.ac.id',
        );
      },
    );
  });

  group('UserProfileApi DRF contract tests', () {
    test('register sends unauthenticated POST and handles 201 and 400 field errors', () async {
      var failMode = false;
      final client = TitikApiClient(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/auth/register/');
          expect(request.headers.containsKey('Authorization'), isFalse);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(
            body.keys,
            containsAll(<String>[
              'username',
              'email',
              'password1',
              'password2',
            ]),
          );
          if (failMode) {
            return _jsonResponse(<String, dynamic>{
              'username': <String>['Nama pengguna sudah digunakan.'],
            }, statusCode: 400);
          }
          return _jsonResponse(<String, dynamic>{
            'id': 15,
            'username': body['username'],
          }, statusCode: 201);
        }),
        baseUrlProvider: () => ApiConfig.pwsUrl,
        tokenProvider: () => 'unused-token',
      );

      final api = UserProfileApi(client);
      final created = await api.register(
        username: 'nadia_baru',
        email: 'nadia@ui.ac.id',
        password1: 'Rahasia2026!',
        password2: 'Rahasia2026!',
      );
      expect(created.id, 15);
      expect(created.username, 'nadia_baru');

      failMode = true;
      await expectLater(
        api.register(
          username: 'nadia',
          email: 'nadia@ui.ac.id',
          password1: 'Rahasia2026!',
          password2: 'Rahasia2026!',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.fieldErrors['username'],
                'fieldErrors[username]',
                <String>['Nama pengguna sudah digunakan.'],
              ),
        ),
      );
    });

    test('login parses token and handles 401 and 429 retry-after', () async {
      var mode = 'ok';
      final client = TitikApiClient(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/auth/login/');
          expect(request.headers.containsKey('Authorization'), isFalse);
          if (mode == '401') {
            return _jsonResponse(<String, dynamic>{
              'detail': 'Nama pengguna atau kata sandi tidak sesuai.',
            }, statusCode: 401);
          }
          if (mode == '429') {
            return _jsonResponse(
              <String, dynamic>{'detail': 'Request was throttled.'},
              statusCode: 429,
              headers: const <String, String>{'retry-after': '42'},
            );
          }
          return _jsonResponse(<String, dynamic>{
            'token': 'tok-abc-123',
            'user_id': 9,
            'username': 'nadia',
          });
        }),
        baseUrlProvider: () => ApiConfig.pwsUrl,
        tokenProvider: () => null,
      );

      final api = UserProfileApi(client);
      final session = await api.login(
        username: 'nadia',
        password: 'TitikLapar2026!',
      );
      expect(session.token, 'tok-abc-123');
      expect(session.userId, 9);
      expect(session.username, 'nadia');

      mode = '401';
      await expectLater(
        api.login(username: 'nadia', password: 'salah'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'Nama pengguna atau kata sandi tidak sesuai.',
              ),
        ),
      );

      mode = '429';
      await expectLater(
        api.login(username: 'nadia', password: 'salah'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 42),
        ),
      );
    });

    test('logout, getProfile, updateProfile PATCH/PUT, deleteAccount, getDonorContact, and paginated locations', () async {
      final methods = <String>[];
      final client = TitikApiClient(
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Token tok-999');
          methods.add('${request.method} ${request.url.path}');

          if (request.url.path == '/api/auth/logout/' &&
              request.method == 'POST') {
            return http.Response('', 204);
          }
          if (request.url.path == '/api/profile/' && request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'username': 'nadia',
              'email': 'nadia@ui.ac.id',
              'whatsapp_number': '6281234567890',
              'line_id': 'nadia_pbp',
              'default_location': 3,
            });
          }
          if (request.url.path == '/api/profile/' &&
              (request.method == 'PATCH' || request.method == 'PUT')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['email'], 'baru@ui.ac.id');
            expect(body['whatsapp_number'], '6289988776655');
            expect(body['line_id'], 'nadia_new');
            expect(body['default_location'], isNull);
            return _jsonResponse(<String, dynamic>{
              'username': 'nadia',
              ...body,
            });
          }
          if (request.url.path == '/api/profile/' &&
              request.method == 'DELETE') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['password'] == 'conflict') {
              return _jsonResponse(<String, dynamic>{
                'detail':
                    'Akun masih memiliki data terkait yang harus diselesaikan.',
              }, statusCode: 409);
            }
            if (body['password'] != 'valid-pass' || body['confirm'] != true) {
              return _jsonResponse(<String, dynamic>{
                'password': <String>['Kata sandi tidak sesuai.'],
              }, statusCode: 400);
            }
            return http.Response('', 204);
          }
          if (request.url.path == '/api/contacts/7/' &&
              request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'username': 'bima_kos',
              'whatsapp_number': '6285711112222',
              'line_id': 'bima.depok',
            });
          }
          if (request.url.path == '/api/locations/' &&
              request.method == 'GET') {
            final page = request.url.queryParameters['page'];
            if (page == '2') {
              return _jsonResponse(<String, dynamic>{
                'count': 2,
                'next': null,
                'results': <Map<String, dynamic>>[
                  <String, dynamic>{'id': 4, 'area_name': 'Kukusan'},
                ],
              });
            }
            return _jsonResponse(<String, dynamic>{
              'count': 2,
              'next': '/api/locations/?page=2',
              'results': <Map<String, dynamic>>[
                <String, dynamic>{'id': 3, 'area_name': 'Beji'},
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'detail': 'Not found',
          }, statusCode: 404);
        }),
        baseUrlProvider: () => ApiConfig.pwsUrl,
        tokenProvider: () => 'tok-999',
      );

      final api = UserProfileApi(client);
      await api.logout();

      final profile = await api.getProfile(userId: 99);
      expect(profile.userId, 99);
      expect(profile.defaultLocationId, '3');

      final patched = await api.updateProfile(
        email: 'baru@ui.ac.id',
        whatsappNumber: '6289988776655',
        lineId: 'nadia_new',
        defaultLocationId: null,
        userId: 99,
      );
      expect(patched.email, 'baru@ui.ac.id');

      final put = await api.updateProfile(
        email: 'baru@ui.ac.id',
        whatsappNumber: '6289988776655',
        lineId: 'nadia_new',
        defaultLocationId: null,
        usePut: true,
        userId: 99,
      );
      expect(put.lineId, 'nadia_new');

      await expectLater(
        api.deleteAccount(password: 'wrong', confirm: true),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
      await expectLater(
        api.deleteAccount(password: 'conflict', confirm: true),
        throwsA(
          isA<ApiException>().having((e) => e.isConflict, 'isConflict', isTrue),
        ),
      );
      await api.deleteAccount(password: 'valid-pass', confirm: true);

      final contact = await api.getDonorContact(7);
      expect(contact.username, 'bima_kos');
      expect(contact.whatsappUrl, 'https://wa.me/6285711112222');

      final locations = await api.getOwnLocations();
      expect(locations.map((e) => e.id).toList(), <String>['3', '4']);
      expect(
        methods,
        containsAll(<String>[
          'POST /api/auth/logout/',
          'PATCH /api/profile/',
          'PUT /api/profile/',
          'DELETE /api/profile/',
          'GET /api/contacts/7/',
        ]),
      );
    });
  });

  group('AppState session & account lifecycle tests', () {
    test('login loads profile & locations, logout clears even if server errors, failed deleteAccount preserves session', () async {
      var allowDelete = false;
      final storage = MemorySessionStorage();

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          return _jsonResponse(<String, dynamic>{
            'token': 'live-tok-1',
            'user_id': 7,
            'username': 'nadia',
          });
        }
        if (request.url.path == '/api/profile/' && request.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'username': 'nadia',
            'email': 'nadia@ui.ac.id',
            'whatsapp_number': '6281234567890',
            'line_id': 'nadia_pbp',
            'default_location': 10,
          });
        }
        if (request.url.path == '/api/locations/') {
          return _jsonResponse(<String, dynamic>{
            'count': 1,
            'next': null,
            'results': <Map<String, dynamic>>[
              <String, dynamic>{'id': 10, 'area_name': 'Pondok Cina'},
            ],
          });
        }
        if (request.url.path == '/api/auth/logout/') {
          return _jsonResponse(<String, dynamic>{
            'detail': 'Server error',
          }, statusCode: 500);
        }
        if (request.url.path == '/api/profile/' && request.method == 'DELETE') {
          if (!allowDelete) {
            return _jsonResponse(<String, dynamic>{
              'password': <String>['Kata sandi tidak sesuai.'],
            }, statusCode: 400);
          }
          return http.Response('', 204);
        }
        return http.Response('', 404);
      });

      final state = AppState(storage: storage, httpClient: mockHttp);
      await state.login(username: 'nadia', password: 'TitikLapar2026!');
      expect(state.isAuthenticated, isTrue);
      expect(state.token, 'live-tok-1');
      expect(state.userId, 7);
      expect(state.profile.defaultLocationId, '10');
      expect(state.defaultLocation?.areaName, 'Pondok Cina');
      expect((await storage.load()).hasToken, isTrue);

      await expectLater(
        state.deleteAccount(password: 'salah', confirm: true),
        throwsA(isA<ApiException>()),
      );
      expect(state.isAuthenticated, isTrue);

      allowDelete = true;
      await state.deleteAccount(password: 'benar', confirm: true);
      expect(state.isAuthenticated, isFalse);
      expect(state.hasProfile, isFalse);
      expect(state.profile.username, isEmpty);
      expect((await storage.load()).hasToken, isFalse);

      await state.login(username: 'nadia', password: 'TitikLapar2026!');
      expect(state.isAuthenticated, isTrue);
      await state
          .logout(); // server returns 500, local session must still clear
      expect(state.isAuthenticated, isFalse);
      expect((await storage.load()).hasToken, isFalse);

      await state.login(username: 'nadia', password: 'TitikLapar2026!');
      await state.switchConfig(
        const ApiConfig(
          mode: ApiMode.localDemo,
          baseUrl: ApiConfig.localHostUrl,
        ),
      );
      expect(state.apiConfig.isLocalDemo, isTrue);
      expect(state.isAuthenticated, isFalse);
      expect(state.hasProfile, isFalse);
      expect(state.profile.username, isEmpty);
    });
  });

  group('UserProfile widget tests (390x844 viewport)', () {
    testWidgets(
      'LandingPage renders and opens ServerSettingsSheet without overflow',
      (tester) async {
        _setPhoneViewport(tester);
        final state = AppState();
        var registerTapped = false;
        var loginTapped = false;
        var previewTapped = false;

        await tester.pumpWidget(
          _wrapWithAppState(
            state,
            LandingPage(
              onRegister: () => registerTapped = true,
              onLogin: () => loginTapped = true,
              onPreview: () => previewTapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Selamatkan makanan sebelum terlupakan.'),
          findsOneWidget,
        );
        expect(find.text('Mulai Sekarang'), findsOneWidget);
        expect(find.text('Masuk'), findsOneWidget);
        expect(find.text('Lihat Pratinjau Aplikasi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('onboarding-server-mode-btn')));
        await tester.pumpAndSettle();
        expect(find.text('Pengaturan Server & Mode'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final batalBtn = find.text('Batal');
        await tester.ensureVisible(batalBtn);
        await tester.tap(batalBtn);
        await tester.pumpAndSettle();

        final registerBtn = find.text('Mulai Sekarang');
        await tester.ensureVisible(registerBtn);
        await tester.tap(registerBtn);
        await tester.pump();

        final loginBtn = find.text('Masuk');
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pump();

        final previewBtn = find.text('Lihat Pratinjau Aplikasi');
        await tester.ensureVisible(previewBtn);
        await tester.tap(previewBtn);
        await tester.pumpAndSettle();

        expect(registerTapped, isTrue);
        expect(loginTapped, isTrue);
        expect(previewTapped, isTrue);
        expect(state.isPreviewMode, isTrue);
      },
    );

    testWidgets(
      'LoginScreen validates empty fields, shows 401 error, and logs in via demo autofill',
      (tester) async {
        _setPhoneViewport(tester);
        final state = AppState(
          initialConfig: const ApiConfig(mode: ApiMode.localDemo),
        );
        var loggedIn = false;

        await tester.pumpWidget(
          _wrapWithAppState(
            state,
            LoginScreen(
              onLoginSuccess: () => loggedIn = true,
              onGoToRegister: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final submitBtn = find.widgetWithText(FilledButton, 'Masuk');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Nama pengguna wajib diisi.'), findsOneWidget);
        expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).at(0), 'nadia');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'salah-banget',
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Nama pengguna atau kata sandi tidak sesuai.'),
          findsOneWidget,
        );

        final fillDemoBtn = find.byKey(const Key('login-fill-demo-btn'));
        await tester.ensureVisible(fillDemoBtn);
        await tester.tap(fillDemoBtn);
        await tester.pumpAndSettle();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(loggedIn, isTrue);
        expect(state.isAuthenticated, isTrue);
        expect(state.username, 'nadia');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RegisterScreen validates required email/passwords, surfaces username error, and auto-logins on success',
      (tester) async {
        _setPhoneViewport(tester);
        final state = AppState(
          initialConfig: const ApiConfig(mode: ApiMode.localDemo),
        );
        var registered = false;

        await tester.pumpWidget(
          _wrapWithAppState(
            state,
            RegisterScreen(
              onRegisterSuccess: () => registered = true,
              onGoToLogin: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final submitBtn = find.widgetWithText(FilledButton, 'Daftar');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Email wajib diisi.'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).at(0), 'nadia');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'nadia@ui.ac.id',
        );
        await tester.enterText(find.byType(TextFormField).at(2), '12345678');
        await tester.enterText(find.byType(TextFormField).at(3), 'beda');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Kata sandi tidak boleh hanya berisi angka.'),
          findsOneWidget,
        );
        expect(find.text('Kata sandi tidak cocok.'), findsOneWidget);

        // Existing username triggers 400 field error from demo/backend
        await tester.enterText(
          find.byType(TextFormField).at(2),
          'TitikLapar2026!',
        );
        await tester.enterText(
          find.byType(TextFormField).at(3),
          'TitikLapar2026!',
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Nama pengguna sudah digunakan.'), findsOneWidget);

        // Unique username succeeds and logs in automatically
        await tester.enterText(find.byType(TextFormField).at(0), 'ghulam_pbp');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'ghulam@ui.ac.id',
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(registered, isTrue);
        expect(state.isAuthenticated, isTrue);
        expect(state.username, 'ghulam_pbp');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ServerSettingsSheet validates custom URL and resets session on switch to demo',
      (tester) async {
        _setPhoneViewport(tester);
        final mockState = AppState(
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/auth/login/') {
              return _jsonResponse(<String, dynamic>{
                'token': 'tok-live',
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
            return _jsonResponse(<String, dynamic>{'results': <Object?>[]});
          }),
        );
        await mockState.login(username: 'nadia', password: 'TitikLapar2026!');
        expect(mockState.isAuthenticated, isTrue);

        await tester.pumpWidget(
          _wrapWithAppState(
            mockState,
            Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: FilledButton(
                      onPressed: () => showServerSettingsSheet(context),
                      child: const Text('Buka Pengaturan'),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Buka Pengaturan'));
        await tester.pumpAndSettle();

        final customChip = find.text('Custom URL');
        await tester.ensureVisible(customChip);
        await tester.tap(customChip);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, 'not-a-url');
        final applyBtn = find.byKey(const Key('server-settings-apply-btn'));
        await tester.ensureVisible(applyBtn);
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Gunakan URL valid diawali http:// atau https://.'),
          findsOneWidget,
        );

        final demoCard = find.byKey(const Key('server-mode-demo-card'));
        await tester.ensureVisible(demoCard);
        await tester.tap(demoCard);
        await tester.pumpAndSettle();

        await tester.ensureVisible(applyBtn);
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();

        expect(mockState.apiConfig.isLocalDemo, isTrue);
        expect(mockState.isAuthenticated, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
