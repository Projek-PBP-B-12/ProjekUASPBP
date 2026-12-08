import 'api_config.dart';

/// Persisted auth token and server configuration snapshot.
class SessionData {
  const SessionData({
    this.token,
    this.userId,
    this.username,
    this.mode = ApiMode.liveBackend,
    this.baseUrl = ApiConfig.pwsUrl,
  });

  final String? token;
  final int? userId;
  final String? username;
  final ApiMode mode;
  final String baseUrl;

  bool get hasToken => token != null && token!.trim().isNotEmpty;

  ApiConfig get apiConfig => ApiConfig(mode: mode, baseUrl: baseUrl);

  SessionData copyWith({
    String? token,
    bool clearToken = false,
    int? userId,
    bool clearUserId = false,
    String? username,
    bool clearUsername = false,
    ApiMode? mode,
    String? baseUrl,
  }) {
    return SessionData(
      token: clearToken ? null : (token ?? this.token),
      userId: clearUserId ? null : (userId ?? this.userId),
      username: clearUsername ? null : (username ?? this.username),
      mode: mode ?? this.mode,
      baseUrl: baseUrl ?? this.baseUrl,
    );
  }
}

/// Abstract storage for DRF token and server settings.
abstract class SessionStorage {
  Future<SessionData> load();
  Future<void> save(SessionData data);
  Future<void> clearAuth();
}

/// Pure-Dart in-memory session storage.
class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([SessionData initial = const SessionData()])
    : _data = initial;

  SessionData _data;

  @override
  Future<SessionData> load() async => _data;

  @override
  Future<void> save(SessionData data) async {
    _data = data;
  }

  @override
  Future<void> clearAuth() async {
    _data = _data.copyWith(
      clearToken: true,
      clearUserId: true,
      clearUsername: true,
    );
  }
}
