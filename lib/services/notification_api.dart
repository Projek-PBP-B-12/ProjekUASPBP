import '../domain/repositories.dart';
import '../models/notification.dart';
import 'api_client.dart';

/// Pemanggil endpoint notifikasi (notification/api.py di website TitikLapar).
///
/// Disiapkan sekarang, dipakai setelah halaman login (modul UserProfile)
/// selesai, karena semua endpoint ini wajib login (Authorization: Token ...).
class NotificationApi implements NotificationRepository {
  NotificationApi(this._client);

  final TitikApiClient _client;

  /// GET /api/notifications/
  /// Respons berpaginasi {count, next, previous, results}; getAllPaginated
  /// mengambil semua halaman. Server sekaligus membuat pengingat yang jatuh tempo.
  @override
  Future<List<AppNotification>> getNotifications() async {
    final rows = await _client.getAllPaginated('/api/notifications/');
    return rows.map(AppNotification.fromJson).toList();
  }

  /// POST /api/notifications/{id}/read/
  /// Server mengembalikan notifikasi yang sudah is_read: true.
  @override
  Future<AppNotification> markRead(String id) async {
    final data = await _client.postJson(
      '/api/notifications/$id/read/',
    ) as Map<String, dynamic>;
    return AppNotification.fromJson(data);
  }

  /// GET /api/notifications/unread-count/  ->  {"unread_count": 2}
  @override
  Future<int> getUnreadCount() async {
    final data = await _client.getJson(
      '/api/notifications/unread-count/',
    ) as Map<String, dynamic>;
    return (data['unread_count'] as num?)?.toInt() ?? 0;
  }

  /// POST /api/notifications/refresh/  ->  {"checked": 3, "created": 1}
  /// Mengembalikan jumlah pengingat baru yang dibuat.
  @override
  Future<int> refresh() async {
    final data = await _client.postJson(
      '/api/notifications/refresh/',
    ) as Map<String, dynamic>;
    return (data['created'] as num?)?.toInt() ?? 0;
  }
}
