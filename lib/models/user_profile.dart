// Models for TitikLapar UserProfile authentication and profile management.

/// Registered account payload returned by `POST /api/auth/register/`.
class RegisteredUser {
  const RegisteredUser({required this.id, required this.username});

  final int id;
  final String username;

  factory RegisteredUser.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : (rawId is num ? rawId.toInt() : int.tryParse('${rawId ?? ''}') ?? 0);
    return RegisteredUser(
      id: parsedId,
      username: json['username']?.toString() ?? '',
    );
  }
}

/// Authenticated DRF token session returned by `POST /api/auth/login/`.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.userId,
    required this.username,
  });

  final String token;
  final int userId;
  final String username;

  bool get hasToken => token.trim().isNotEmpty;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final rawUserId = json['user_id'];
    final parsedUserId = rawUserId is int
        ? rawUserId
        : (rawUserId is num
              ? rawUserId.toInt()
              : int.tryParse('${rawUserId ?? ''}') ?? 0);
    return AuthSession(
      token: json['token']?.toString() ?? '',
      userId: parsedUserId,
      username: json['username']?.toString() ?? '',
    );
  }
}

/// Lightweight saved-location option returned by `GET /api/locations/`.
class ProfileLocationOption {
  const ProfileLocationOption({required this.id, required this.areaName});

  final int id;
  final String areaName;

  factory ProfileLocationOption.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : (rawId is num ? rawId.toInt() : int.tryParse('${rawId ?? ''}') ?? 0);
    return ProfileLocationOption(
      id: parsedId,
      areaName: json['area_name']?.toString() ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ProfileLocationOption &&
            other.id == id &&
            other.areaName == areaName);
  }

  @override
  int get hashCode => Object.hash(id, areaName);
}

/// User profile and neighborhood contact preferences aligned with `ProfileSerializer`.
class UserProfile {
  const UserProfile({
    this.userId = 0,
    this.username = '',
    this.displayName = '',
    this.email = '',
    this.whatsappNumber = '',
    this.lineId = '',
    this.defaultLocationId,
    this.expiryRemindersEnabled = true,
  });

  static final RegExp usernameRegex = RegExp(r'^[a-zA-Z0-9@.+\-_]+$');

  /// Regex matching `userprofile/models.py`: `\A[1-9][0-9]{7,14}\Z`.
  static final RegExp whatsappRegex = RegExp(r'^[1-9][0-9]{7,14}$');
  static final RegExp emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final int userId;
  final String username;
  final String displayName;
  final String email;
  final String whatsappNumber;
  final String lineId;
  final String? defaultLocationId;
  final bool expiryRemindersEnabled;

  int? get defaultLocationIdInt =>
      defaultLocationId != null ? int.tryParse(defaultLocationId!) : null;

  String get effectiveDisplayName =>
      displayName.trim().isNotEmpty ? displayName.trim() : username;

  String get contactLabel {
    final hasWa = whatsappNumber.trim().isNotEmpty;
    final hasLine = lineId.trim().isNotEmpty;
    if (hasWa && hasLine) return 'WhatsApp & Line';
    if (hasWa) return 'WhatsApp';
    if (hasLine) return 'Line';
    return 'Belum diatur';
  }

  bool get hasValidEmail => isValidEmail(email);

  String? get whatsappLink {
    final cleaned = whatsappNumber.trim();
    if (cleaned.isEmpty || !whatsappRegex.hasMatch(cleaned)) return null;
    return 'https://wa.me/$cleaned';
  }

  String get initials {
    final source = effectiveDisplayName;
    final clean = source.replaceFirst('@', '').trim();
    if (clean.isEmpty) return 'TL';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'TL';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  static bool isValidWhatsapp(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty || whatsappRegex.hasMatch(trimmed);
  }

  static bool isValidEmail(String value) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty &&
        trimmed.length <= 254 &&
        emailRegex.hasMatch(trimmed);
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    int? userId,
    bool expiryRemindersEnabled = true,
  }) {
    final rawDefaultLoc = json['default_location'];
    String? parsedDefaultLoc;
    if (rawDefaultLoc != null) {
      if (rawDefaultLoc is num) {
        parsedDefaultLoc = rawDefaultLoc.toInt().toString();
      } else {
        final text = rawDefaultLoc.toString().trim();
        if (text.isNotEmpty) {
          parsedDefaultLoc = text;
        }
      }
    }

    final rawUserId = json['user_id'];
    final parsedUserId =
        userId ??
        (rawUserId is int
            ? rawUserId
            : (rawUserId is num
                  ? rawUserId.toInt()
                  : int.tryParse('${rawUserId ?? ''}') ?? 0));

    return UserProfile(
      userId: parsedUserId,
      username: json['username']?.toString() ?? '',
      displayName: json['display_name']?.toString().trim() ?? '',
      email: json['email']?.toString() ?? '',
      whatsappNumber: json['whatsapp_number']?.toString() ?? '',
      lineId: json['line_id']?.toString() ?? '',
      defaultLocationId: parsedDefaultLoc,
      expiryRemindersEnabled: expiryRemindersEnabled,
    );
  }

  Map<String, dynamic> toPatchJson() {
    return <String, dynamic>{
      'email': email.trim(),
      'whatsapp_number': whatsappNumber.trim(),
      'line_id': lineId.trim(),
      'default_location': defaultLocationIdInt,
    };
  }

  UserProfile copyWith({
    int? userId,
    String? username,
    String? displayName,
    String? email,
    String? whatsappNumber,
    String? lineId,
    String? defaultLocationId,
    bool clearDefaultLocation = false,
    bool? expiryRemindersEnabled,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      lineId: lineId ?? this.lineId,
      defaultLocationId: clearDefaultLocation
          ? null
          : (defaultLocationId ?? this.defaultLocationId),
      expiryRemindersEnabled:
          expiryRemindersEnabled ?? this.expiryRemindersEnabled,
    );
  }
}
