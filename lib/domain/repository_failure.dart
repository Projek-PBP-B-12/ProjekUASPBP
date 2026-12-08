/// Structured failure for validation, authentication, conflict, or networking.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.message,
    this.fieldErrors = const <String, List<String>>{},
    this.retryAfterSeconds,
    this.code,
  });

  final int statusCode;
  final String message;
  final Map<String, List<String>> fieldErrors;
  final int? retryAfterSeconds;
  final String? code;

  bool get isUnauthorized => statusCode == 401;
  bool get isConflict => statusCode == 409;
  bool get isRateLimited => statusCode == 429;
  bool get isNetworkError => statusCode == 0;

  @override
  String toString() => message;
}

class SharedPostException implements Exception {
  const SharedPostException(
    this.pesan, {
    this.kesalahanKolom = const {},
    this.tidakDitemukan = false,
    this.gangguanJaringan = false,
  });

  final String pesan;
  final Map<String, String> kesalahanKolom;
  final bool tidakDitemukan;
  final bool gangguanJaringan;
}

class GeocodingException implements Exception {
  const GeocodingException(this.message);

  final String message;

  @override
  String toString() => message;
}
