import '../domain/repositories.dart';
import '../models/donor_contact.dart';
import '../models/saved_location.dart';
import '../models/user_profile.dart';
import 'api_client.dart';

class _DemoAccount {
  _DemoAccount({
    required this.password,
    required this.profile,
    required this.locations,
  });

  String password;
  UserProfile profile;
  List<SavedLocation> locations;
}

/// Offline parity service mimicking Django `userprofile` serializers & API rules.
class UserProfileDemoService implements UserProfileGateway, LocationRepository {
  UserProfileDemoService() {
    _accountsByUsername['nadia'] = _DemoAccount(
      password: 'TitikLapar2026!',
      profile: const UserProfile(
        userId: 1,
        username: 'nadia',
        displayName: 'Nadia Putri',
        email: 'nadia@ui.ac.id',
        whatsappNumber: '6281234567890',
        lineId: 'nadia_pbp',
        defaultLocationId: '1',
      ),
      locations: <SavedLocation>[
        const SavedLocation(
          id: '1',
          ownerId: 1,
          areaName: 'Beji, Depok',
          latitude: -6.366000,
          longitude: 106.822000,
        ),
        const SavedLocation(
          id: '2',
          ownerId: 1,
          areaName: 'Kukusan, Depok',
          latitude: -6.360500,
          longitude: 106.815200,
        ),
      ],
    );

    _accountsByUsername['bima_kos'] = _DemoAccount(
      password: 'TitikLapar2026!',
      profile: const UserProfile(
        userId: 2,
        username: 'bima_kos',
        displayName: 'Bima',
        email: 'bima@ui.ac.id',
        whatsappNumber: '6285711112222',
        lineId: 'bima.depok',
        defaultLocationId: null,
      ),
      locations: <SavedLocation>[],
    );
  }

  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');

  final Map<String, _DemoAccount> _accountsByUsername =
      <String, _DemoAccount>{};
  int _nextUserId = 3;
  int _nextLocationId = 3;
  String? _activeUsername;

  _DemoAccount _requireActiveAccount() {
    final active = _activeUsername;
    final account = active != null ? _accountsByUsername[active] : null;
    if (account == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Kredensial autentikasi tidak diberikan.',
      );
    }
    return account;
  }

  @override
  Future<RegisteredUser> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  }) async {
    final cleanUsername = username.trim();
    final cleanEmail = email.trim();
    final fieldErrors = <String, List<String>>{};

    if (cleanUsername.isEmpty) {
      fieldErrors['username'] = <String>['Nama pengguna wajib diisi.'];
    } else if (cleanUsername.length > 150) {
      fieldErrors['username'] = <String>[
        'Nama pengguna maksimal 150 karakter.',
      ];
    } else if (!UserProfile.usernameRegex.hasMatch(cleanUsername)) {
      fieldErrors['username'] = <String>['Masukkan nama pengguna yang valid.'];
    } else if (_accountsByUsername.containsKey(cleanUsername)) {
      fieldErrors['username'] = <String>['Nama pengguna sudah digunakan.'];
    }

    if (cleanEmail.isEmpty) {
      fieldErrors['email'] = <String>['Email wajib diisi.'];
    } else if (!UserProfile.isValidEmail(cleanEmail)) {
      fieldErrors['email'] = <String>['Masukkan alamat email yang valid.'];
    }

    if (password1.isEmpty) {
      fieldErrors['password1'] = <String>['Kata sandi wajib diisi.'];
    } else if (password1.length < 8) {
      fieldErrors['password1'] = <String>[
        'Kata sandi terlalu pendek. Minimal 8 karakter.',
      ];
    } else if (_digitsOnlyRegex.hasMatch(password1)) {
      fieldErrors['password1'] = <String>[
        'Kata sandi tidak boleh hanya berisi angka.',
      ];
    }

    if (password2.isEmpty) {
      fieldErrors['password2'] = <String>['Konfirmasi kata sandi wajib diisi.'];
    } else if (password1 != password2) {
      fieldErrors['password2'] = <String>['Dua kata sandi tidak cocok.'];
    }

    if (fieldErrors.isNotEmpty) {
      throw ApiException(
        statusCode: 400,
        message: fieldErrors.values.first.first,
        fieldErrors: fieldErrors,
      );
    }

    final newId = _nextUserId++;
    _accountsByUsername[cleanUsername] = _DemoAccount(
      password: password1,
      profile: UserProfile(
        userId: newId,
        username: cleanUsername,
        displayName: cleanUsername,
        email: cleanEmail,
      ),
      locations: <SavedLocation>[],
    );
    return RegisteredUser(id: newId, username: cleanUsername);
  }

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final cleanUsername = username.trim();
    final account = _accountsByUsername[cleanUsername];
    if (account == null || account.password != password) {
      throw const ApiException(
        statusCode: 401,
        message: 'Nama pengguna atau kata sandi tidak sesuai.',
      );
    }
    _activeUsername = cleanUsername;
    return AuthSession(
      token: 'demo-token-$cleanUsername',
      userId: account.profile.userId,
      username: cleanUsername,
    );
  }

  @override
  Future<void> logout() async {
    _requireActiveAccount();
    _activeUsername = null;
  }

  @override
  Future<UserProfile> getProfile({int? userId}) async {
    final account = _requireActiveAccount();
    return account.profile;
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
    final account = _requireActiveAccount();
    final cleanEmail = email.trim();
    final cleanWa = whatsappNumber.trim();
    final cleanLine = lineId.trim();
    final fieldErrors = <String, List<String>>{};

    if (!UserProfile.isValidEmail(cleanEmail)) {
      fieldErrors['email'] = <String>['Masukkan alamat email yang valid.'];
    }
    if (!UserProfile.isValidWhatsapp(cleanWa)) {
      fieldErrors['whatsapp_number'] = <String>[
        'Gunakan 8–15 digit angka tanpa + atau spasi (cth. 6281234567890).',
      ];
    }
    if (cleanLine.length > 100) {
      fieldErrors['line_id'] = <String>['ID Line maksimal 100 karakter.'];
    }
    if (defaultLocationId != null &&
        !account.locations.any((loc) => loc.id == defaultLocationId)) {
      fieldErrors['default_location'] = <String>[
        'Lokasi bawaan tidak ditemukan untuk akun ini.',
      ];
    }

    if (fieldErrors.isNotEmpty) {
      throw ApiException(
        statusCode: 400,
        message: fieldErrors.values.first.first,
        fieldErrors: fieldErrors,
      );
    }

    account.profile = account.profile.copyWith(
      email: cleanEmail,
      whatsappNumber: cleanWa,
      lineId: cleanLine,
      defaultLocationId: defaultLocationId,
      clearDefaultLocation: defaultLocationId == null,
    );
    return account.profile;
  }

  @override
  Future<void> deleteAccount({
    required String password,
    required bool confirm,
  }) async {
    final account = _requireActiveAccount();
    if (!confirm) {
      throw const ApiException(
        statusCode: 400,
        message: 'Konfirmasi penghapusan diperlukan.',
        fieldErrors: <String, List<String>>{
          'confirm': <String>['Konfirmasi penghapusan diperlukan.'],
        },
      );
    }
    if (account.password != password) {
      throw const ApiException(
        statusCode: 400,
        message: 'Kata sandi tidak sesuai.',
        fieldErrors: <String, List<String>>{
          'password': <String>['Kata sandi tidak sesuai.'],
        },
      );
    }
    _accountsByUsername.remove(account.profile.username);
    _activeUsername = null;
  }

  @override
  Future<DonorContact> getDonorContact(int userId) async {
    _requireActiveAccount();
    for (final account in _accountsByUsername.values) {
      if (account.profile.userId == userId) {
        return DonorContact(
          username: account.profile.username,
          whatsappNumber: account.profile.whatsappNumber,
          lineId: account.profile.lineId,
        );
      }
    }
    throw const ApiException(
      statusCode: 404,
      message: 'Data tidak ditemukan atau tidak tersedia.',
    );
  }

  @override
  Future<List<SavedLocation>> getOwnLocations() async {
    final account = _requireActiveAccount();
    return List<SavedLocation>.unmodifiable(account.locations);
  }

  @override
  Future<List<MapPin>> getPins() async => const [];

  @override
  Future<SavedLocation> create({
    required String areaName,
    required double latitude,
    required double longitude,
    bool makeDefault = false,
  }) async {
    final account = _requireActiveAccount();
    final created = SavedLocation(
      id: '${_nextLocationId++}',
      ownerId: account.profile.userId,
      areaName: areaName.trim(),
      latitude: latitude,
      longitude: longitude,
    );
    account.locations.add(created);
    if (makeDefault) {
      account.profile = account.profile.copyWith(defaultLocationId: created.id);
    }
    return created;
  }

  @override
  Future<SavedLocation> update(
    String id, {
    required String areaName,
    required double latitude,
    required double longitude,
    bool makeDefault = false,
  }) async {
    final account = _requireActiveAccount();
    final index = account.locations.indexWhere((loc) => loc.id == id);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        message: 'Lokasi tidak ditemukan.',
      );
    }
    final updated = account.locations[index].copyWith(
      areaName: areaName.trim(),
      latitude: latitude,
      longitude: longitude,
    );
    account.locations[index] = updated;
    if (makeDefault) {
      account.profile = account.profile.copyWith(defaultLocationId: id);
    }
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    final account = _requireActiveAccount();
    final before = account.locations.length;
    account.locations.removeWhere((loc) => loc.id == id);
    if (account.locations.length == before) {
      throw const ApiException(
        statusCode: 404,
        message: 'Lokasi tidak ditemukan.',
      );
    }
    if (account.profile.defaultLocationId == id) {
      account.profile = account.profile.copyWith(clearDefaultLocation: true);
    }
  }

  @override
  Future<void> setDefault(String locationId) async {
    final account = _requireActiveAccount();
    if (!account.locations.any((loc) => loc.id == locationId)) {
      throw const ApiException(
        statusCode: 404,
        message: 'Lokasi tidak ditemukan.',
      );
    }
    account.profile = account.profile.copyWith(defaultLocationId: locationId);
  }
}
