import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satima/core/api.dart';
import 'package:satima/core/format.dart';
import 'package:satima/models/akun.dart';
import 'package:satima/models/info_desa.dart';
import 'package:satima/models/ringkas.dart';
import 'package:satima/ui/layar/umum/profil.dart';

import 'server_tiruan.dart';

void main() {
  group('normalisasiAlamat', () {
    test('menambah http:// dan membuang garis miring', () {
      expect(normalisasiAlamat(' 192.168.1.10/opensid/ '), 'http://192.168.1.10/opensid');
    });
    test('mempertahankan https', () {
      expect(normalisasiAlamat('https://kekeran.desa.id'), 'https://kekeran.desa.id');
    });
    test('alamat publik tanpa skema memakai https, alamat lokal tetap http', () {
      expect(normalisasiAlamat('kekeran.desa.id'), 'https://kekeran.desa.id');
      expect(normalisasiAlamat('kekeran.test'), 'http://kekeran.test');
      expect(normalisasiAlamat('localhost:8000/'), 'http://localhost:8000');
      expect(normalisasiAlamat('10.0.2.2'), 'http://10.0.2.2');
      expect(normalisasiAlamat('http://kekeran.desa.id'), 'http://kekeran.desa.id');
    });
    test('membuang index.php dan akhiran API', () {
      expect(normalisasiAlamat('kekeran.desa.id/index.php'), 'https://kekeran.desa.id');
      expect(normalisasiAlamat('http://x.id/api/satima/v1/'), 'http://x.id');
    });
  });

  group('SatimaApi', () {
    late ServerTiruan server;
    late SatimaApi api;
    setUp(() {
      server = ServerTiruan();
      api = SatimaApi(alamatSitus: 'http://desa.test', dio: Dio()..httpClientAdapter = server);
    });

    test('membuka amplop data dan mengirim token', () async {
      server.atur('GET /auth/saya', 200, {
        'data': {'tipe': 'warga', 'nama': 'I KETUT BUDI'},
      });
      api.token = 'abc';
      final d = await api.get('/auth/saya');
      expect(d['nama'], 'I KETUT BUDI');
      expect(server.catatan.single.headers['Authorization'], 'Bearer abc');
      expect(server.catatan.single.uri.toString(), 'http://desa.test/api/satima/v1/auth/saya');
    });

    test('galat validasi menjadi ApiException dengan isian', () async {
      server.atur('POST /warga/pin', 422, {
        'message': 'PIN lama salah.',
        'errors': {
          'pin_lama': ['PIN lama salah.'],
        },
      });
      await expectLater(
        api.post('/warga/pin'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 422)
              .having((e) => e.galatIsian('pin_lama'), 'isian', 'PIN lama salah.'),
        ),
      );
    });

    test('401 bertoken memanggil saatTidakSah, 401 saat masuk tidak', () async {
      var dipanggil = 0;
      api.saatTidakSah = () => dipanggil++;
      api.token = 'lama';
      server.atur('GET /auth/saya', 401, {'message': 'Unauthenticated.'});
      server.atur('POST /auth/warga', 401, {'message': 'NIK atau PIN salah.'});
      await expectLater(api.get('/auth/saya'), throwsA(isA<ApiException>()));
      await expectLater(api.post('/auth/warga'), throwsA(isA<ApiException>()));
      expect(dipanggil, 1);
    });

    test('429 membawa retry_after', () async {
      server.atur('POST /auth/staf', 429, {'message': 'Terlalu banyak percobaan.', 'retry_after': 42});
      await expectLater(api.post('/auth/staf'), throwsA(isA<ApiException>().having((e) => e.retryAfter, 'retry', 42)));
    });

    test('404 tanpa JSON = bukan server Satima', () {
      final e = SatimaApi.terjemahkanGalat(
        DioException(
          requestOptions: RequestOptions(path: '/info'),
          response: Response(
            requestOptions: RequestOptions(path: '/info'),
            statusCode: 404,
            data: '<html>',
          ),
        ),
      );
      expect(e.pesan, contains('bukan server OpenSID Satima'));
    });

    test('pengalihan ke https dijelaskan', () {
      final e = SatimaApi.terjemahkanGalat(
        DioException(
          requestOptions: RequestOptions(path: '/auth/staf'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/staf'),
            statusCode: 301,
            data: '<html>',
            headers: Headers.fromMap({
              'location': ['https://192.168.18.189/api/satima/v1/auth/staf'],
            }),
          ),
        ),
      );
      expect(e.pesan, contains('https'));
    });

    test('server memaksa HTTPS: pindah otomatis, ulangi permintaan, beri tahu alamat baru', () async {
      final server = _ServerHttps();
      String? baru;
      final api = SatimaApi(
        alamatSitus: 'http://kekeran.desa.id/sid',
        token: 'abc',
        dio: Dio()..httpClientAdapter = server,
        saatPindahAlamat: (a) => baru = a,
      );
      final hasil = await api.post('/auth/staf', data: {'username': 'u'});
      expect(hasil, {'ok': true});
      expect(baru, 'https://kekeran.desa.id/sid');
      expect(api.alamatSitus, 'https://kekeran.desa.id/sid');
      expect(server.catatan.map((o) => '${o.method} ${o.uri}'), [
        'POST http://kekeran.desa.id/sid/api/satima/v1/auth/staf',
        'POST https://kekeran.desa.id/sid/api/satima/v1/auth/staf',
      ]);
      expect(server.catatan.last.headers['Authorization'], 'Bearer abc');
      // Permintaan berikutnya langsung ke https.
      await api.get('/info');
      expect(server.catatan.last.uri.toString(), 'https://kekeran.desa.id/sid/api/satima/v1/info');
    });

    test('alamat yang sudah https tidak dialihkan lagi', () {
      expect(
        alamatHttpsDariPengalihan(
          'https://kekeran.desa.id',
          Response(
            requestOptions: RequestOptions(),
            statusCode: 301,
            headers: Headers.fromMap({
              'location': ['https://kekeran.desa.id/x'],
            }),
          ),
        ),
        isNull,
      );
    });

    test('jaringan putus diterjemahkan', () {
      final e = SatimaApi.terjemahkanGalat(
        DioException(
          requestOptions: RequestOptions(path: '/info'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(e.pesan, contains('Tidak dapat terhubung'));
    });
  });

  group('model', () {
    test('InfoDesa', () {
      final i = InfoDesa.dariJson(infoContoh()['data'] as Map<String, dynamic>);
      expect(i.namaLengkap, 'Desa Kekeran');
      expect(i.wilayah, 'Kec. Mengwi, Kab. Badung');
      expect(i.suratTte, isTrue);
      expect(i.pilihanPenilaian.single.nama, 'Sangat Puas');
    });

    test('Akun panggilan & inisial', () {
      expect(Akun.dariJson({'nama': 'I KETUT BUDI SANTOSA'}).panggilan, 'Ketut');
      expect(Akun.dariJson({'nama': 'NI MADE AYU'}).panggilan, 'Made');
      expect(Akun.dariJson({'nama': 'BUDI'}).panggilan, 'Budi');
      expect(Akun.dariJson({'nama': 'I KETUT BUDI'}).inisial, 'KB');
      expect(Akun.dariJson({'nama': 'BUDI'}).inisial, 'B');
      final s = Akun.dariJson({
        'tipe': 'staf',
        'nama': 'A',
        'peran': ['kadus'],
        'dusun': ['Banjar Kaja'],
      });
      expect(s.tipe, TipeAkun.staf);
      expect(Akun.dariJson(s.keJson()).dusun, ['Banjar Kaja']);
    });

    test('PermohonanRingkas aktif', () {
      PermohonanRingkas p(int status, int langkah) => PermohonanRingkas.dariJson({
        'id': 1,
        'surat': 'SKU',
        'jalur': 'tte',
        'status': status,
        'posisi': {'label': 'x', 'langkah': langkah},
      });
      expect(p(1, 1).aktif, isTrue);
      expect(p(0, 0).aktif, isTrue);
      expect(p(4, 4).aktif, isFalse);
      expect(p(5, 0).aktif, isFalse);
    });

    test('daftarDari menerima larik dan halaman', () {
      expect(
        daftarDari([
          {'id': 1},
        ]).length,
        1,
      );
      expect(
        daftarDari({
          'item': [
            {'id': 1},
            {'id': 2},
          ],
        }).length,
        2,
      );
      expect(daftarDari(null), isEmpty);
    });
  });

  group('format', () {
    test('salam', () {
      expect(salam(DateTime(2026, 1, 1, 7)), 'Selamat pagi');
      expect(salam(DateTime(2026, 1, 1, 12)), 'Selamat siang');
      expect(salam(DateTime(2026, 1, 1, 16)), 'Selamat sore');
      expect(salam(DateTime(2026, 1, 1, 21)), 'Selamat malam');
    });
    test('tanggal & jam', () {
      expect(tanggalPanjang(DateTime(2026, 12, 11)), 'Jumat, 11 Desember 2026');
      expect(jam('08:05:00'), '08.05');
      expect(waktuRelatif(DateTime(2026, 12, 10, 10), DateTime(2026, 12, 11, 11)), 'kemarin');
    });
    test('samarkan NIK', () {
      expect(samarkanNik('5103020000000003'), '5103 •••• •••• 0003');
    });
  });
}

/// Server yang memaksa HTTPS: semua permintaan http dijawab 301 ke alamat https yang sama.
class _ServerHttps implements HttpClientAdapter {
  final List<RequestOptions> catatan = [];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    catatan.add(o);
    if (o.uri.scheme == 'http') {
      return ResponseBody.fromString(
        '<html>Moved</html>',
        301,
        headers: {
          'location': [o.uri.replace(scheme: 'https').toString()],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'ok': true},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
