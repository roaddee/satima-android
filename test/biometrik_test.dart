import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:satima/app.dart';
import 'package:satima/core/biometrik.dart';
import 'package:satima/core/penyimpanan.dart';
import 'package:satima/core/sesi.dart';

import 'server_tiruan.dart';

Future<void> tunggu(WidgetTester t, [int kali = 12]) async {
  for (var i = 0; i < kali; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

class BiometrikPalsu implements Biometrik {
  bool cocok = true;
  final alasan = <String>[];

  @override
  Future<bool> tersedia() async => true;

  @override
  Future<bool> verifikasi(String a) async {
    alasan.add(a);
    return cocok;
  }
}

void main() {
  late ServerTiruan server;
  late PenyimpananMemori simpan;
  late BiometrikPalsu bio;

  setUp(() {
    bio = BiometrikPalsu();
    simpan = PenyimpananMemori({
      'sambutan': '1',
      'alamat': 'http://desa.test',
      'info': '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{"surat_tte":true}}',
    });
    server = ServerTiruan()
      ..atur('GET /info', 200, infoContoh())
      ..atur('POST /auth/staf', 200, {
        'data': {'token': 'tok-baru'},
      })
      ..atur('POST /auth/keluar', 200, {'data': null})
      ..atur('GET /auth/saya', 200, {
        'data': {
          'tipe': 'staf',
          'nama': 'I Made Suardana',
          'username': 'kadus.kaja',
          'peran': ['perangkat'],
        },
      })
      ..atur('GET /staf/beranda', 200, {
        'data': {
          'peran': ['perangkat'],
          'kehadiran': null,
          'surat': {},
        },
      });
  });

  Sesi buatSesi() => Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server, biometrik: bio);

  Map<String, dynamic> kirimanMasukTerakhir() =>
      (server.catatan.lastWhere((o) => o.path == '/auth/staf').data as Map).cast<String, dynamic>();

  testWidgets('aktifkan setelah masuk manual, lalu masuk hanya dengan sidik jari / wajah', (t) async {
    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);

    // Belum aktif: tidak ada tombol biometrik.
    await t.tap(find.text('Perangkat Desa'));
    await tunggu(t, 4);
    expect(find.text('Masuk dengan sidik jari / wajah'), findsNothing);
    await t.enterText(find.byType(TextFormField).at(0), 'kadus.kaja');
    await t.enterText(find.byType(TextFormField).at(1), 'rahasia123');
    await t.tap(find.text('Masuk'));
    await tunggu(t);

    // Tawaran muncul sekali di beranda.
    expect(find.text('Masuk lebih cepat lain kali?'), findsOneWidget);
    await t.tap(find.text('Aktifkan'));
    await tunggu(t);
    final tersimpan = jsonDecode(simpan.isi['masuk_cepat_staf']!) as Map;
    expect(tersimpan['id'], 'kadus.kaja');
    expect(tersimpan['rahasia'], 'rahasia123');
    expect(tersimpan['nama'], 'I Made Suardana');
    expect(sesi.biometrikAktif, isTrue);

    // Keluar sengaja: data masuk cepat tetap ada, tetapi dialog TIDAK muncul sendiri (pengguna bisa keluar).
    unawaited(sesi.keluar());
    await tunggu(t);
    expect(sesi.tahap, Tahap.masuk);
    expect(bio.alasan, hasLength(1)); // hanya saat mengaktifkan
    expect(find.text('Masuk dengan sidik jari / wajah'), findsOneWidget);
    expect(find.text('sebagai I Made Suardana'), findsOneWidget);

    // Ketuk tombol: masuk dengan data tersimpan.
    await t.tap(find.text('Masuk dengan sidik jari / wajah'));
    await tunggu(t);
    expect(sesi.tahap, Tahap.staf);
    expect(bio.alasan.last, 'Masuk sebagai I Made Suardana');
    expect(kirimanMasukTerakhir()['password'], 'rahasia123');
    expect(find.text('Masuk lebih cepat lain kali?'), findsNothing);

    // Dibatalkan: tetap di layar masuk dengan tombol biometrik.
    unawaited(sesi.keluar());
    await tunggu(t);
    bio.cocok = false;
    await t.tap(find.text('Masuk dengan sidik jari / wajah'));
    await tunggu(t);
    expect(sesi.tahap, Tahap.masuk);
    expect(find.text('Masuk dengan sidik jari / wajah'), findsOneWidget);

    // Kata sandi diganti di web: data tersimpan dihapus, pengguna diminta masuk manual.
    bio.cocok = true;
    server.atur('POST /auth/staf', 422, {
      'message': 'Nama pengguna atau kata sandi salah.',
      'errors': {
        'username': ['Nama pengguna atau kata sandi salah.'],
      },
    });
    await t.tap(find.text('Masuk dengan sidik jari / wajah'));
    await tunggu(t);
    expect(find.textContaining('Kata sandi Anda sudah berubah'), findsOneWidget);
    expect(simpan.isi.containsKey('masuk_cepat_staf'), isFalse);
    expect(find.text('Masuk dengan sidik jari / wajah'), findsNothing);
  });

  testWidgets('tawaran tidak muncul bila verifikasi dibatalkan; bisa diaktifkan dari Profil', (t) async {
    simpan.isi
      ..['token'] = 'tok-lama'
      ..['akun'] = '{"tipe":"staf","nama":"I Made Suardana","username":"kadus.kaja","peran":["perangkat"]}';
    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
    expect(find.text('Masuk lebih cepat lain kali?'), findsNothing);

    await t.tap(find.text('Profil'));
    await tunggu(t);
    expect(find.text('Mati'), findsOneWidget);
    await t.tap(find.text('Masuk dengan sidik jari / wajah'));
    await tunggu(t, 4);
    await t.enterText(find.byType(TextField).last, 'rahasia123');
    await t.tap(find.text('Lanjut'));
    await tunggu(t);
    expect(find.text('Aktif'), findsOneWidget);
    expect((jsonDecode(simpan.isi['masuk_cepat_staf']!) as Map)['rahasia'], 'rahasia123');

    // Matikan.
    await t.tap(find.text('Masuk dengan sidik jari / wajah'));
    await tunggu(t, 4);
    await t.tap(find.text('Matikan'));
    await tunggu(t);
    expect(find.text('Mati'), findsOneWidget);
    expect(simpan.isi.containsKey('masuk_cepat_staf'), isFalse);
  });

  testWidgets('aplikasi dibuka ulang: dialog sidik jari / wajah langsung muncul sekali', (t) async {
    simpan.isi['masuk_cepat_staf'] = jsonEncode({
      'staf': true,
      'id': 'kadus.kaja',
      'rahasia': 'rahasia123',
      'nama': 'I Made Suardana',
    });
    final sesi = buatSesi();
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
    expect(bio.alasan, ['Masuk sebagai I Made Suardana']);
    expect(sesi.tahap, Tahap.staf);
  });
}
