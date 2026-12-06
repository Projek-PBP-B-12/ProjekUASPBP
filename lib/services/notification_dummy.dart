import '../models/notification.dart';

/// Data contoh SEMENTARA sampai halaman login (modul UserProfile) selesai.
///
/// Bentuk JSON-nya disamakan persis dengan respons `GET /api/notifications/`
/// (field dari NotificationSerializer), supaya `AppNotification.fromJson`
const List<Map<String, dynamic>> _contohJson = [
  {
    'id': 5,
    'food_item': 12,
    'title': 'Pengingat Hari H: Susu UHT',
    'message':
        'Susu UHT diperkirakan kedaluwarsa hari ini, pada 06/12/2026. '
        'Segera konsumsi atau bagikan makanan ini jika masih layak.',
    'is_read': false,
    'created_at': '2026-12-06T07:00:00+07:00',
    'reminder_days': 0,
    'expiry_date': '2026-12-06',
    'email_status': 'SENT',
    'email_sent_at': '2026-12-06T07:00:05+07:00',
  },
  {
    'id': 4,
    'food_item': 9,
    'title': 'Pengingat H-1: Roti Tawar',
    'message':
        'Roti Tawar diperkirakan kedaluwarsa 1 hari lagi, pada 07/12/2026. '
        'Periksa kondisi makanan dan tentukan langkah berikutnya.',
    'is_read': false,
    'created_at': '2026-12-06T06:30:00+07:00',
    'reminder_days': 1,
    'expiry_date': '2026-12-07',
    'email_status': 'PENDING',
    'email_sent_at': null,
  },
  {
    'id': 3,
    'food_item': 7,
    'title': 'Pengingat H-3: Telur Ayam',
    'message':
        'Telur Ayam diperkirakan kedaluwarsa 3 hari lagi, pada 09/12/2026. '
        'Periksa kondisi makanan dan tentukan langkah berikutnya.',
    'is_read': true,
    'created_at': '2026-12-06T06:00:00+07:00',
    'reminder_days': 3,
    'expiry_date': '2026-12-09',
    'email_status': 'SKIPPED',
    'email_sent_at': null,
  },
  {
    'id': 1,
    'food_item': null, // makanan sudah dihapus -> SET_NULL di Django
    'title': 'Pengingat H-7: Keju Cheddar',
    'message':
        'Keju Cheddar diperkirakan kedaluwarsa 7 hari lagi, pada 12/12/2026. '
        'Periksa kondisi makanan dan tentukan langkah berikutnya.',
    'is_read': true,
    'created_at': '2026-12-05T08:15:00+07:00',
    'reminder_days': 7,
    'expiry_date': '2026-12-12',
    'email_status': 'FAILED',
    'email_sent_at': null,
  },
];

/// Meniru pemanggilan API: menunggu sebentar, lalu mengembalikan daftar notifikasi.
Future<List<AppNotification>> ambilNotifikasiContoh() async {
  await Future.delayed(
    const Duration(milliseconds: 800),
  ); // supaya loading terlihat
  return _contohJson.map(AppNotification.fromJson).toList();
}
