import 'package:dio/dio.dart';

/// Galat dari server atau jaringan, sudah dalam bahasa yang ramah untuk warga.
class ApiException implements Exception {
  ApiException(this.pesan, {this.status, this.errors = const {}, this.wajibGantiPin = false, this.retryAfter});

  final String pesan;
  final int? status;
  final Map<String, List<String>> errors;
  final bool wajibGantiPin;
  final int? retryAfter;

  bool get belumMasuk => status == 401;

  /// Pesan pertama untuk isian tertentu (dari `errors` validasi Laravel).
  String? galatIsian(String isian) => errors[isian]?.firstOrNull;

  @override
  String toString() => pesan;
}

/// Host jaringan lokal (uji di laptop/LAN) yang wajar memakai http biasa.
bool hostLokal(String host) {
  final h = host.toLowerCase();
  return h == 'localhost' ||
      h.endsWith('.test') ||
      h.endsWith('.local') ||
      RegExp(r'^(127\.|10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)').hasMatch(h) ||
      !h.contains('.');
}

/// Ubah alamat yang diketik pengguna menjadi alamat dasar situs: tambah https:// bila tak ada (http:// untuk
/// alamat jaringan lokal), buang garis miring di akhir, buang `/index.php` dan akhiran API bila ikut ditempel.
String normalisasiAlamat(String masukan) {
  var s = masukan.trim();
  if (s.isEmpty) return s;
  if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(s)) {
    final host = s.split(RegExp(r'[/:]')).first;
    s = '${hostLokal(host) ? 'http' : 'https'}://$s';
  }
  s = s.replaceAll(RegExp(r'/+$'), '');
  for (final akhiran in ['/api/satima/v1', '/index.php']) {
    if (s.toLowerCase().endsWith(akhiran)) {
      s = s.substring(0, s.length - akhiran.length);
    }
  }
  return s.replaceAll(RegExp(r'/+$'), '');
}

String alamatApi(String alamatSitus) => '$alamatSitus/api/satima/v1';

/// Bila jawaban adalah pengalihan dari http ke https (server memaksa HTTPS), kembalikan alamat situs https-nya.
String? alamatHttpsDariPengalihan(String alamatSitus, Response? r) {
  final status = r?.statusCode;
  if (r == null || status == null || status < 300 || status >= 400) return null;
  if (!alamatSitus.toLowerCase().startsWith('http://')) return null;
  final ke = Uri.tryParse(r.headers.value('location') ?? '');
  if (ke == null || ke.scheme.toLowerCase() != 'https') return null;
  final lama = Uri.parse(alamatSitus);
  final i = ke.path.indexOf('/api/satima/v1');
  final jalur = i >= 0 ? ke.path.substring(0, i) : lama.path;
  return normalisasiAlamat('https://${ke.authority}$jalur');
}

/// Klien API Satima v1. Jawaban sukses `{data: ...}`, gagal `{message, errors}`.
class SatimaApi {
  SatimaApi({required this.alamatSitus, this.token, Dio? dio, this.saatTidakSah, this.saatPindahAlamat})
    : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = alamatApi(alamatSitus)
      // Pengalihan ditangani sendiri (lihat _kirim): pengalihan otomatis membuang POST & header Authorization.
      ..followRedirects = false
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 30)
      ..headers['Accept'] = 'application/json';
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          final t = token;
          if (t != null && t.isNotEmpty) o.headers['Authorization'] = 'Bearer $t';
          h.next(o);
        },
      ),
    );
  }

  final Dio _dio;
  String? token;

  /// Alamat situs yang sedang dipakai; bisa berubah ke https bila server memaksa HTTPS.
  String alamatSitus;

  /// Dipanggil saat alamat pindah otomatis ke https, agar alamat baru disimpan.
  void Function(String alamatBaru)? saatPindahAlamat;

  /// Dipanggil bila server menjawab 401 untuk permintaan yang memakai token (token dicabut/kedaluwarsa).
  void Function()? saatTidakSah;

  Dio get dio => _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _kirim(() => _dio.get(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? data}) => _kirim(() => _dio.post(path, data: data));

  Future<dynamic> put(String path, {Object? data}) => _kirim(() => _dio.put(path, data: data));

  Future<dynamic> hapus(String path) => _kirim(() => _dio.delete(path));

  /// Kirim multipart (unggah berkas). [kemajuan] 0..1.
  Future<dynamic> kirimBerkas(String path, FormData data, {void Function(double)? kemajuan}) {
    var terpakai = false;
    return _kirim(() {
      // FormData hanya bisa dikirim sekali; salin bila permintaan diulang setelah pindah ke https.
      final isi = terpakai ? data.clone() : data;
      terpakai = true;
      return _dio.post(
        path,
        data: isi,
        onSendProgress: (n, total) {
          if (total > 0) kemajuan?.call(n / total);
        },
      );
    });
  }

  Future<dynamic> _kirim(Future<Response> Function() aksi) async {
    try {
      Response r;
      try {
        r = await aksi();
      } on DioException catch (e) {
        final baru = alamatHttpsDariPengalihan(alamatSitus, e.response);
        if (baru == null) rethrow;
        // Server memaksa HTTPS: pindah ke https, ulangi permintaan sekali, dan beri tahu agar alamat disimpan.
        alamatSitus = baru;
        _dio.options.baseUrl = alamatApi(baru);
        saatPindahAlamat?.call(baru);
        r = await aksi();
      }
      final body = r.data;
      if (body is Map && body.containsKey('data')) return body['data'];
      return body;
    } on DioException catch (e) {
      final galat = terjemahkanGalat(e);
      if (galat.belumMasuk &&
          token != null &&
          !(e.requestOptions.path.startsWith('/auth/warga') || e.requestOptions.path.startsWith('/auth/staf'))) {
        saatTidakSah?.call();
      }
      throw galat;
    }
  }

  static ApiException terjemahkanGalat(DioException e) {
    final r = e.response;
    if (r == null) {
      return switch (e.type) {
        DioExceptionType.connectionTimeout || DioExceptionType.receiveTimeout || DioExceptionType.sendTimeout =>
          ApiException('Server terlalu lama menjawab. Periksa jaringan Anda lalu coba lagi.'),
        _ => ApiException('Tidak dapat terhubung ke server desa. Periksa internet/Wi-Fi dan alamat server.'),
      };
    }
    final body = r.data;
    final status = r.statusCode;
    if (body is Map) {
      final errors = <String, List<String>>{};
      final e0 = body['errors'];
      if (e0 is Map) {
        e0.forEach((k, v) {
          if (v is List) errors['$k'] = v.map((x) => '$x').toList();
          if (v is String) errors['$k'] = [v];
        });
      }
      final pesan = (body['message'] as String?)?.trim();
      final retry = body['retry_after'];
      return ApiException(
        (pesan == null || pesan.isEmpty) ? _pesanBawaan(status) : pesan,
        status: status,
        errors: errors,
        wajibGantiPin: body['wajib_ganti_pin'] == true,
        retryAfter: retry is num ? retry.toInt() : int.tryParse('$retry'),
      );
    }
    if (status != null && status >= 300 && status < 400) {
      final ke = r.headers.value('location') ?? '';
      return ApiException(
        ke.startsWith('https://')
            ? 'Server mengalihkan ke alamat https. Ubah alamat server di aplikasi menjadi https://, atau matikan paksa HTTPS di server.'
            : 'Server mengalihkan ke alamat lain. Periksa alamat server di aplikasi.',
        status: status,
      );
    }
    if (status == 404) {
      return ApiException('Alamat ini bukan server OpenSID Satima, atau API Satima belum terpasang.', status: 404);
    }
    return ApiException(_pesanBawaan(status), status: status);
  }

  static String _pesanBawaan(int? status) => switch (status) {
    401 => 'Sesi Anda berakhir. Silakan masuk kembali.',
    403 => 'Akun Anda tidak punya akses untuk fitur ini.',
    404 => 'Data tidak ditemukan.',
    429 => 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
    503 => 'Layanan ini sedang tidak aktif di desa Anda.',
    _ when status != null && status >= 500 => 'Server desa sedang bermasalah. Coba beberapa saat lagi.',
    _ => status == null ? 'Terjadi kesalahan. Coba lagi.' : 'Terjadi kesalahan (kode $status). Coba lagi.',
  };
}
