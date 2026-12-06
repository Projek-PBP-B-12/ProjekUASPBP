import 'food_item.dart'; // parseDateTime & parseDateOnly ambil dari food item

// penyesuaian dengan yang ada di website kemarin
enum EmailStatus {
  skipped('SKIPPED', 'Tidak dikirim'),
  pending('PENDING', 'Menunggu'),
  sending('SENDING', 'Sedang diproses'),
  sent('SENT', 'Diterima layanan email'),
  failed('FAILED', 'Gagal');

  const EmailStatus(this.apiCode, this.label);
  final String apiCode; // nilai yang disimpan di database / dikirim API
  final String label; // teks yang ditampilkan ke pengguna

  static EmailStatus fromApiCode(String? code) {
    return switch (code) {
      'PENDING' => EmailStatus.pending,
      'SENDING' => EmailStatus.sending,
      'SENT' => EmailStatus.sent,
      'FAILED' => EmailStatus.failed,
      _ => EmailStatus.skipped, // default di Django juga SKIPPED
    };
  }
}

/// isi dari card tiap pengingat (menyesuaikan yang ada di website)
class AppNotification {
  const AppNotification({
    /// required menandakan ini wajib diisi ketika suatu object ini dibuat
    required this.id,
    this.foodItemId,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.reminderDays,
    this.expiryDate,
    this.emailStatus = EmailStatus.skipped,
  });

  final String id;
  final String? foodItemId; // null jika makanan dihapus (on_delete=SET_NULL)
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final int? reminderDays; // 7, 3, 1, hari H atau null
  final DateTime? expiryDate;
  final EmailStatus emailStatus;

  /// "Pengingat makanan · H-3" atau "Pengingat makanan · Hari H"
  String get categoryLabel => switch (reminderDays) {
    null => 'Pengingat makanan',
    0 => 'Pengingat makanan · Hari H',
    final hari => 'Pengingat makanan · H-$hari',
  };

  /// Nama makanan diambil dari judul, karena API hanya mengirim ID makanan.
  /// Contoh: "Pengingat H-3: Susu UHT"  ->  "Susu UHT"
  String get foodName {
    final index = title.indexOf(': ');
    return index == -1 ? title : title.substring(index + 2);
  }

  /// ubah ke bentuk "Perkiraan kedaluwarsa: 09/12/2026"  (filter |date:"d/m/Y")
  String? get expiryLabel => expiryDate == null
      ? null
      : 'Perkiraan kedaluwarsa: ${_tanggal(expiryDate!)}';

  /// ubah ke bentuk "06/12/2026, 08.00"  (filter |date:"d/m/Y, H.i")
  String get timeLabel {
    final waktu = createdAt.toLocal(); // ubah waktu server ke jam HP
    final jam = waktu.hour.toString().padLeft(2, '0');
    final menit = waktu.minute.toString().padLeft(2, '0');
    return '${_tanggal(waktu)}, $jam.$menit';
  }

  static String _tanggal(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  ///dari json ke bentuk object

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'].toString(),
      foodItemId: json['food_item']?.toString(),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      isRead: json['is_read'] as bool? ?? false,
      createdAt: parseDateTime(json['created_at']),
      reminderDays: (json['reminder_days'] as num?)?.toInt(),
      expiryDate: json['expiry_date'] == null
          ? null
          : parseDateOnly(json['expiry_date']),
      emailStatus: EmailStatus.fromApiCode(json['email_status']?.toString()),
    );
  }

  /// Membuat salinan dengan sebagian nilai diganti.
  /// Dibutuhkan karena semua field `final` (tidak bisa diubah langsung).
  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      foodItemId: foodItemId,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      reminderDays: reminderDays,
      expiryDate: expiryDate,
      emailStatus: emailStatus,
    );
  }
}
