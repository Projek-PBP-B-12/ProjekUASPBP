import '../models/donor_contact.dart';
import '../models/saved_location.dart';
import '../models/user_profile.dart';
import 'api_client.dart';

/// Gateway contract for TitikLapar `UserProfile` authentication & profile APIs.
abstract class UserProfileGateway {
  Future<RegisteredUser> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  });

  Future<AuthSession> login({
    required String username,
    required String password,
  });

  Future<void> logout();

  Future<UserProfile> getProfile({int? userId});

  Future<UserProfile> updateProfile({
    required String email,
    required String whatsappNumber,
    required String lineId,
    String? defaultLocationId,
    bool usePut = false,
    int? userId,
  });

  Future<void> deleteAccount({required String password, required bool confirm});

  Future<DonorContact> getDonorContact(int userId);

  Future<List<SavedLocation>> getOwnLocations();
}

/// REST API client for `userprofile/api.py` endpoints via [TitikApiClient].
class UserProfileApi implements UserProfileGateway {
  UserProfileApi(this._client);

  final TitikApiClient _client;

  Map<String, dynamic> _expectMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw const ApiException(
      statusCode: 500,
      message: 'Respons server tidak valid.',
    );
  }

  @override
  Future<RegisteredUser> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  }) async {
    final decoded = await _client.postJson(
      '/api/auth/register/',
      body: <String, dynamic>{
        'username': username,
        'email': email,
        'password1': password1,
        'password2': password2,
      },
      includeAuth: false,
    );
    return RegisteredUser.fromJson(_expectMap(decoded));
  }

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final decoded = await _client.postJson(
      '/api/auth/login/',
      body: <String, dynamic>{'username': username, 'password': password},
      includeAuth: false,
    );
    return AuthSession.fromJson(_expectMap(decoded));
  }

  @override
  Future<void> logout() async {
    await _client.postJson('/api/auth/logout/', includeAuth: true);
  }

  @override
  Future<UserProfile> getProfile({int? userId}) async {
    final decoded = await _client.getJson('/api/profile/', includeAuth: true);
    return UserProfile.fromJson(_expectMap(decoded), userId: userId);
  }

  @override
  Future<UserProfile> updateProfile({
    required String email,
    required String whatsappNumber,
    required String lineId,
    String? defaultLocationId,
    bool usePut = false,
    int? userId,
  }) async {
    final payload = <String, dynamic>{
      'email': email.trim(),
      'whatsapp_number': whatsappNumber.trim(),
      'line_id': lineId.trim(),
      'default_location': defaultLocationId != null
          ? int.tryParse(defaultLocationId)
          : null,
    };
    final decoded = usePut
        ? await _client.putJson(
            '/api/profile/',
            body: payload,
            includeAuth: true,
          )
        : await _client.patchJson(
            '/api/profile/',
            body: payload,
            includeAuth: true,
          );
    return UserProfile.fromJson(_expectMap(decoded), userId: userId);
  }

  @override
  Future<void> deleteAccount({
    required String password,
    required bool confirm,
  }) async {
    await _client.deleteJson(
      '/api/profile/',
      body: <String, dynamic>{'password': password, 'confirm': confirm},
      includeAuth: true,
    );
  }

  @override
  Future<DonorContact> getDonorContact(int userId) async {
    final decoded = await _client.getJson(
      '/api/contacts/$userId/',
      includeAuth: true,
    );
    return DonorContact.fromJson(_expectMap(decoded));
  }

  @override
  Future<List<SavedLocation>> getOwnLocations() async {
    final rows = await _client.getAllPaginated(
      '/api/locations/',
      includeAuth: true,
    );
    return rows
        .map(SavedLocation.fromJson)
        .where((loc) => loc.id.isNotEmpty)
        .toList(growable: false);
  }
}
