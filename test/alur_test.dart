import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:satima/app.dart';
import 'package:satima/core/penyimpanan.dart';
import 'package:satima/core/sesi.dart';

import 'server_tiruan.dart';

Future<void> tunggu(WidgetTester t, [int kali = 12]) async {
  for (var i = 0; i < kali; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late ServerTiruan server;
  late PenyimpananMemori simpan;

  Sesi buatSesi() =>
      Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server, namaPerangkat: () async => 'HP Uji');

  setUp(() {
    server = ServerTiruan()
      ..atur('GET /info', 200, infoContoh())
      ..atur('GET /artikel', 200, {
        'data': {
          'item': [
            {
              'id': 1,
              'judul': 'Gotong royong bersih pantai',
              'kategori': 'Berita Desa',
              'terbit': '2026-12-10T09:00:00+08:00',
            },
          ],
          'halaman': 1,
          'per_halaman': 6,
          'total': 1,
        },
      })
      ..atur('GET /warga/permohonan', 200, {
        'data': [
          {
            'id': 7,
            'jalur': 'tte',
            'surat': 'Surat Keterangan Usaha',
            'status': 1,
            'posisi': {'label': 'Di Kepala Dusun', 'langkah': 1},
            'diajukan': '2026-12-11T08:00:00+08:00',
          },
        ],
      });
    simpan = PenyimpananMemori();
  });

  testWidgets('warga: sambutan -> server -> masuk -> wajib ganti PIN -> beranda', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    var pinDiganti = false;
    server..atur('POST /auth/warga', 201, {
      'data': {'token': 'terbatas', 'tipe': 'warga', 'wajib_ganti_pin': true},
    });
    server.rute['GET /auth/saya'] = (o) => (
      200,
      {
        'data': {
          'tipe': 'warga',
          'nama': 'I KETUT BUDI',
          'nik': '5103020000000003',
          'peran': ['warga'],
          'wajib_ganti_pin': !pinDiganti,
        },
      },
    );
    server.rute['POST /warga/pin'] = (o) {
      final d = o.data as Map;
      if (d['pin_lama'] != '111111') {
        return (
          422,
          {
            'message': 'PIN lama salah.',
            'errors': {
              'pin_lama': ['PIN lama salah.'],
            },
          },
        );
      }
      pinDiganti = true;
      return (
        201,
        {
          'data': {'token': 'penuh', 'tipe': 'warga', 'wajib_ganti_pin': false},
        },
      );
    };

    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);

    // Sambutan: lewati.
    expect(find.text('Lewati'), findsOneWidget);
    await t.tap(find.text('Lewati'));
    await tunggu(t);

    // Server desa.
    expect(find.textContaining('Hubungkan'), findsOneWidget);
    await t.enterText(find.byType(TextField), '192.168.1.10/opensid');
    await t.tap(find.text('Periksa'));
    await tunggu(t);
    expect(find.text('Desa Kekeran'), findsOneWidget);
    await t.tap(find.text('Ya, ini desa saya'));
    await tunggu(t);
    expect(simpan.isi['alamat'], 'http://192.168.1.10/opensid');

    // Masuk warga: validasi NIK dulu.
    expect(find.text('Selamat datang 👋'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(0), '123');
    await t.enterText(find.byType(TextFormField).at(1), '111111');
    await t.tap(find.text('Masuk'));
    await tunggu(t, 3);
    expect(find.text('NIK harus 16 digit.'), findsOneWidget);

    await t.enterText(find.byType(TextFormField).at(0), '5103020000000003');
    await t.tap(find.text('Masuk'));
    await tunggu(t);
    final kirim = server.catatan.lastWhere((o) => o.path == '/auth/warga').data as Map;
    expect(kirim['perangkat'], 'HP Uji');

    // Wajib ganti PIN.
    expect(find.text('Halo Ketut, amankan akunmu'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(0), '999999');
    await t.enterText(find.byType(TextFormField).at(1), '246810');
    await t.enterText(find.byType(TextFormField).at(2), '246810');
    await t.tap(find.text('Simpan PIN baru'));
    await tunggu(t);
    expect(find.text('PIN lama salah.'), findsOneWidget);

    await t.enterText(find.byType(TextFormField).at(0), '111111');
    await t.tap(find.text('Simpan PIN baru'));
    await tunggu(t, 20);

    // Beranda warga.
    expect(simpan.isi['token'], 'penuh');
    expect(find.text('Ketut 👋'), findsOneWidget);
    expect(find.text('Surat Keterangan Usaha'), findsOneWidget);
    expect(find.text('Di Kepala Dusun'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Gotong royong bersih pantai'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Gotong royong bersih pantai'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('staf: masuk -> beranda dengan kehadiran & ringkasan surat -> keluar', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    simpan.isi
      ..['sambutan'] = '1'
      ..['alamat'] = 'http://desa.test';
    simpan.isi['info'] = '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{}}';
    server
      ..atur('POST /auth/staf', 201, {
        'data': {
          'token': 'stf',
          'tipe': 'staf',
          'peran': ['kadus', 'perangkat'],
        },
      })
      ..atur('GET /auth/saya', 200, {
        'data': {
          'tipe': 'staf',
          'nama': 'I Made Kadus',
          'username': 'kadus1',
          'peran': ['kadus', 'perangkat'],
          'dusun': ['Banjar Kaja'],
        },
      })
      ..atur('GET /staf/beranda', 200, {
        'data': {
          'peran': ['kadus', 'perangkat'],
          'kehadiran': {
            'bisa_masuk': false,
            'sedang_hadir': {'jam_masuk': '08:02:11'},
            'jam_kerja': {'masuk': '08:00', 'keluar': '16:00'},
          },
          'surat': {'antrean_kadus': 3},
        },
      })
      ..atur('POST /auth/keluar', 200, {'message': 'ok'});

    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);

    await t.tap(find.text('Perangkat Desa'));
    await tunggu(t, 4);
    await t.enterText(find.byType(TextFormField).at(0), 'kadus1');
    await t.enterText(find.byType(TextFormField).at(1), 'rahasia');
    await t.tap(find.text('Masuk'));
    await tunggu(t, 20);

    expect(find.text('I Made Kadus'), findsOneWidget);
    expect(find.text('Hadir sejak 08.02'), findsOneWidget);
    expect(find.text('Menunggu persetujuan Kadus'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Banjar Kaja'), findsOneWidget);

    // Profil -> keluar.
    await t.tap(find.text('Profil'));
    await tunggu(t, 4);
    await t.tap(find.text('Keluar'));
    await tunggu(t, 4);
    await t.tap(find.widgetWithText(TextButton, 'Keluar'));
    await tunggu(t, 10);
    expect(find.text('Selamat datang 👋'), findsOneWidget);
    expect(simpan.isi.containsKey('token'), isFalse);
  });

  testWidgets('token dicabut (401) mengembalikan ke layar masuk dengan pesan', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    simpan.isi.addAll({
      'sambutan': '1',
      'alamat': 'http://desa.test',
      'info': '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{}}',
      'token': 'kedaluwarsa',
      'akun': '{"tipe":"warga","nama":"BUDI","peran":["warga"]}',
    });
    server.atur('GET /auth/saya', 401, {'message': 'Unauthenticated.'});
    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t, 20);
    expect(find.text('Selamat datang 👋'), findsOneWidget);
    expect(find.text('Sesi Anda berakhir. Silakan masuk kembali.'), findsOneWidget);
  });

  testWidgets('alamat bukan server Satima menampilkan galat', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    simpan.isi['sambutan'] = '1';
    server.rute.remove('GET /info');
    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
    await t.enterText(find.byType(TextField), 'google.com');
    await t.tap(find.text('Periksa'));
    await tunggu(t);
    expect(find.textContaining('bukan server'), findsWidgets);
  });
}
