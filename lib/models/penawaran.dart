/// Data penawaran dari serializer SharedPost di Django.
class Penawaran {
  const Penawaran({
    required this.id,
    required this.namaMakanan,
    required this.area,
    required this.petunjuk,
    required this.kedaluwarsa,
    required this.aktif,
    this.pemilikId,
    this.namaPemilik,
    this.lokasiId,
    this.pin,
    this.pinGagal = false,
    this.dariCache = false,
  });

  final int id;
  final String namaMakanan;
  final String area;
  final String petunjuk;
  final DateTime kedaluwarsa;
  final bool aktif;
  final int? pemilikId;
  final String? namaPemilik;
  final int? lokasiId;
  final PinPenawaran? pin;
  final bool pinGagal;
  final bool dariCache;

  Penawaran salin({PinPenawaran? pin, bool? pinGagal, bool? dariCache}) =>
      Penawaran(
        id: id,
        namaMakanan: namaMakanan,
        area: area,
        petunjuk: petunjuk,
        kedaluwarsa: kedaluwarsa,
        aktif: aktif,
        pemilikId: pemilikId,
        namaPemilik: namaPemilik,
        lokasiId: lokasiId,
        pin: pin ?? this.pin,
        pinGagal: pinGagal ?? this.pinGagal,
        dariCache: dariCache ?? this.dariCache,
      );

  bool get tersedia => aktif && hariKeBatas(kedaluwarsa) >= 0;

  static int hariKeBatas(DateTime tanggal) {
    // Django menggunakan tanggal Asia/Jakarta untuk ketersediaan penawaran.
    final sekarang = DateTime.now().toUtc().add(const Duration(hours: 7));
    final hariIni = DateTime.utc(sekarang.year, sekarang.month, sekarang.day);
    final batas = DateTime.utc(tanggal.year, tanggal.month, tanggal.day);
    return batas.difference(hariIni).inDays;
  }

  factory Penawaran.fromJson(
    Map<String, dynamic> json, {
    PinPenawaran? pin,
    bool pinGagal = false,
  }) {
    final id = json['id'];
    final nama = json['food_name'];
    final area = json['area_name'];
    final petunjuk = json['description'];
    final tanggal = json['expiration_date'];
    final aktif = json['is_active'];
    final pemilik = json['owner_username'];
    final kedaluwarsa = tanggal is String ? DateTime.tryParse(tanggal) : null;

    if (id is! int ||
        id <= 0 ||
        nama is! String ||
        area is! String ||
        petunjuk is! String ||
        kedaluwarsa == null ||
        aktif is! bool) {
      throw const FormatException('Data penawaran tidak sesuai.');
    }

    return Penawaran(
      id: id,
      namaMakanan: nama,
      area: area,
      petunjuk: petunjuk,
      kedaluwarsa: kedaluwarsa,
      aktif: aktif,
      pemilikId: json['owner'] is int ? json['owner'] as int : null,
      namaPemilik: pemilik is String && pemilik.trim().isNotEmpty
          ? pemilik.trim()
          : null,
      lokasiId: json['location'] is int ? json['location'] as int : null,
      pin: pin,
      pinGagal: pinGagal,
    );
  }
}

class KontakDonor {
  const KontakDonor({required this.namaPengguna, this.whatsapp, this.line});

  final String namaPengguna;
  final String? whatsapp;
  final String? line;

  static final _nomorWhatsApp = RegExp(r'^[1-9][0-9]{7,14}$');

  Uri? get tautanWhatsApp {
    final nomor = whatsapp;
    if (nomor == null || !_nomorWhatsApp.hasMatch(nomor)) return null;
    return Uri.https('wa.me', '/$nomor');
  }

  factory KontakDonor.fromJson(Map<String, dynamic> json) {
    final namaPengguna = _isiKontak(json['username']);
    if (namaPengguna == null) {
      throw const FormatException('Nama pengguna donor tidak tersedia.');
    }
    return KontakDonor(
      namaPengguna: namaPengguna,
      whatsapp: _isiKontak(json['whatsapp_number']),
      line: _isiKontak(json['line_id']),
    );
  }

  static String? _isiKontak(Object? nilai) {
    final isi = nilai is String ? nilai.trim() : '';
    return isi.isEmpty ? null : isi;
  }
}

class PilihanPenawaran {
  const PilihanPenawaran(
    this.id,
    this.nama, {
    this.kategori,
    this.kedaluwarsa,
    this.koordinat,
  });

  final int id;
  final String nama;
  final String? kategori;
  final DateTime? kedaluwarsa;
  final ({double lintang, double bujur})? koordinat;
}

enum KategoriPenawaran {
  serealia('GRAIN', 'Roti & serealia'),
  sayuran('VEGETABLE', 'Sayuran'),
  minuman('BEVERAGE', 'Minuman'),
  buah('FRUIT', 'Buah'),
  daging('MEAT', 'Daging'),
  hasilLaut('SEAFOOD', 'Hasil laut'),
  produkSusu('DAIRY', 'Produk susu'),
  camilan('SNACK', 'Camilan'),
  lainnya('OTHER', 'Lainnya');

  const KategoriPenawaran(this.kode, this.label);

  final String kode;
  final String label;
}

enum RadiusPenawaran {
  semua(null, 'Semua area'),
  satu(1, 'Radius 1 km'),
  dua(2, 'Radius 2 km'),
  lima(5, 'Radius 5 km'),
  sepuluh(10, 'Radius 10 km');

  const RadiusPenawaran(this.batasKm, this.label);

  final int? batasKm;
  final String label;
}

enum UrutanPenawaran {
  terbaru('Terbaru'),
  terdekat('Terdekat');

  const UrutanPenawaran(this.label);

  final String label;
}

enum HasilPenawaran {
  dibuat('Penawaran diterbitkan.'),
  diubah('Perubahan penawaran disimpan.'),
  dihapus('Penawaran dihapus.'),
  diambil('Penawaran ditandai sudah diambil.');

  const HasilPenawaran(this.pesan);

  final String pesan;
}

/// Informasi tampilan opsional dari endpoint pin publik, tanpa koordinat.
class PinPenawaran {
  const PinPenawaran({this.kategori, this.foto, this.jarakKm});

  final String? kategori;
  final Uri? foto;
  final double? jarakKm;

  factory PinPenawaran.fromJson(Map<String, dynamic> json) {
    final kategori = json['category'];
    final url = json['photo_url'];
    final foto = url is String ? Uri.tryParse(url) : null;
    final jarak = json['distance_km'];
    return PinPenawaran(
      kategori: kategori is String && kategori.isNotEmpty ? kategori : null,
      foto:
          foto != null &&
              foto.hasAuthority &&
              (foto.scheme == 'https' || foto.scheme == 'http')
          ? foto
          : null,
      jarakKm: jarak is num && jarak.isFinite && jarak >= 0
          ? jarak.toDouble()
          : null,
    );
  }
}

class HalamanPenawaran {
  const HalamanPenawaran({
    required this.penawaran,
    required this.jumlah,
    required this.halamanBerikutnya,
    required this.pin,
    this.pinGagal = false,
    this.dariCache = false,
  });

  final List<Penawaran> penawaran;
  final int jumlah;
  final int? halamanBerikutnya;
  final Map<int, PinPenawaran> pin;
  final bool pinGagal;
  final bool dariCache;

  bool get jarakTersedia => pin.values.any((lokasi) => lokasi.jarakKm != null);

  HalamanPenawaran salin({
    List<Penawaran>? penawaran,
    int? jumlah,
    int? halamanBerikutnya,
    bool kosongkanBerikutnya = false,
    Map<int, PinPenawaran>? pin,
    bool? pinGagal,
    bool? dariCache,
  }) => HalamanPenawaran(
    penawaran: penawaran ?? this.penawaran,
    jumlah: jumlah ?? this.jumlah,
    halamanBerikutnya: kosongkanBerikutnya
        ? null
        : (halamanBerikutnya ?? this.halamanBerikutnya),
    pin: pin ?? this.pin,
    pinGagal: pinGagal ?? this.pinGagal,
    dariCache: dariCache ?? this.dariCache,
  );
}
