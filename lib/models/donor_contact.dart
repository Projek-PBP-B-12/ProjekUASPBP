import 'user_profile.dart';

/// Public donor contact returned by `GET /api/contacts/<user_id>/`.
///
/// Deliberately omits private email and exact coordinates.
class DonorContact {
  const DonorContact({
    required this.username,
    this.whatsappNumber = '',
    this.lineId = '',
  });

  final String username;
  final String whatsappNumber;
  final String lineId;

  String? get whatsappUrl {
    final cleaned = whatsappNumber.trim();
    if (cleaned.isEmpty || !UserProfile.whatsappRegex.hasMatch(cleaned)) {
      return null;
    }
    return 'https://wa.me/$cleaned';
  }

  Uri? get whatsappUri {
    final url = whatsappUrl;
    return url != null ? Uri.parse(url) : null;
  }

  bool get hasAnyContact =>
      whatsappNumber.trim().isNotEmpty || lineId.trim().isNotEmpty;

  factory DonorContact.fromJson(Map<String, dynamic> json) {
    return DonorContact(
      username: json['username']?.toString() ?? '',
      whatsappNumber: json['whatsapp_number']?.toString() ?? '',
      lineId: json['line_id']?.toString() ?? '',
    );
  }
}
