import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/penawaran.dart';

class SharedPostException implements Exception {
  const SharedPostException(this.pesan);

  final String pesan;
}

/// Operasi baca SharedPost. Pemanggil menyediakan token dari sesi aplikasi.
class SharedPostApi {
  SharedPostApi({Uri? baseUrl, this.readToken, http.Client? client})
    : _baseUrl = baseUrl ?? Uri.https('justin-evan-titiklapar.pws.cs.ui.ac.id'),
      _get = client == null ? http.get : client.get;

  final Uri _baseUrl;
  final FutureOr<String?> Function()? readToken;
  final Future<http.Response> Function(Uri, {Map<String, String>? headers})
  _get;

  Future<HalamanPenawaran> daftar({
    int halaman = 1,
    Map<int, PinPenawaran>? pinSebelumnya,
  }) async {
    final data = await _request('/api/posts/', {'page': '$halaman'});
    if (data is! Map<String, dynamic> ||
        data['results'] is! List ||
        data['count'] is! int) {
      throw const SharedPostException('Daftar penawaran tidak bisa dibaca.');
    }

    final pin = pinSebelumnya ?? await _pinOpsional();
    final daftar = <Penawaran>[];
    for (final item in data['results'] as List) {
      final id = item is Map<String, dynamic> ? item['id'] : null;
      daftar.add(_parsePenawaran(item, pin[id]));
    }

    final next = data['next'];
    final nextPage = next is String
        ? int.tryParse(Uri.tryParse(next)?.queryParameters['page'] ?? '')
        : null;
    return HalamanPenawaran(
      penawaran: daftar,
      jumlah: data['count'] as int,
      halamanBerikutnya: nextPage != null && nextPage > halaman
          ? nextPage
          : null,
      pin: pin,
    );
  }

  Future<Penawaran> detail(int id, {PinPenawaran? pin}) async {
    final data = await _request('/api/posts/$id/');
    return _parsePenawaran(data, pin);
  }

  Penawaran _parsePenawaran(Object? data, PinPenawaran? pin) {
    if (data is! Map<String, dynamic>) {
      throw const SharedPostException('Data penawaran tidak bisa dibaca.');
    }
    try {
      return Penawaran.fromJson(data, pin: pin);
    } on FormatException {
      throw const SharedPostException('Data penawaran tidak bisa dibaca.');
    }
  }

  Future<Map<int, PinPenawaran>> _pinOpsional() async {
    try {
      final data = await _request('/api/locations/pins/');
      if (data is! List) return const {};
      return {
        for (final item in data.whereType<Map<String, dynamic>>())
          if (item['id'] is int) item['id'] as int: PinPenawaran.fromJson(item),
      };
    } on SharedPostException {
      // Foto, kategori, dan jarak dapat menyusul ketika data pin tersedia.
      return const {};
    }
  }

  Future<Object?> _request(String path, [Map<String, String>? query]) async {
    final token = (await readToken?.call())?.trim();
    final url = _baseUrl.resolve(path).replace(queryParameters: query);
    final http.Response response;
    try {
      response = await _get(
        url,
        headers: {
          'Accept': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
      ).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const SharedPostException('Server terlalu lama merespons.');
    } on http.ClientException {
      throw const SharedPostException('Tidak bisa terhubung ke server.');
    }

    switch (response.statusCode) {
      case 200:
        try {
          return jsonDecode(utf8.decode(response.bodyBytes));
        } on FormatException {
          throw const SharedPostException('Respons server tidak bisa dibaca.');
        }
      case 401:
      case 403:
        throw const SharedPostException('Masuk untuk melihat penawaran.');
      case 404:
        throw const SharedPostException('Penawaran ini sudah tidak tersedia.');
      default:
        throw const SharedPostException('Penawaran gagal dimuat.');
    }
  }
}
