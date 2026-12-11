import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:satima/app.dart';
import 'package:satima/core/penyimpanan.dart';
import 'package:satima/core/sesi.dart';
import 'package:satima/ui/layar/warga/layanan/lapak_saya.dart';

import 'server_tiruan.dart';

Future<void> tunggu(WidgetTester t, [int kali = 12]) async {
  for (var i = 0; i < kali; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late ServerTiruan server;
  late List<Map<String, dynamic>> pengaduan;
  Object? kiriman;
  late Map<String, dynamic> lapak;

  setUp(() {
    pengaduan = [];
    kiriman = null;
    lapak = {'terdaftar': false, 'status': null, 'kategori': [], 'satuan': []};
    server = ServerTiruan()
      ..atur('GET /info', 200, infoContoh())
      ..atur('GET /auth/saya', 200, {
        'data': {'tipe': 'warga', 'nama': 'I KETUT BUDI', 'nik': '5103020000000003', 'peran': ['warga']},
      })
      ..atur('GET /warga/permohonan', 200, {'data': []})
      ..atur('GET /artikel', 200, {'data': {'item': [], 'total': 0}})
      ..atur('GET /warga/bantuan', 200, {
        'data': [
          {
            'id': 8,
            'nama': 'BLT Dana Desa',
            'sasaran': 'keluarga',
            'asal_dana': 'Dana Desa',
            'mulai': '2026-01-01',
            'selesai': '2026-12-31',
            'aktif': true,
            'kartu': {'nomor': 'BLT-0012', 'nama': 'I KETUT BUDI', 'nik': '5103020000000003', 'bisa_diunduh': true},
          },
        ],
      })
      ..atur('GET /warga/pengaduan/3', 200, {
        'data': {
          'id': 3,
          'judul': 'Lampu jalan mati',
          'status': 2,
          'isi': 'Lampu jalan depan pura mati sejak seminggu.',
          'tanggapan': [
            {'nama': 'Admin Desa', 'isi': 'Terima kasih, teknisi dijadwalkan besok.', 'waktu': '2026-12-11T09:00:00+08:00'},
          ],
        },
      })
      ..atur('GET /warga/pesan/ab-1', 200, {
        'data': {'id': 'ab-1', 'kotak': 'masuk', 'subjek': 'Surat siap', 'pengirim': 'Kantor Desa', 'isi': 'Surat Anda sudah bisa diunduh.'},
      })
      ..atur('GET /warga/kehadiran-perangkat', 200, {
        'data': {
          'tampilkan': true,
          'item': [
            {'id': 4, 'nama': 'I Made Kaur', 'jabatan': 'Kaur Umum', 'status_kehadiran': 'hadir', 'jam_masuk': '07:55:00', 'bisa_dilaporkan': true},
            {'id': 5, 'nama': 'Ni Luh Kasi', 'jabatan': 'Kasi Pelayanan', 'status_kehadiran': null},
          ],
        },
      })
      ..atur('GET /warga/profil', 200, {
        'data': {
          'nik': '5103020000000003',
          'nama': 'I KETUT BUDI',
          'no_kk': '5103020000000001',
          'agama': 'Hindu',
          'pekerjaan': 'Petani',
          'tanggal_lahir': '1985-03-02',
          'anggota_keluarga': [
            {'nik': '1', 'nama': 'I KETUT BUDI', 'hubungan': 'Kepala Keluarga', 'saya': true, 'tanggal_lahir': '1985-03-02'},
            {'nik': '2', 'nama': 'NI MADE SARI', 'hubungan': 'Istri', 'saya': false, 'tanggal_lahir': '1988-07-10'},
          ],
          'kelompok': [],
        },
      });
    server.rute['GET /warga/pengaduan'] = (_) => (200, {'data': {'item': pengaduan, 'halaman': 1, 'per_halaman': 20, 'total': pengaduan.length}});
    server.rute['POST /warga/pengaduan'] = (o) {
      kiriman = o.data;
      pengaduan = [
        {'id': 3, 'judul': 'Lampu jalan mati', 'status': 2, 'jumlah_tanggapan': 1, 'dibuat': '2026-12-11T08:00:00+08:00'},
      ];
      return (201, {'data': pengaduan.first});
    };
    server.rute['GET /warga/pesan'] = (o) => (
      200,
      {
        'data': {
          'item': o.queryParameters['kotak'] == 'keluar'
              ? []
              : [
                  {'id': 'ab-1', 'kotak': 'masuk', 'subjek': 'Surat siap', 'pengirim': 'Kantor Desa', 'dibaca': false, 'cuplikan': 'Surat Anda sudah bisa…'},
                ],
          'halaman': 1,
          'per_halaman': 20,
          'total': 1,
        },
      },
    );
    server.rute['POST /warga/pesan'] = (o) {
      kiriman = o.data;
      return (201, {'data': {}});
    };
    server.rute['POST /warga/kehadiran-perangkat/4/lapor'] = (o) {
      kiriman = o.data;
      return (201, {'data': {}});
    };
    server.rute['POST /warga/penilaian'] = (o) {
      kiriman = o.data;
      return (201, {'data': {}});
    };
    server.rute['GET /warga/lapak'] = (_) => (200, {'data': lapak});
    server.rute['POST /warga/lapak'] = (o) {
      kiriman = o.data;
      lapak = {'terdaftar': true, 'status': 'menunggu_verifikasi', 'kategori': [], 'satuan': []};
      return (201, {'data': lapak});
    };
    server.rute['GET /warga/lapak/produk'] = (_) => (200, {'data': {'item': [], 'total': 0}});
    server.rute['POST /warga/lapak/produk'] = (o) {
      kiriman = o.data;
      return (201, {'data': {}});
    };
  });

  Future<void> buka(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    final simpan = PenyimpananMemori({
      'sambutan': '1',
      'alamat': 'http://desa.test',
      'info': '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{"surat_tte":true},"pilihan_penilaian":[{"id":1,"nama":"Sangat Puas"},{"id":2,"nama":"Puas"}]}',
      'token': 'penuh',
      'akun': '{"tipe":"warga","nama":"I KETUT BUDI","nik":"5103020000000003","peran":["warga"]}',
    });
    final sesi = Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server);
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
  }

  Future<void> kembali(WidgetTester t) async {
    await t.pageBack();
    await tunggu(t);
  }

  testWidgets('bantuan, pengaduan (kirim + tanggapan), pesan (baca + tulis)', (t) async {
    await buka(t);
    await t.tap(find.text('Bantuan'));
    await tunggu(t);
    expect(find.text('BLT Dana Desa'), findsOneWidget);
    expect(find.text('BLT-0012'), findsOneWidget);
    expect(find.text('Unduh kartu peserta'), findsOneWidget);
    await kembali(t);

    await t.tap(find.text('Pengaduan'));
    await tunggu(t);
    expect(find.text('Belum ada pengaduan'), findsOneWidget);
    await t.tap(find.text('Buat pengaduan').first);
    await tunggu(t);
    await t.tap(find.text('Kirim pengaduan'));
    await tunggu(t, 3);
    expect(find.text('Judul minimal 5 huruf.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Judul *'), 'Lampu jalan mati');
    await t.enterText(find.widgetWithText(TextFormField, 'Isi pengaduan *'), 'Lampu jalan depan pura mati sejak seminggu.');
    await t.tap(find.text('Kirim pengaduan'));
    await tunggu(t);
    final fd = kiriman as FormData;
    expect(fd.fields.firstWhere((e) => e.key == 'judul').value, 'Lampu jalan mati');
    expect(find.text('Lampu jalan mati'), findsOneWidget);
    await t.tap(find.text('Lampu jalan mati'));
    await tunggu(t);
    expect(find.text('Terima kasih, teknisi dijadwalkan besok.'), findsOneWidget);
    await kembali(t);
    await kembali(t);

    await t.tap(find.text('Pesan').first);
    await tunggu(t);
    expect(find.text('Surat siap'), findsOneWidget);
    await t.tap(find.text('Surat siap'));
    await tunggu(t);
    expect(find.text('Surat Anda sudah bisa diunduh.'), findsOneWidget);
    await kembali(t);
    await t.tap(find.text('Tulis pesan'));
    await tunggu(t);
    await t.enterText(find.widgetWithText(TextField, 'Subjek'), 'Tanya jadwal');
    await t.enterText(find.widgetWithText(TextField, 'Pesan'), 'Kapan kantor buka hari Sabtu?');
    await t.tap(find.text('Kirim'));
    await tunggu(t);
    expect(kiriman, {'subjek': 'Tanya jadwal', 'pesan': 'Kapan kantor buka hari Sabtu?'});
  });

  testWidgets('kehadiran perangkat: lapor; profil: biodata + KK + penilaian', (t) async {
    await buka(t);
    await t.tap(find.text('Lainnya'));
    await tunggu(t);
    await t.tap(find.text('Kehadiran'));
    await tunggu(t);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.textContaining('masuk 07.55'), findsOneWidget);
    await t.tap(find.byTooltip('Laporkan'));
    await tunggu(t);
    await t.tap(find.text('Kirim laporan'));
    await tunggu(t);
    expect(server.catatan.any((o) => o.path.endsWith('/kehadiran-perangkat/4/lapor')), isTrue);
    await kembali(t);

    await t.tap(find.text('Profil').last);
    await tunggu(t);
    await t.tap(find.text('Biodata'));
    await tunggu(t);
    expect(find.text('Hindu'), findsOneWidget);
    await t.scrollUntilVisible(find.text('NI MADE SARI'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('I KETUT BUDI (saya)'), findsOneWidget);
    await kembali(t);

    await t.tap(find.text('Beri penilaian layanan'));
    await tunggu(t);
    await t.tap(find.text('Sangat Puas'));
    await tunggu(t);
    expect(kiriman, {'pilihan': 1});
  });

  testWidgets('lapak saya: daftar pelapak lalu tambah produk', (t) async {
    await buka(t);
    await t.tap(find.text('Lapak').first);
    await tunggu(t);
    await t.tap(find.text('Lapak saya'));
    await tunggu(t);
    await t.enterText(find.byType(TextField), '081234567890');
    await t.tap(find.text('Daftar sebagai pelapak'));
    await tunggu(t);
    expect(kiriman, {'telepon': '081234567890'});
    expect(find.text('Menunggu verifikasi'), findsOneWidget);

    // Pelapak aktif: tambah produk.
    lapak = {
      'terdaftar': true,
      'status': 'aktif',
      'telepon': '081234567890',
      'jumlah_produk': 0,
      'batas_per_hari': 3,
      'sisa_hari_ini': 3,
      'maks_foto': 3,
      'kategori': [
        {'id': 1, 'nama': 'Makanan'},
      ],
      'satuan': ['pcs', 'kg'],
    };
    await kembali(t);
    await t.tap(find.text('Lapak saya'));
    await tunggu(t);
    expect(find.text('Belum ada produk'), findsOneWidget);
    await t.tap(find.text('Tambah produk').first);
    await tunggu(t);
    expect(find.byType(LayarFormProduk), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Nama produk *'), 'Kopi bubuk');
    await t.tap(find.text('Kategori *'));
    await tunggu(t, 4);
    await t.tap(find.text('Makanan').last);
    await tunggu(t, 4);
    await t.enterText(find.widgetWithText(TextFormField, 'Harga *'), '45000');
    await t.enterText(find.widgetWithText(TextFormField, 'Satuan *'), 'bungkus');
    await t.ensureVisible(find.text('Simpan produk'));
    await t.tap(find.text('Simpan produk'));
    await tunggu(t);
    final fd = kiriman as FormData;
    final isi = {for (final e in fd.fields) e.key: e.value};
    expect(isi['nama'], 'Kopi bubuk');
    expect(isi['id_produk_kategori'], '1');
    expect(isi['harga'], '45000');
    expect(isi['satuan'], 'bungkus');
    expect(isi.containsKey('potongan'), isFalse);
  });
}
