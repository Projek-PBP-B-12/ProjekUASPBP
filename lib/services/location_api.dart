import '../domain/repositories.dart';
import '../models/saved_location.dart';
import 'api_client.dart';

class LocationApi implements LocationRepository {
  const LocationApi(this._client);

  final TitikApiClient _client;

  @override
  Future<List<MapPin>> getPins() async {
    final decoded = await _client.getJson('/api/locations/pins/');
    if (decoded is! List) {
      throw const ApiException(
        statusCode: 500,
        message: 'Data pin peta tidak bisa dibaca.',
      );
    }
    return decoded
        .whereType<Map>()
        .map((row) => MapPin.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<void> setDefault(String id) async {
    await _client.postJson('/api/locations/$id/set_default/');
  }

  @override
  Future<SavedLocation> create({
    required String areaName,
    required double latitude,
    required double longitude,
  }) async {
    final decoded = await _client.postJson(
      '/api/locations/',
      body: _locationBody(areaName, latitude, longitude),
    );
    return SavedLocation.fromJson(Map<String, dynamic>.from(decoded as Map));
  }

  @override
  Future<SavedLocation> update(
    String id, {
    required String areaName,
    required double latitude,
    required double longitude,
  }) async {
    final decoded = await _client.patchJson(
      '/api/locations/$id/',
      body: _locationBody(areaName, latitude, longitude),
    );
    return SavedLocation.fromJson(Map<String, dynamic>.from(decoded as Map));
  }

  @override
  Future<void> delete(String id) => _client.deleteJson('/api/locations/$id/');

  Map<String, dynamic> _locationBody(
    String areaName,
    double latitude,
    double longitude,
  ) => {
    'area_name': areaName.trim(),
    'latitude': latitude.toStringAsFixed(6),
    'longitude': longitude.toStringAsFixed(6),
  };
}
