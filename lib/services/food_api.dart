import '../models/food_item.dart';
import 'api_client.dart';

class FoodApi {
  const FoodApi(this._client);

  final TitikApiClient _client;

  Future<List<FoodItem>> list() async {
    final rows = await _client.getAllPaginated('/api/foods/');
    return rows.map(FoodItem.fromJson).toList();
  }

  Future<FoodItem> detail(String id) async {
    final data = await _client.getJson('/api/foods/$id/');
    return FoodItem.fromJson(data as Map<String, dynamic>);
  }

  Future<void> save(FoodItem item) async {
    if (item.id.isEmpty) {
      await _client.postJson('/api/foods/', body: item.toCreateJson());
    } else {
      await _client.patchJson(
        '/api/foods/${item.id}/',
        body: item.toCreateJson(),
      );
    }
  }

  Future<void> changeStatus(FoodItem item, FoodStatus status) async {
    await _client.postJson(
      '/api/foods/${item.id}/status/',
      body: {'status': status.apiCode},
    );
  }

  Future<void> delete(FoodItem item) =>
      _client.deleteJson('/api/foods/${item.id}/');
}
