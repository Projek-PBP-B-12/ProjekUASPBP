import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/saved_location.dart';

/// Exception thrown by [NominatimService] on validation, throttling, or network issues.
class GeocodingException implements Exception {
  const GeocodingException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _CachedGeocodeEntry {
  const _CachedGeocodeEntry({required this.results, required this.expiresAt});

  final List<GeocodingCandidate> results;
  final DateTime expiresAt;
}

/// Indonesia-scoped OpenStreetMap Nominatim geocoding service matching
/// `Location/services.py` (min 3 chars, 1s rate guard, 24h cache, exact AREA_KEYS).
class NominatimService {
  NominatimService({http.Client? client, DateTime Function()? nowProvider})
    : _client = client ?? http.Client(),
      _nowProvider = nowProvider ?? DateTime.now;

  static const String nominatimEndpoint =
      'https://nominatim.openstreetmap.org/search';
  static const String userAgent =
      'TitikLapar/1.0 (Flutter Mobile; https://github.com/Projek-PBP-B-12/ProjekUTSPBP)';
  static const Duration cacheDuration = Duration(hours: 24);
  static const Duration minRequestInterval = Duration(seconds: 1);

  static final _baseUri = Uri.parse(nominatimEndpoint);
  static final _whitespaceRe = RegExp(r'\s+');

  static const _unavailableError = GeocodingException(
    'Layanan pencarian lokasi sedang tidak tersedia.',
  );
  static const _invalidResponseError = GeocodingException(
    'Hasil pencarian lokasi tidak valid. Coba lagi nanti.',
  );

  /// Exact priority list from `Location/services.py:AREA_KEYS`.
  static const List<String> areaKeys = [
    'suburb',
    'village',
    'neighbourhood',
    'city_district',
    'city',
    'county',
    'state',
  ];

  static const List<GeocodingCandidate> _offlineDepokCatalog = [
    GeocodingCandidate(
      areaName: 'Beji',
      displayName: 'Beji, Kota Depok, Jawa Barat, Indonesia',
      latitude: -6.361234,
      longitude: 106.821234,
    ),
    GeocodingCandidate(
      areaName: 'Kukusan',
      displayName: 'Kukusan, Beji, Kota Depok, Jawa Barat, Indonesia',
      latitude: -6.367410,
      longitude: 106.814220,
    ),
    GeocodingCandidate(
      areaName: 'Pondok Cina',
      displayName: 'Pondok Cina, Beji, Kota Depok, Jawa Barat, Indonesia',
      latitude: -6.364910,
      longitude: 106.832110,
    ),
    GeocodingCandidate(
      areaName: 'Universitas Indonesia',
      displayName:
          'Kampus Universitas Indonesia, Pondok Cina, Beji, Depok, Jawa Barat',
      latitude: -6.360560,
      longitude: 106.827220,
    ),
    GeocodingCandidate(
      areaName: 'Margonda',
      displayName: 'Jalan Margonda Raya, Kemiri Muka, Beji, Depok, Jawa Barat',
      latitude: -6.372890,
      longitude: 106.833050,
    ),
    GeocodingCandidate(
      areaName: 'Kemiri Muka',
      displayName: 'Kemiri Muka, Beji, Kota Depok, Jawa Barat, Indonesia',
      latitude: -6.379120,
      longitude: 106.831800,
    ),
    GeocodingCandidate(
      areaName: 'Tanah Baru',
      displayName: 'Tanah Baru, Beji, Kota Depok, Jawa Barat, Indonesia',
      latitude: -6.377400,
      longitude: 106.809100,
    ),
  ];

  final http.Client _client;
  final DateTime Function() _nowProvider;
  final Map<String, _CachedGeocodeEntry> _cache = {};
  DateTime? _lastRequestAt;

  /// Picks the most specific area name from Nominatim's `address` object.
  static String pickAreaName(Map<String, dynamic> address, String fallback) {
    for (final key in areaKeys) {
      final value = address[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return fallback;
  }

  List<GeocodingCandidate> _matchOfflineCatalog(String lowerQuery) {
    final matches = _offlineDepokCatalog
        .where(
          (item) =>
              item.areaName.toLowerCase().contains(lowerQuery) ||
              item.displayName.toLowerCase().contains(lowerQuery),
        )
        .toList(growable: false);
    if (matches.isNotEmpty) return matches;
    if (lowerQuery.contains('depok') || lowerQuery.contains('jawa barat')) {
      return _offlineDepokCatalog.take(5).toList(growable: false);
    }
    return const [];
  }

  GeocodingCandidate _parseCandidate(dynamic raw) {
    if (raw is! Map) throw _invalidResponseError;

    final lat = double.tryParse(raw['lat']?.toString() ?? '');
    final lon = double.tryParse(raw['lon']?.toString() ?? '');
    final displayName = raw['display_name']?.toString();
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180 ||
        displayName == null ||
        displayName.isEmpty) {
      throw _invalidResponseError;
    }

    final rawAddress = raw['address'];
    final addressMap = rawAddress is Map
        ? Map<String, dynamic>.from(rawAddress)
        : const <String, dynamic>{};
    final name = raw['name']?.toString().trim();
    final fallback = (name != null && name.isNotEmpty) ? name : displayName;
    var areaName = pickAreaName(addressMap, fallback);
    if (areaName.length > 100) areaName = areaName.substring(0, 100);

    return GeocodingCandidate(
      areaName: areaName,
      displayName: displayName,
      latitude: double.parse(lat.toStringAsFixed(6)),
      longitude: double.parse(lon.toStringAsFixed(6)),
    );
  }

  /// Searches Indonesian addresses via Nominatim, or offline Depok catalog in demo mode.
  Future<List<GeocodingCandidate>> search(
    String query, {
    bool offlineFallback = false,
  }) async {
    final normalized = query.trim().replaceAll(_whitespaceRe, ' ');
    if (normalized.length < 3) {
      throw const GeocodingException('Kata kunci minimal 3 karakter.');
    }

    final now = _nowProvider();
    final cacheKey = normalized.toLowerCase();
    final cached = _cache[cacheKey];
    if (cached != null && cached.expiresAt.isAfter(now)) {
      return cached.results;
    }

    if (offlineFallback) {
      final results = _matchOfflineCatalog(cacheKey);
      _cache[cacheKey] = _CachedGeocodeEntry(
        results: results,
        expiresAt: now.add(cacheDuration),
      );
      return results;
    }

    if (_lastRequestAt != null &&
        now.difference(_lastRequestAt!) < minRequestInterval) {
      throw const GeocodingException(
        'Tunggu sebentar sebelum mencari lokasi lagi.',
      );
    }
    _lastRequestAt = now;

    final uri = _baseUri.replace(
      queryParameters: {
        'q': normalized,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '5',
        'countrycodes': 'id',
        'accept-language': 'id',
      },
    );

    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _unavailableError;
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) throw _invalidResponseError;

      final results = List<GeocodingCandidate>.unmodifiable(
        decoded.map(_parseCandidate),
      );
      _cache[cacheKey] = _CachedGeocodeEntry(
        results: results,
        expiresAt: now.add(cacheDuration),
      );
      return results;
    } on GeocodingException {
      rethrow;
    } on FormatException {
      throw _invalidResponseError;
    } catch (e) {
      if (e is TimeoutException ||
          e is SocketException ||
          e is http.ClientException) {
        throw _unavailableError;
      }
      rethrow;
    }
  }
}
