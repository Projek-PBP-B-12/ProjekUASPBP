import '../models/donor_contact.dart';
import '../models/food_item.dart';
import '../models/notification.dart';
import '../models/penawaran.dart';
import '../models/saved_location.dart';
import '../models/user_profile.dart';

abstract interface class UserProfileGateway {
  Future<RegisteredUser> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  });

  Future<AuthSession> login({
    required String username,
    required String password,
  });

  Future<void> logout();
  Future<UserProfile> getProfile({int? userId});
  Future<UserProfile> updateProfile({
    required String email,
    required String whatsappNumber,
    required String lineId,
    String? defaultLocationId,
    bool usePut = false,
    int? userId,
  });

  Future<void> deleteAccount({required String password, required bool confirm});
  Future<DonorContact> getDonorContact(int userId);
  Future<List<SavedLocation>> getOwnLocations();
}

abstract interface class FoodRepository {
  Future<List<FoodItem>> list();
  Future<FoodItem> detail(String id);
  Future<void> save(FoodItem item);
  Future<void> changeStatus(FoodItem item, FoodStatus status);
  Future<void> delete(FoodItem item);
}

abstract interface class NotificationRepository {
  Future<List<AppNotification>> getNotifications();
  Future<AppNotification> markRead(String id);
  Future<int> getUnreadCount();
  Future<int> refresh();
}

abstract interface class LocationRepository {
  Future<List<MapPin>> getPins();
  Future<void> setDefault(String id);
  Future<SavedLocation> create({
    required String areaName,
    required double latitude,
    required double longitude,
  });
  Future<SavedLocation> update(
    String id, {
    required String areaName,
    required double latitude,
    required double longitude,
  });
  Future<void> delete(String id);
}

abstract interface class GeocodingRepository {
  Future<List<GeocodingCandidate>> search(
    String query, {
    bool offlineFallback = false,
  });
}

abstract interface class SharedPostRepository {
  Future<HalamanPenawaran> daftar({
    int halaman = 1,
    String kataKunci = '',
    KategoriPenawaran? kategori,
    bool milikSaya = false,
    RadiusPenawaran radius = RadiusPenawaran.semua,
    UrutanPenawaran urutan = UrutanPenawaran.terbaru,
    Map<int, PinPenawaran>? pinSebelumnya,
    bool Function()? masihAktif,
  });

  Future<List<Penawaran>> penawaranMilikSendiri();
  Future<Penawaran> detail(int id, {PinPenawaran? pin, int? userId});
  Future<KontakDonor> kontakDonor(int pemilikId);
  Future<List<PilihanPenawaran>> pilihanMakanan();
  Future<List<PilihanPenawaran>> pilihanLokasi();
  Future<void> buat({
    required int makananId,
    required int lokasiId,
    required String petunjuk,
  });
  Future<void> ubah(int id, {required int lokasiId, required String petunjuk});
  Future<void> hapus(int id);
  Future<void> selesaikan(int id);
}
