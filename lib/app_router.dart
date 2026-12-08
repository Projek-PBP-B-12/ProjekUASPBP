import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';
import 'domain/repository_failure.dart';
import 'models/food_item.dart';
import 'models/penawaran.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/beranda.dart';
import 'screens/detail_penawaran.dart';
import 'screens/form_penawaran.dart';
import 'screens/landing_page.dart';
import 'screens/lokasi_tersimpan.dart';
import 'screens/makananku/makananku.dart';
import 'screens/makananku/tambah_makanan.dart';
import 'screens/notifikasi.dart';
import 'screens/papan_berbagi.dart';
import 'screens/peta_berbagi.dart';
import 'screens/profile/edit_profil_screen.dart';
import 'screens/profil.dart';
import 'state/app_state.dart';
import 'widgets/left_drawer.dart';

const _protectedRoots = {
  AppRoutes.inventory,
  '/food',
  AppRoutes.sharing,
  AppRoutes.map,
  AppRoutes.locations,
  AppRoutes.notifications,
  AppRoutes.profile,
};

bool _requiresLogin(Uri uri) =>
    uri.pathSegments.isNotEmpty &&
    _protectedRoots.contains('/${uri.pathSegments.first}');

String _authRoute(String path, String? destination) => Uri(
  path: path,
  queryParameters: destination == null ? null : {'next': destination},
).toString();

String _afterLogin(String? destination) {
  final uri = destination == null ? null : Uri.tryParse(destination);
  return uri != null &&
          !uri.hasScheme &&
          !uri.hasAuthority &&
          uri.path.startsWith('/') &&
          _requiresLogin(uri)
      ? uri.toString()
      : AppRoutes.home;
}

GoRouter createAppRouter(AppState session, {Future<void>? restored}) {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final authChanges = _AuthRefreshListenable(session);
  return GoRouter(
    refreshListenable: authChanges,
    redirect: (_, route) async {
      if (restored != null) await restored;
      final uri = route.uri;
      final authPage =
          uri.path == AppRoutes.login || uri.path == AppRoutes.register;
      if (!session.isAuthenticated && _requiresLogin(uri)) {
        return _authRoute(AppRoutes.login, uri.toString());
      }
      if (session.isAuthenticated && authPage) {
        return _afterLogin(uri.queryParameters['next']);
      }
      return null;
    },
    errorBuilder: (_, _) => const _RouteMessage('Halaman tidak ditemukan.'),
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Beranda(),
        routes: [
          _page(
            AppRoutes.onboarding,
            (context, _) => LandingPage(
              onRegister: () => context.go(AppRoutes.register),
              onLogin: () => context.go(AppRoutes.login),
              onPreview: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
            ),
          ),
          _page(
            AppRoutes.login,
            (context, route) => LoginScreen(
              onLoginSuccess: () =>
                  context.go(_afterLogin(route.uri.queryParameters['next'])),
              onGoToRegister: () => context.go(
                _authRoute(
                  AppRoutes.register,
                  route.uri.queryParameters['next'],
                ),
              ),
            ),
          ),
          _page(
            AppRoutes.register,
            (context, route) => RegisterScreen(
              onRegisterSuccess: () =>
                  context.go(_afterLogin(route.uri.queryParameters['next'])),
              onGoToLogin: () => context.go(
                _authRoute(AppRoutes.login, route.uri.queryParameters['next']),
              ),
            ),
          ),
          _page(
            AppRoutes.inventory,
            (_, _) => _online(session, 'Makananku', const MakanankuScreen()),
            routes: [
              _page('edit/:id', (_, route) {
                final id = route.pathParameters['id']!;
                final previous = route.extra;
                return _online(
                  session,
                  'Edit Makanan',
                  _LoadEditor<FoodItem>(
                    key: ValueKey(id),
                    load: () => previous is FoodItem && previous.id == id
                        ? Future.value(previous)
                        : session.foods.detail(id),
                    builder: (food) => TambahMakananScreen(initialItem: food),
                  ),
                );
              }),
            ],
          ),
          _page(
            AppRoutes.addFood,
            (_, _) =>
                _online(session, 'Tambah Makanan', const TambahMakananScreen()),
          ),
          _page(
            AppRoutes.sharing,
            (_, _) => _online(session, 'Papan Berbagi', const PapanBerbagi()),
            routes: [
              _page(
                'new',
                (_, route) => _online(
                  session,
                  'Buat Penawaran',
                  FormPenawaran(
                    api: session.sharedPosts,
                    makananAwalId: int.tryParse(
                      route.uri.queryParameters['food'] ?? '',
                    ),
                  ),
                ),
              ),
              _page(
                ':id',
                (context, route) {
                  final id = _offerId(route);
                  if (id == null) {
                    return const _RouteMessage('Penawaran tidak ditemukan.');
                  }
                  final extra = route.extra;
                  final preview =
                      extra is OfferRoutePreview && extra.offer.id == id
                      ? extra
                      : null;
                  return _online(
                    session,
                    'Detail Penawaran',
                    DetailPenawaran(
                      key: ValueKey(id),
                      api: session.sharedPosts,
                      id: id,
                      ringkasan: preview?.offer,
                      userId: session.userId,
                      onTidakTersedia: preview?.onUnavailable,
                      onOpenMapForOffer: (offerId) =>
                          context.push<void>(AppRoutes.focusOnMap(offerId)),
                    ),
                  );
                },
                routes: [
                  _page('edit', (_, route) {
                    final id = _offerId(route);
                    if (id == null) {
                      return const _RouteMessage('Penawaran tidak ditemukan.');
                    }
                    final extra = route.extra;
                    return _online(
                      session,
                      'Edit Penawaran',
                      _LoadEditor<Penawaran>(
                        key: ValueKey(id),
                        load: () =>
                            extra is Penawaran &&
                                extra.id == id &&
                                extra.pemilikId == session.userId
                            ? Future.value(extra)
                            : session.sharedPosts.detail(
                                id,
                                userId: session.userId,
                              ),
                        builder: (offer) =>
                            offer.pemilikId == session.userId && offer.aktif
                            ? FormPenawaran(
                                api: session.sharedPosts,
                                penawaran: offer,
                              )
                            : const _RouteMessage(
                                'Penawaran ini tidak dapat diedit.',
                              ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
          _page(
            AppRoutes.map,
            (_, route) =>
                PetaBerbagi(focusOfferId: route.uri.queryParameters['offer']),
          ),
          _page(
            AppRoutes.locations,
            (_, route) => LokasiTersimpan(
              tampilkanDrawer: route.uri.queryParameters['manage'] != '1',
            ),
          ),
          _page(
            AppRoutes.notifications,
            (_, _) => _online(session, 'Notifikasi', const Notifikasi()),
          ),
          _page(
            AppRoutes.profile,
            (_, _) => const Profil(),
            routes: [_page('edit', (_, _) => const EditProfilScreen())],
          ),
        ],
      ),
    ],
  );
}

int? _offerId(GoRouterState route) {
  final id = int.tryParse(route.pathParameters['id'] ?? '');
  return id != null && id > 0 ? id : null;
}

GoRoute _page(
  String path,
  GoRouterWidgetBuilder builder, {
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path.startsWith('/') ? path.substring(1) : path,
  routes: routes,
  pageBuilder: (context, state) {
    final child = builder(context, state);
    if (MediaQuery.disableAnimationsOf(context)) {
      return NoTransitionPage(key: state.pageKey, child: child);
    }
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
        child: SlideTransition(
          position: animation.drive(
            Tween(
              begin: const Offset(0.024, 0),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)),
          ),
          child: child,
        ),
      ),
    );
  },
);

Widget _online(AppState session, String title, Widget child) =>
    session.apiConfig.isLocalDemo
    ? Scaffold(
        appBar: AppBar(title: Text(title)),
        drawer: const LeftDrawer(),
        body: const Center(
          child: Text('Fitur ini tersedia di mode Server Live.'),
        ),
      )
    : child;

class _LoadEditor<T> extends StatefulWidget {
  const _LoadEditor({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(T) builder;

  @override
  State<_LoadEditor<T>> createState() => _LoadEditorState<T>();
}

class _LoadEditorState<T> extends State<_LoadEditor<T>> {
  late Future<T> _data = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        final message = switch (snapshot.error) {
          SharedPostException(:final pesan) => pesan,
          ApiException(:final message) => message,
          _ => 'Data gagal dimuat.',
        };
        return _RouteMessage(
          message,
          onRetry: () {
            setState(() {
              _data = widget.load();
            });
          },
        );
      }
      return widget.builder(snapshot.requireData);
    },
  );
}

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(this._session)
    : _lastAuthenticated = _session.isAuthenticated;

  final AppState _session;
  bool _lastAuthenticated;
  bool _attached = false;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (!_attached) {
      _attached = true;
      _lastAuthenticated = _session.isAuthenticated;
      _session.addListener(_handleSessionChange);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (_attached && !hasListeners) {
      _attached = false;
      _session.removeListener(_handleSessionChange);
    }
  }

  void _handleSessionChange() {
    final current = _session.isAuthenticated;
    if (current == _lastAuthenticated) return;
    _lastAuthenticated = current;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_attached) {
      _attached = false;
      _session.removeListener(_handleSessionChange);
    }
    super.dispose();
  }
}

class _RouteMessage extends StatelessWidget {
  const _RouteMessage(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('TitikLapar')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          TextButton(
            onPressed: () => context.go(AppRoutes.home),
            child: const Text('Kembali ke Beranda'),
          ),
        ],
      ),
    ),
  );
}
