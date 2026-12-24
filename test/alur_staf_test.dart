import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:satima/app.dart';
import 'package:satima/core/lokasi.dart';
import 'package:satima/core/penyimpanan.dart';
import 'package:satima/core/selfie.dart';
import 'package:satima/core/sesi.dart';

import 'server_tiruan.dart';

Future<void> tunggu(WidgetTester t, [int kali = 12]) async {
  for (var i = 0; i < kali; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Map<String, dynamic> surat(int id, String tahap, {String jalur = 'online'}) => {
  'id': id,
  'jalur': jalur,
  'tahap': tahap,
  'surat': 'Surat Keterangan Usaha',
  'penduduk': 'I KETUT BUDI',
  'nik': '5103020000000003',
  'dusun': 'KAJA',
  'nomor': tahap == 'siap_tte' ? '470/12/KKR/2026' : null,
  'diperbarui': '2026-12-11T08:00:00+08:00',
};

Map<String, dynamic> halaman(List<Object> l) => {
  'data': {'item': l, 'halaman': 1, 'per_halaman': 20, 'total': l.length},
};

void main() {
  late ServerTiruan server;
  late PenyimpananMemori simpan;
  final kiriman = <String, Object?>{};
  late Map<String, dynamic> status;

  setUp(() {
    kiriman.clear();
    status = {
      'aktif': true,
      'bisa_masuk': true,
      'bisa_keluar': false,
      'jam_kerja': {'masuk': '08:00:00', 'keluar': '16:00:00'},
      'sedang_hadir': null,
      'catatan': [],
      'kantor': {'lat': -8.6, 'lng': 115.1},
      'radius_meter': 100,
      'alasan_keluar': ['pulang', 'tugas luar'],
    };
    simpan = PenyimpananMemori({
      'sambutan': '1',
      'alamat': 'http://desa.test',
      'info': '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{"surat_tte":true}}',
      'token': 'staf-lama',
      'akun': '{"tipe":"staf","nama":"I Made Suardana","username":"kadus.kaja","peran":["kadus","admin","perangkat"],"dusun":["KAJA"]}',
    });
    final saya = {
      'data': {'tipe': 'staf', 'nama': 'I Made Suardana', 'username': 'kadus.kaja', 'peran': ['kadus', 'admin', 'perangkat'], 'dusun': ['KAJA']},
    };
    server = ServerTiruan()
      ..atur('GET /info', 200, infoContoh())
      ..atur('GET /auth/saya', 200, saya)
      ..atur('GET /staf/beranda', 200, {
        'data': {
          'peran': ['kadus', 'admin', 'perangkat'],
          'kehadiran': null,
          'surat': {'antrean_kadus': 1, 'siap_tte': 1},
        },
      })
      ..atur('GET /kadus/antrean/5', 200, {
        'data': {
          ...surat(5, 'menunggu_kadus'),
          'pemohon': {'nama': 'I KETUT BUDI', 'nik': '5103020000000003', 'alamat_sekarang': 'Jl. Subak', 'dusun': 'KAJA'},
          'isian': {'Nama Usaha': 'Warung Kopi Budi'},
          'syarat': [
            {'nama': 'KTP', 'dokumen': 'KTP Budi', 'dokumen_id': 15},
          ],
          'putaran': [],
          'boleh_putus': true,
        },
      })
      ..atur('GET /admin/surat/9', 200, {
        'data': {
          ...surat(9, 'siap_tte'),
          'riwayat': [
            {'aksi': 'setujui', 'ke': 'antrean_admin', 'waktu': '2026-12-10T08:00:00+08:00'},
          ],
        },
      })
      ..atur('GET /staf/kehadiran/rekap', 200, {
        'data': {'bulan': '2026-12', 'hari_kerja': 22, 'hari_kerja_berjalan': 8, 'hadir': 7, 'izin': 1, 'sakit': 0, 'cuti': 0, 'dinas_luar': 0, 'tanpa_keterangan': 0},
      })
      ..atur('GET /staf/kehadiran', 200, {
        'data': {
          'bulan': '2026-12',
          'hari': [
            {
              'tanggal': '2026-12-10',
              'hari': 'Kamis',
              'hari_kerja': true,
              'status': 'hadir',
              'catatan': [
                {'jam_masuk': '07:58:00', 'jam_keluar': '16:02:00', 'status': 'hadir', 'lewat_aplikasi': true},
              ],
            },
          ],
        },
      })
      ..atur('GET /staf/kehadiran/laporan-warga', 200, {
        'data': {'bulan': '2026-12', 'item': []},
      });
    server.rute['GET /kadus/antrean'] = (o) => (200, halaman([if (o.queryParameters['tahap'] == 'menunggu_kadus') surat(5, 'menunggu_kadus')]));
    server.rute['GET /admin/surat'] = (o) => (200, halaman([if (o.queryParameters['tahap'] == 'siap_tte') surat(9, 'siap_tte')]));
    server.rute['GET /kadus/register'] = (_) => (200, halaman([]));
    server.rute['GET /arsip'] = (_) => (200, halaman([]));
    server.rute['POST /kadus/antrean/5/setujui'] = (o) {
      kiriman['setujui'] = o.data;
      return (200, {'data': surat(5, 'antrean_admin')});
    };
    server.rute['POST /kadus/antrean/5/tolak'] = (o) {
      kiriman['tolak'] = o.data;
      return (200, {'data': surat(5, 'ditolak_kadus')});
    };
    server.rute['POST /admin/surat/9/tandai-dikirim'] = (o) {
      kiriman['tandai'] = true;
      return (200, {'data': surat(9, 'dikirim_tte')});
    };
    server.rute['GET /staf/kehadiran/status'] = (_) => (200, {'data': status});
    server.rute['POST /staf/kehadiran/masuk'] = (o) {
      final data = o.data is FormData
          ? {
              for (final e in (o.data as FormData).fields) e.key: e.value,
              for (final e in (o.data as FormData).files) e.key: e.value.filename,
            }
          : o.data as Map;
      kiriman['masuk'] = data;
      final lat = num.parse('${data['lat']}');
      if (lat < -9) {
        return (422, {'message': 'Anda berada 2.300 m dari kantor desa. Absen hanya bisa dalam radius 100 m.', 'jarak': 2300, 'radius': 100});
      }
      status = {
        ...status,
        'bisa_masuk': false,
        'bisa_keluar': true,
        'sedang_hadir': {'jam_masuk': '07:59:00'},
        'catatan': [
          {'jam_masuk': '07:59:00', 'jam_keluar': null, 'status': 'hadir'},
        ],
      };
      return (201, {'data': {...status, 'pesan': 'Absen masuk tercatat pukul 07:59.'}});
    };
    server.rute['POST /staf/sandi'] = (o) {
      kiriman['sandi'] = o.data;
      return (201, {'data': {'token': 'staf-baru', 'tipe': 'staf'}});
    };
  });

  tearDown(() => ambilLokasi = () async => (lat: -8.6, lng: 115.1, akurasi: 8.0));

  Future<void> buka(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    final sesi = Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server);
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
  }

  testWidgets('push: token FCM didaftarkan dan notifikasi yang diketuk membuka tab Surat', (t) async {
    server.rute['POST /perangkat/fcm'] = (o) {
      kiriman['fcm'] = o.data;
      return (200, {'message': 'Token notifikasi tersimpan.'});
    };
    await t.binding.setSurfaceSize(const Size(360, 740));
    final sesi = Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server)
      ..tokenPush = () async => 'fcm-tablet-1';
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
    expect(kiriman['fcm'], {'fcm_token': 'fcm-tablet-1', 'platform': 'android'});

    sesi.tujuanPush.value = 'surat';
    await tunggu(t);
    expect(find.text('Antrean Kadus'), findsOneWidget);
    expect(sesi.tujuanPush.value, isNull);
  });

  testWidgets('kadus: buka antrean, lihat rincian, setujui dengan nomor pengantar', (t) async {
    await buka(t);
    await t.tap(find.text('Surat').last);
    await tunggu(t);
    expect(find.text('Antrean Kadus'), findsOneWidget);
    await t.tap(find.text('I KETUT BUDI · KAJA'));
    await tunggu(t);
    expect(find.text('Warung Kopi Budi'), findsOneWidget);
    expect(find.text('KTP Budi'), findsOneWidget);

    await t.tap(find.text('Setujui'));
    await tunggu(t);
    await t.enterText(find.widgetWithText(TextField, 'Nomor surat pengantar *'), '012/KAJA/XII/2026');
    await tunggu(t, 2);
    await t.tap(find.text('Setujui & teruskan ke kantor desa'));
    await tunggu(t);
    final d = kiriman['setujui'] as Map;
    expect(d['nomor_pengantar'], '012/KAJA/XII/2026');
    expect(d['tanggal_pengantar'], matches(RegExp(r'^\d\d-\d\d-\d{4}$')));
    expect(find.text('Disetujui'), findsOneWidget);
    await t.tap(find.text('Oke'));
    await tunggu(t);
  });

  testWidgets('kadus: tolak dengan alasan', (t) async {
    await buka(t);
    await t.tap(find.text('Surat').last);
    await tunggu(t);
    await t.tap(find.text('I KETUT BUDI · KAJA'));
    await tunggu(t);
    await t.tap(find.text('Tolak'));
    await tunggu(t);
    await t.enterText(find.widgetWithText(TextField, 'Alasan *'), 'KTP buram, mohon unggah ulang');
    await tunggu(t, 2);
    await t.tap(find.text('Tolak permohonan').last);
    await tunggu(t);
    expect(kiriman['tolak'], {'alasan': 'KTP buram, mohon unggah ulang'});
  });

  testWidgets('admin e-Surat: siap TTE -> tandai sudah dikirim', (t) async {
    await buka(t);
    await t.tap(find.text('Surat').last);
    await tunggu(t);
    await t.tap(find.text('e-Surat'));
    await tunggu(t);
    await t.tap(find.text('470/12/KKR/2026'));
    await tunggu(t);
    expect(find.text('Unggah ke e-Surat'), findsOneWidget);
    expect(find.text('Unggah PDF ber-TTE'), findsOneWidget);
    await t.tap(find.text('Tandai sudah dikirim ke e-Surat'));
    await tunggu(t);
    await t.tap(find.text('Sudah'));
    await tunggu(t);
    expect(kiriman['tandai'], isTrue);
  });

  testWidgets('kehadiran: di luar radius ditolak, lalu absen masuk berhasil', (t) async {
    ambilLokasi = () async => (lat: -9.5, lng: 115.1, akurasi: 10.0);
    await buka(t);
    await t.tap(find.text('Kehadiran').last);
    await tunggu(t);
    expect(find.text('Absen masuk'), findsOneWidget);
    expect(find.text('7 dari 8 hari kerja'), findsOneWidget);

    await t.tap(find.text('Absen masuk'));
    await tunggu(t);
    expect(find.text('Absen belum berhasil'), findsOneWidget);
    expect(find.textContaining('radius 100 m'), findsWidgets);
    await t.tap(find.text('Mengerti'));
    await tunggu(t);

    ambilLokasi = () async => (lat: -8.6, lng: 115.1, akurasi: 8.0);
    await t.tap(find.text('Absen masuk'));
    await tunggu(t);
    final m = kiriman['masuk'] as Map;
    expect(m['lat'], -8.6);
    expect(m['akurasi'], 8.0);
    expect(find.text('Selamat bekerja!'), findsOneWidget);
    await t.tap(find.text('Oke'));
    await tunggu(t);
    expect(find.text('Absen keluar'), findsOneWidget);
    expect(find.text('Hadir sejak 07.59'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('kehadiran: absen dengan selfie lolos cek keaktifan dikirim multipart', (t) async {
    status = {...status, 'wajib_selfie': true};
    var dipanggil = 0;
    ambilSelfie = (_, judul) async {
      dipanggil++;
      expect(judul, 'Selfie absen masuk');
      return HasilSelfie(foto: Uint8List.fromList([0xFF, 0xD8, 0xFF]), langkah: const ['kiri', 'senyum', 'kanan'], durasiMs: 5400);
    };
    await buka(t);
    await t.tap(find.text('Kehadiran').last);
    await tunggu(t);
    await t.tap(find.text('Absen masuk'));
    await tunggu(t);
    expect(dipanggil, 1);
    final m = kiriman['masuk'] as Map;
    expect(m['foto'], 'selfie.jpg');
    expect(m['keaktifan_lolos'], '1');
    expect(m['keaktifan_langkah'], 'kiri,senyum,kanan');
    expect(m['keaktifan_durasi_ms'], '5400');
    expect(m['lat'], '-8.6');
    expect(find.text('Selamat bekerja!'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('kehadiran: selfie dibatalkan, absen tidak dikirim', (t) async {
    status = {...status, 'wajib_selfie': true};
    ambilSelfie = (_, _) async => null;
    await buka(t);
    await t.tap(find.text('Kehadiran').last);
    await tunggu(t);
    await t.tap(find.text('Absen masuk'));
    await tunggu(t);
    expect(kiriman['masuk'], isNull);
    expect(find.text('Absen masuk'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('profil: ganti kata sandi memakai token baru', (t) async {
    await buka(t);
    await t.tap(find.text('Profil').last);
    await tunggu(t);
    await t.tap(find.text('Ganti kata sandi'));
    await tunggu(t);
    await t.enterText(find.widgetWithText(TextField, 'Kata sandi lama'), 'Lama#2025');
    await t.enterText(find.widgetWithText(TextField, 'Kata sandi baru'), 'Baru#2026x');
    await t.enterText(find.widgetWithText(TextField, 'Ulangi kata sandi baru'), 'Baru#2026x');
    await tunggu(t, 2);
    await t.tap(find.text('Simpan kata sandi'));
    await tunggu(t);
    expect((kiriman['sandi'] as Map)['sandi_baru'], 'Baru#2026x');
    expect(await simpan.baca('token'), 'staf-baru');
  });

  testWidgets('desa beralur standar: tab Surat tidak ada, tab lain tetap', (t) async {
    final standar = infoContoh();
    ((standar['data'] as Map)['fitur'] as Map)['surat_tte'] = false;
    server
      ..atur('GET /info', 200, standar)
      ..atur('GET /auth/saya', 200, {
        'data': {
          'tipe': 'staf',
          'nama': 'I Made Suardana',
          'username': 'operator',
          'peran': ['perangkat'],
          'dusun': [],
        },
      })
      ..atur('GET /staf/beranda', 200, {
        'data': {
          'peran': ['perangkat'],
          'kehadiran': null,
          'surat': null,
        },
      });
    await buka(t);

    final bilah = find.byType(NavigationBar);
    expect(find.descendant(of: bilah, matching: find.text('Surat')), findsNothing);
    expect(find.descendant(of: bilah, matching: find.byType(NavigationDestination)), findsNWidgets(3));

    // Info lama di perangkat boleh memicu satu muatan awal; setelah alur terbaca, antrean surat tidak diminta lagi.
    server.catatan.clear();
    await t.tap(find.descendant(of: bilah, matching: find.text('Kehadiran')));
    await t.pump(const Duration(seconds: 1));
    expect(t.widget<NavigationBar>(bilah).selectedIndex, 1);
    await t.tap(find.descendant(of: bilah, matching: find.text('Profil')));
    await t.pump(const Duration(seconds: 1));
    expect(t.widget<NavigationBar>(bilah).selectedIndex, 2);
    expect(
      server.catatan.where(
        (o) => o.path.contains('/kadus/') || o.path.contains('/admin/') || o.path.endsWith('/arsip'),
      ),
      isEmpty,
    );
  });

  for (final (nama, tte, peran, jumlahTab) in [
    ('alur standar', false, const <String>[], 2),
    ('alur e-Surat', true, const ['kadus', 'admin', 'arsip'], 3),
    ('alur e-Surat tanpa akses surat', true, const <String>[], 3),
  ]) {
    testWidgets('superadmin bukan perangkat desa ($nama): tanpa menu Kehadiran', (t) async {
      final info = infoContoh();
      ((info['data'] as Map)['fitur'] as Map)['surat_tte'] = tte;
      server
        ..atur('GET /info', 200, info)
        ..atur('GET /auth/saya', 200, {
          'data': {
            'tipe': 'staf',
            'nama': 'Administrator Desa',
            'username': 'superadmin',
            'grup': 'Super Admin',
            'peran': peran,
            'dusun': null,
          },
        })
        ..atur('GET /staf/beranda', 200, {
          'data': {'peran': peran, 'kehadiran': null, 'surat': <Object>[]},
        })
        ..atur('GET /staf/profil', 200, {
          'data': {
            'nama': 'Administrator Desa',
            'username': 'superadmin',
            'grup': 'Super Admin',
            'peran': peran,
            'dusun': null,
            'pamong': null,
          },
        });
      await buka(t);
      server.catatan.clear();

      final bilah = find.byType(NavigationBar);
      expect(find.text('Kehadiran'), findsNothing);
      expect(find.text('KEHADIRAN HARI INI'), findsNothing);
      expect(find.descendant(of: bilah, matching: find.byType(NavigationDestination)), findsNWidgets(jumlahTab));
      expect(find.text('Super Admin'), findsOneWidget);
      expect(find.text('Informasi desa'), findsOneWidget);

      await t.tap(find.descendant(of: bilah, matching: find.text('Profil')));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Data akun'));
      await tunggu(t);
      expect(find.text('Akun ini tidak terhubung ke data perangkat desa, jadi tidak memakai absen.'), findsOneWidget);
      expect(server.catatan.where((o) => o.path.contains('/staf/kehadiran')), isEmpty);
      expect(t.takeException(), isNull);
    });
  }

  group('pintu informasi desa', () {
    Map<String, dynamic> total(int n) => {
      'data': {'item': <Object>[], 'halaman': 1, 'per_halaman': 1, 'total': n},
    };

    testWidgets('jumlah terbaru tampil, yang gagal/kosong memakai keterangan bawaan, Kabar terbuka', (t) async {
      server
        ..atur('GET /agenda', 200, total(3))
        ..atur('GET /galeri', 500, {'message': 'Rusak'})
        ..atur('GET /pembangunan', 200, total(0))
        ..atur('GET /lapak/produk', 200, total(24))
        ..atur('GET /perangkat', 200, {
          'data': [
            {'id': 1, 'nama': 'I Made Perbekel', 'status_kehadiran': 'hadir'},
            {'id': 2, 'nama': 'Ni Luh Sekdes', 'status_kehadiran': null},
          ],
        })
        ..atur('GET /artikel/kategori', 200, {'data': <Object>[]})
        ..atur('GET /artikel', 200, {
          'data': {
            'item': [
              {'id': 5, 'judul': 'Posyandu balita bulan Desember'},
            ],
            'halaman': 1,
            'per_halaman': 2,
            'total': 36,
          },
        });
      await buka(t);
      await tunggu(t, 20);

      for (final teks in ['3 mendatang', '36 berita', 'Foto kegiatan', 'Proyek desa', '1 hadir kini', '24 produk']) {
        expect(find.text(teks, skipOffstage: false), findsOneWidget, reason: teks);
      }

      await t.ensureVisible(find.text('Kabar'));
      await tunggu(t);
      await t.tap(find.text('Kabar'));
      await tunggu(t);
      expect(find.text('Kabar Desa'), findsOneWidget);
      expect(find.text('Posyandu balita bulan Desember'), findsWidgets);
      await t.tap(find.byType(BackButton));
      await tunggu(t);
      expect(find.text('Kabar Desa'), findsNothing);
    });

    testWidgets('layar kecil dengan huruf besar tidak meluap', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await buka(t);
      await t.binding.setSurfaceSize(const Size(320, 640));
      await tunggu(t, 20);
      await t.scrollUntilVisible(find.text('Lapak'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Lapak'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
