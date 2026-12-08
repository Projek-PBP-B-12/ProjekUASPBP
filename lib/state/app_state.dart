import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../models/donor_contact.dart';
import '../models/penawaran.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/api_config.dart';
import '../services/session_storage.dart';
import '../services/user_profile_api.dart';
import '../services/user_profile_demo.dart';

/// Paginated, filtered, and sorted result for Papan Berbagi (6 per page).
class BoardOffersPage {
  const BoardOffersPage({
    required this.offers,
    required this.totalCount,
    required this.allCount,
    required this.visibleCount,
    required this.pageNumber,
    required this.hasMore,
    required this.hasOrigin,
    required this.effectiveRadiusKm,
    required this.effectiveSortBy,
  });

  final List<Penawaran> offers;
  final int totalCount;
  final int allCount;
  final int visibleCount;
  final int pageNumber;
  final bool hasMore;
  final bool hasOrigin;
  final int? effectiveRadiusKm;
  final String effectiveSortBy;
}

/// Application state managing auth session, active server mode, and `UserProfile`.
class AppState extends ChangeNotifier {
  AppState({
    SessionStorage? storage,
    ApiConfig initialConfig = const ApiConfig(),
    http.Client? httpClient,
    UserProfileGateway? liveApi,
    UserProfileGateway? demoApi,
  }) : _storage = storage ?? MemorySessionStorage(),
       _apiConfig = initialConfig.copyWith(
         baseUrl: initialConfig.normalizedBaseUrl,
       ) {
    _apiClient = TitikApiClient(
      client: httpClient,
      baseUrlProvider: () => _apiConfig.normalizedBaseUrl,
      tokenProvider: () => _token,
    );
    _liveApi = liveApi ?? UserProfileApi(_apiClient);
    _demoApi = demoApi ?? UserProfileDemoService();
  }

  final SessionStorage _storage;
  late final TitikApiClient _apiClient;
  late final UserProfileGateway _liveApi;
  late final UserProfileGateway _demoApi;

  ApiConfig _apiConfig;
  String? _token;
  int? _userId;
  String? _username;
  bool _isPreviewMode = false;
  bool _isLoadingProfile = false;
  UserProfile? _profile;
  List<ProfileLocationOption> _locations = const <ProfileLocationOption>[];

  TitikApiClient get apiClient => _apiClient;
  ApiConfig get apiConfig => _apiConfig;
  String? get token => _token;
  int? get userId => _userId;
  String? get username => _username;
  bool get isAuthenticated => _token != null && _token!.trim().isNotEmpty;
  bool get isPreviewMode => _isPreviewMode;
  bool get isLoadingProfile => _isLoadingProfile;
  UserProfile? get profile => _profile;
  List<ProfileLocationOption> get locations =>
      List<ProfileLocationOption>.unmodifiable(_locations);

  ProfileLocationOption? get defaultLocation {
    final defaultId = _profile?.defaultLocationId;
    if (defaultId == null) return null;
    for (final loc in _locations) {
      if (loc.id == defaultId) return loc;
    }
    return null;
  }

  UserProfileGateway get _gateway =>
      _apiConfig.isLocalDemo ? _demoApi : _liveApi;

  Future<void> _saveSession() {
    return _storage.save(
      SessionData(
        token: _token,
        userId: _userId,
        username: _username,
        mode: _apiConfig.mode,
        baseUrl: _apiConfig.normalizedBaseUrl,
      ),
    );
  }

  Future<void> _clearLocalAuth() async {
    _token = null;
    _userId = null;
    _username = null;
    _profile = null;
    _locations = const <ProfileLocationOption>[];
    _isPreviewMode = false;
    await _storage.clearAuth();
  }

  Future<void> _loadProfileAndLocations(int uid, String uname) async {
    final previousReminders = _profile?.expiryRemindersEnabled ?? true;
    try {
      final loaded = await _gateway.getProfile(userId: uid);
      _profile = loaded.copyWith(expiryRemindersEnabled: previousReminders);
    } on ApiException catch (err) {
      if (err.isUnauthorized) {
        await _clearLocalAuth();
        rethrow;
      }
      _profile = UserProfile(
        userId: uid,
        username: uname,
        displayName: uname,
        expiryRemindersEnabled: previousReminders,
      );
    } catch (_) {
      _profile = UserProfile(
        userId: uid,
        username: uname,
        displayName: uname,
        expiryRemindersEnabled: previousReminders,
      );
    }

    try {
      _locations = await _gateway.getOwnLocations();
    } catch (_) {
      _locations = const <ProfileLocationOption>[];
    }
  }

  /// Restores persisted server mode and auth session if available.
  Future<void> restoreSession() async {
    final saved = await _storage.load();
    _apiConfig = saved.apiConfig.copyWith(
      baseUrl: saved.apiConfig.normalizedBaseUrl,
    );
    _token = saved.token;
    _userId = saved.userId;
    _username = saved.username;
    _isPreviewMode = false;
    notifyListeners();

    if (saved.hasToken) {
      try {
        await refreshProfile();
      } on ApiException {
        // Invalid/expired tokens are already cleared inside refreshProfile.
      } catch (_) {
        // Keep session offline if server cannot be reached right now.
      }
    }
  }

  /// Switches runtime mode or backend URL and resets any active auth session.
  Future<void> switchConfig(ApiConfig nextConfig) async {
    _apiConfig = nextConfig.copyWith(baseUrl: nextConfig.normalizedBaseUrl);
    _token = null;
    _userId = null;
    _username = null;
    _profile = null;
    _locations = const <ProfileLocationOption>[];
    _isPreviewMode = false;
    await _saveSession();
    notifyListeners();
  }

  /// Registers a new TitikLapar account without logging in automatically.
  Future<RegisteredUser> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  }) {
    return _gateway.register(
      username: username.trim(),
      email: email.trim(),
      password1: password1,
      password2: password2,
    );
  }

  /// Authenticates user credentials, stores token, and loads profile.
  Future<void> login({
    required String username,
    required String password,
  }) async {
    final session = await _gateway.login(
      username: username.trim(),
      password: password,
    );
    _token = session.token;
    _userId = session.userId;
    _username = session.username;
    _isPreviewMode = false;
    await _saveSession();

    await _loadProfileAndLocations(session.userId, session.username);
    notifyListeners();
  }

  /// Marks onboarding preview mode without modifying server configuration.
  Future<void> enterPreview() async {
    _isPreviewMode = true;
    notifyListeners();
  }

  /// Reloads current user's profile and own locations from the active gateway.
  Future<void> refreshProfile() async {
    if (!isAuthenticated) return;
    _isLoadingProfile = true;
    notifyListeners();

    try {
      final previousReminders = _profile?.expiryRemindersEnabled ?? true;
      final loaded = await _gateway.getProfile(userId: _userId);
      _profile = loaded.copyWith(expiryRemindersEnabled: previousReminders);
      _username = loaded.username.isNotEmpty ? loaded.username : _username;
      try {
        _locations = await _gateway.getOwnLocations();
      } catch (_) {
        // Preserve previously loaded locations if locations fetch fails.
      }
    } on ApiException catch (err) {
      if (err.isUnauthorized) {
        await _clearLocalAuth();
      }
      rethrow;
    } finally {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  /// Updates the authenticated user's email, WhatsApp, Line ID, and default location.
  Future<UserProfile> updateProfile({
    required String email,
    required String whatsappNumber,
    required String lineId,
    int? defaultLocationId,
    bool usePut = false,
  }) async {
    final previousReminders = _profile?.expiryRemindersEnabled ?? true;
    final updated = await _gateway.updateProfile(
      email: email,
      whatsappNumber: whatsappNumber,
      lineId: lineId,
      defaultLocationId: defaultLocationId,
      usePut: usePut,
      userId: _userId,
    );
    _profile = updated.copyWith(expiryRemindersEnabled: previousReminders);
    notifyListeners();
    return _profile!;
  }

  /// Logs out from backend (best-effort) and clears local auth session.
  Future<void> logout() async {
    if (isAuthenticated) {
      try {
        await _gateway.logout();
      } catch (_) {
        // Ignore network/401 errors so local logout always succeeds.
      }
    }
    await _clearLocalAuth();
    notifyListeners();
  }

  /// Permanently deletes the account; only clears local session on success.
  Future<void> deleteAccount({
    required String password,
    required bool confirm,
  }) async {
    await _gateway.deleteAccount(password: password, confirm: confirm);
    await _clearLocalAuth();
    notifyListeners();
  }

  /// Fetches donor WhatsApp/Line contact for a listing owner.
  Future<DonorContact> getDonorContact(int userId) {
    return _gateway.getDonorContact(userId);
  }

  void toggleReminders(bool enabled) {
    final current = _profile;
    if (current == null) return;
    _profile = current.copyWith(expiryRemindersEnabled: enabled);
    notifyListeners();
  }
}

/// InheritedNotifier scope exposing [AppState] across the widget tree.
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppStateScope>()
        ?.notifier;
  }

  static AppState of(BuildContext context) {
    final state = maybeOf(context);
    assert(state != null, 'AppStateScope not found in widget tree');
    return state!;
  }

  static AppState? maybeRead(BuildContext context) {
    final widget = context
        .getElementForInheritedWidgetOfExactType<AppStateScope>()
        ?.widget;
    return widget is AppStateScope ? widget.notifier : null;
  }

  static AppState read(BuildContext context) {
    final state = maybeRead(context);
    assert(state != null, 'AppStateScope not found in widget tree');
    return state!;
  }
}
