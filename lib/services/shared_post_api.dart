import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/repositories.dart';
import '../domain/repository_failure.dart';
import '../models/penawaran.dart';
import '../models/saved_location.dart';
import 'api_config.dart';

export '../domain/repository_failure.dart' show SharedPostException;

/// Pemanggil menyediakan token dari sesi aplikasi.
class SharedPostApi implements SharedPostRepository {
  SharedPostApi({
    Uri? baseUrl,
    Uri Function()? baseUrlProvider,
    this.readToken,
    this.readDefaultLocation,
    this._client,
  }) : _baseUrlProvider =
           baseUrlProvider ?? (() => baseUrl ?? Uri.parse(ApiConfig.pwsUrl));

  final Uri Function() _baseUrlProvider;
  final FutureOr<String?> Function()? readToken;
  final SavedLocation? Function()? readDefaultLocation;
  final http.Client? _client;
  final _cacheDaftar = <String, HalamanPenawaran>{};
  final _cacheDetail = <int, Penawaran>{};
  String? _tokenCache;

  void _sinkronkanTokenCache(String? token) {
    if (_tokenCache == token) return;
    _tokenCache = token;
    _cacheDaftar.clear();
    _cacheDetail.clear();
  }

  void _bersihkanCache() {
    _cacheDaftar.clear();
    _cacheDetail.clear();
  }

  String _kunciDaftar({
    required String pencarian,
    required KategoriPenawaran? kategori,
    required bool milikSaya,
    required RadiusPenawaran radius,
    required UrutanPenawaran urutan,
  }) =>
      '${pencarian.toLowerCase()}|${kategori?.kode ?? ''}|$milikSaya|${radius.name}|${urutan.name}';

  @override
  Future<HalamanPenawaran> daftar({
    int halaman = 1,
    String kataKunci = '',
    KategoriPenawaran? kategori,
    bool milikSaya = false,
    RadiusPenawaran radius = RadiusPenawaran.semua,
    UrutanPenawaran urutan = UrutanPenawaran.terbaru,
    Map<int, PinPenawaran>? pinSebelumnya,
    bool Function()? masihAktif,
  }) async {
    final token = (await readToken?.call())?.trim();
    _sinkronkanTokenCache(token);
    final pencarian = String.fromCharCodes(kataKunci.trim().runes.take(150));
    final kunciCache = _kunciDaftar(
      pencarian: pencarian,
      kategori: kategori,
      milikSaya: milikSaya,
      radius: radius,
      urutan: urutan,
    );
    final filter = {
      if (pencarian.isNotEmpty) 'search': _pencarianLiteral(pencarian),
      if (kategori != null) 'category': kategori.kode,
      if (milikSaya) 'mine': '1',
    };
    final ({List<Object?> item, int jumlah, int? berikutnya}) pertama;
    try {
      pertama = await _halamanDaftar(halaman, filter);
    } on SharedPostException catch (error) {
      if (halaman == 1 && error.gangguanJaringan) {
        final tersimpan = _cacheDaftar[kunciCache];
        if (tersimpan != null) {
          return tersimpan.salin(dariCache: true, kosongkanBerikutnya: true);
        }
      }
      rethrow;
    }
    final dataPin = pinSebelumnya == null
        ? await _pinOpsional()
        : (pin: pinSebelumnya, gagal: false);
    final pin = dataPin.pin;
    final batasKm = radius.batasKm;
    final urutJarak = urutan == UrutanPenawaran.terdekat;
    final daftar = _lengkapiPenawaran(pertama.item, pin).toList();

    if ((batasKm == null && !urutJarak) ||
        !pin.values.any((lokasi) => lokasi.jarakKm != null)) {
      final hasil = HalamanPenawaran(
        penawaran: daftar,
        jumlah: pertama.jumlah,
        halamanBerikutnya: pertama.berikutnya,
        pin: pin,
        pinGagal: dataPin.gagal,
      );
      if (halaman == 1) _cacheDaftar[kunciCache] = hasil;
      return hasil;
    }

    // Halaman dari Django masih diurutkan berdasarkan tanggal, jadi radius
    // dan urutan jarak harus diterapkan setelah seluruh hasil diambil.
    final unik = {for (final penawaran in daftar) penawaran.id: penawaran};
    var berikutnya = pertama.berikutnya;
    while (berikutnya != null && (masihAktif?.call() ?? true)) {
      final lanjutan = await _halamanDaftar(berikutnya, filter);
      for (final penawaran in _lengkapiPenawaran(lanjutan.item, pin)) {
        unik[penawaran.id] = penawaran;
      }
      berikutnya = lanjutan.berikutnya;
    }

    final dalamRadius = batasKm == null
        ? unik.values
        : unik.values.where((penawaran) {
            final jarak = penawaran.pin?.jarakKm;
            return jarak != null && jarak <= batasKm;
          });
    final hasil = dalamRadius.indexed.toList();
    if (urutJarak) {
      hasil.sort((a, b) {
        final jarakA = a.$2.pin?.jarakKm ?? double.infinity;
        final jarakB = b.$2.pin?.jarakKm ?? double.infinity;
        final perbandingan = jarakA.compareTo(jarakB);
        return perbandingan == 0 ? a.$1.compareTo(b.$1) : perbandingan;
      });
    }
    final halamanHasil = HalamanPenawaran(
      penawaran: hasil.map((pasangan) => pasangan.$2).toList(),
      jumlah: hasil.length,
      halamanBerikutnya: null,
      pin: pin,
      pinGagal: dataPin.gagal,
    );
    if (halaman == 1) _cacheDaftar[kunciCache] = halamanHasil;
    return halamanHasil;
  }

  // DRF memecah spasi dan koma, sedangkan papan Django mencari satu frasa.
  String _pencarianLiteral(String teks) {
    if (!RegExp(r'''[\s,'"\\]''').hasMatch(teks)) return teks;
    final literal = teks.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    return '"$literal"';
  }

  Future<({List<Object?> item, int jumlah, int? berikutnya})> _halamanDaftar(
    int halaman,
    Map<String, String> filter,
  ) async {
    final data = await _request(
      '/api/posts/',
      query: {'page': '$halaman', ...filter},
    );
    if (data is! Map<String, dynamic>) {
      throw const SharedPostException('Daftar penawaran tidak bisa dibaca.');
    }
    final item = data['results'];
    final jumlah = data['count'];
    if (item is! List<Object?> || jumlah is! int) {
      throw const SharedPostException('Daftar penawaran tidak bisa dibaca.');
    }
    return (
      item: item,
      jumlah: jumlah,
      berikutnya: _halamanBerikutnya(data['next'], halaman),
    );
  }

  Iterable<Penawaran> _lengkapiPenawaran(
    List<Object?> hasil,
    Map<int, PinPenawaran> pin,
  ) sync* {
    for (final item in hasil) {
      final id = item is Map<String, dynamic> ? item['id'] : null;
      yield _parsePenawaran(item, pin[id]);
    }
  }

  @override
  Future<List<Penawaran>> penawaranMilikSendiri() async {
    final hasil = <Penawaran>[];
    int? halaman = 1;
    while (halaman != null) {
      final data = await _halamanDaftar(halaman, const {'mine': '1'});
      hasil.addAll(_lengkapiPenawaran(data.item, const {}));
      halaman = data.berikutnya;
    }
    return hasil;
  }

  @override
  Future<Penawaran> detail(int id, {PinPenawaran? pin, int? userId}) async {
    final token = (await readToken?.call())?.trim();
    _sinkronkanTokenCache(token);
    final Object? data;
    try {
      data = await _request('/api/posts/$id/');
    } on SharedPostException catch (error) {
      if (error.gangguanJaringan) {
        final tersimpan = _cacheDetail[id];
        if (tersimpan != null) return tersimpan.salin(dariCache: true);
      }
      rethrow;
    }
    final penawaran = _parsePenawaran(data, pin);
    var pinGagal = false;
    if (pin == null && penawaran.tersedia) {
      final dataPin = await _pinOpsional();
      pin = dataPin.pin[id];
      pinGagal = dataPin.gagal;
    }
    if (data case {'food_item': final int makananId}
        when pin == null &&
            userId != null &&
            penawaran.pemilikId == userId &&
            makananId > 0) {
      try {
        final makanan = await _request('/api/foods/$makananId/');
        if (makanan is Map<String, dynamic>) {
          pin = PinPenawaran.fromJson({
            'category': makanan['category'],
            'photo_url': makanan['image_url'],
          });
          pinGagal = false;
        }
      } on SharedPostException {
        pinGagal = true;
      }
    }
    final hasil = _parsePenawaran(data, pin, pinGagal: pinGagal);
    _cacheDetail[id] = hasil;
    return hasil;
  }

  @override
  Future<KontakDonor> kontakDonor(int pemilikId) async {
    final data = await _request(
      '/api/contacts/$pemilikId/',
      pesanKhusus: const {
        401: 'Masuk untuk melihat kontak donor.',
        404: 'Kontak donor sudah tidak tersedia.',
      },
      pesanGagal: 'Kontak donor gagal dimuat.',
    );
    const pesan = 'Kontak donor tidak bisa dibaca.';
    if (data is! Map<String, dynamic>) throw const SharedPostException(pesan);
    try {
      return KontakDonor.fromJson(data);
    } on FormatException {
      throw const SharedPostException(pesan);
    }
  }

  @override
  Future<List<PilihanPenawaran>> pilihanMakanan() => _pilihan(
    '/api/foods/',
    'name',
    saring: (item) => item['status'] == 'STORED' && item['is_expired'] == false,
  );

  @override
  Future<List<PilihanPenawaran>> pilihanLokasi() =>
      _pilihan('/api/locations/', 'area_name');

  @override
  Future<void> buat({
    required int makananId,
    required int lokasiId,
    required String petunjuk,
  }) async {
    await _request(
      '/api/posts/',
      metode: 'POST',
      data: {
        'food_item': makananId,
        'location': lokasiId,
        'description': petunjuk.trim(),
      },
    );
    _bersihkanCache();
  }

  @override
  Future<void> ubah(
    int id, {
    required int lokasiId,
    required String petunjuk,
  }) async {
    await _request(
      '/api/posts/$id/',
      metode: 'PATCH',
      data: {'location': lokasiId, 'description': petunjuk.trim()},
    );
    _bersihkanCache();
  }

  @override
  Future<void> hapus(int id) async {
    await _request('/api/posts/$id/', metode: 'DELETE');
    _bersihkanCache();
  }

  @override
  Future<void> selesaikan(int id) async {
    await _request('/api/posts/$id/complete/', metode: 'POST');
    _bersihkanCache();
  }

  int? _halamanBerikutnya(Object? next, int halaman) {
    final nomor = next is String
        ? int.tryParse(Uri.tryParse(next)?.queryParameters['page'] ?? '')
        : null;
    return nomor != null && nomor > halaman ? nomor : null;
  }

  Future<List<PilihanPenawaran>> _pilihan(
    String path,
    String kolomNama, {
    bool Function(Map<String, dynamic>)? saring,
  }) async {
    final pilihan = <int, PilihanPenawaran>{};
    int? halaman = 1;
    while (halaman != null) {
      final data = await _request(path, query: {'page': '$halaman'});
      if (data is! Map<String, dynamic> || data['results'] is! List) {
        throw const SharedPostException('Pilihan formulir tidak bisa dibaca.');
      }
      for (final item
          in (data['results'] as List).whereType<Map<String, dynamic>>()) {
        final id = item['id'];
        final nama = item[kolomNama];
        if (id is int && nama is String && (saring?.call(item) ?? true)) {
          final kategori = item['category'];
          final tanggal = item['expiration_date'];
          final lintang = _koordinat(item['latitude'], batas: 90);
          final bujur = _koordinat(item['longitude'], batas: 180);
          pilihan[id] = PilihanPenawaran(
            id,
            nama,
            kategori: kategori is String && kategori.trim().isNotEmpty
                ? kategori
                : null,
            kedaluwarsa: tanggal is String ? DateTime.tryParse(tanggal) : null,
            koordinat: lintang != null && bujur != null
                ? (lintang: lintang, bujur: bujur)
                : null,
          );
        }
      }
      halaman = _halamanBerikutnya(data['next'], halaman);
    }
    return pilihan.values.toList(growable: false);
  }

  double? _koordinat(Object? nilai, {required double batas}) {
    final angka = switch (nilai) {
      num nilai => nilai.toDouble(),
      String nilai => double.tryParse(nilai),
      _ => null,
    };
    return angka != null && angka.isFinite && angka.abs() <= batas
        ? angka
        : null;
  }

  Penawaran _parsePenawaran(
    Object? data,
    PinPenawaran? pin, {
    bool pinGagal = false,
  }) {
    if (data is! Map<String, dynamic>) {
      throw const SharedPostException('Data penawaran tidak bisa dibaca.');
    }
    try {
      return Penawaran.fromJson(data, pin: pin, pinGagal: pinGagal);
    } on FormatException {
      throw const SharedPostException('Data penawaran tidak bisa dibaca.');
    }
  }

  Future<({Map<int, PinPenawaran> pin, bool gagal})> _pinOpsional() async {
    try {
      final data = await _request('/api/locations/pins/');
      if (data is! List) return (pin: const <int, PinPenawaran>{}, gagal: true);
      final asal = readDefaultLocation?.call();
      return (
        pin: {
          for (final item in data.whereType<Map<String, dynamic>>())
            if (item['id'] is int) item['id'] as int: _parsePin(item, asal),
        },
        gagal: false,
      );
    } on SharedPostException {
      return (pin: const <int, PinPenawaran>{}, gagal: true);
    }
  }

  PinPenawaran _parsePin(Map<String, dynamic> data, SavedLocation? asal) {
    final pin = PinPenawaran.fromJson(data);
    if (asal == null || pin.jarakKm == null) return pin;
    final lat = _koordinat(data['latitude'], batas: 90);
    final lon = _koordinat(data['longitude'], batas: 180);
    if (lat == null || lon == null) return pin;
    // API membulatkan jarak ke dua desimal. Website menyaring jarak aslinya.
    return PinPenawaran(
      kategori: pin.kategori,
      foto: pin.foto,
      jarakKm: distanceKm(asal.latitude, asal.longitude, lat, lon),
    );
  }

  Future<Object?> _request(
    String path, {
    String metode = 'GET',
    Map<String, String>? query,
    Map<String, Object>? data,
    Map<int, String> pesanKhusus = const {},
    String? pesanGagal,
  }) async {
    final token = (await readToken?.call())?.trim();
    final url = _baseUrlProvider()
        .resolve(path)
        .replace(queryParameters: query);
    final request = http.Request(metode, url);
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Token $token';
    }
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final client = _client ?? http.Client();
    final http.Response response;
    try {
      response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const SharedPostException(
        'Server terlalu lama merespons.',
        gangguanJaringan: true,
      );
    } on http.ClientException {
      throw const SharedPostException(
        'Tidak bisa terhubung ke server.',
        gangguanJaringan: true,
      );
    } finally {
      if (_client == null) client.close();
    }

    if (pesanKhusus[response.statusCode] case final pesan?) {
      throw SharedPostException(
        pesan,
        tidakDitemukan: response.statusCode == 404,
      );
    }
    switch (response.statusCode) {
      case 200:
      case 201:
        try {
          return jsonDecode(utf8.decode(response.bodyBytes));
        } on FormatException {
          throw const SharedPostException('Respons server tidak bisa dibaca.');
        }
      case 401:
        throw SharedPostException(
          metode == 'GET'
              ? 'Masuk untuk melihat penawaran.'
              : 'Masuk untuk mengelola penawaran.',
        );
      case 403:
        throw const SharedPostException(
          'Kamu tidak memiliki izin untuk aksi ini.',
        );
      case 404:
        throw const SharedPostException(
          'Penawaran ini sudah tidak tersedia.',
          tidakDitemukan: true,
        );
      case 204:
        return null;
      case 400:
      case 409:
        throw _kesalahanValidasi(response);
      case 429:
        final detik = int.tryParse(response.headers['retry-after'] ?? '');
        throw SharedPostException(
          detik != null && detik > 0
              ? 'Terlalu banyak permintaan. Coba lagi dalam $detik detik.'
              : 'Terlalu banyak permintaan. Coba lagi sebentar.',
        );
      default:
        throw SharedPostException(
          pesanGagal ??
              (metode == 'GET'
                  ? 'Penawaran gagal dimuat.'
                  : 'Perubahan penawaran gagal disimpan.'),
        );
    }
  }

  SharedPostException _kesalahanValidasi(http.Response response) {
    const pesanBawaan = 'Periksa kembali data penawaran.';
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is List && data.isNotEmpty && data.first is String) {
        return SharedPostException(data.first as String);
      }
      if (data is Map<String, dynamic>) {
        final pesan = <String, String>{};
        for (final entry in data.entries) {
          final nilai = entry.value;
          if (nilai is String) pesan[entry.key] = nilai;
          if (nilai is List && nilai.isNotEmpty && nilai.first is String) {
            pesan[entry.key] = nilai.first as String;
          }
        }
        return SharedPostException(
          pesan['detail'] ?? pesan['non_field_errors'] ?? pesanBawaan,
          kesalahanKolom: pesan,
        );
      }
    } on FormatException {
      return const SharedPostException(pesanBawaan);
    }
    return const SharedPostException(pesanBawaan);
  }
}
