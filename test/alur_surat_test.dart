import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:satima/app.dart';
import 'package:satima/core/penyimpanan.dart';
import 'package:satima/core/sesi.dart';
import 'package:satima/ui/layar/warga/surat/form_permohonan.dart';

import 'server_tiruan.dart';

Future<void> tunggu(WidgetTester t, [int kali = 12]) async {
  for (var i = 0; i < kali; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Map<String, dynamic> permohonan({
  int status = 1,
  int langkah = 1,
  bool batal = true,
  String surat = 'Surat Keterangan Usaha',
}) => {
  'id': 7,
  'jalur': 'tte',
  'surat_tte_id': 30,
  'surat': surat,
  'format_surat_id': 3,
  'status': status,
  'status_label': 'Sedang Diperiksa',
  'tahap': 'menunggu_kadus',
  'posisi': {'label': 'Di Kepala Dusun', 'langkah': langkah, 'keterangan': 'Menunggu verifikasi Kadus Banjar Kaja.'},
  'dusun': 'Banjar Kaja',
  'bisa_dibatalkan': batal,
  'bisa_diperbaiki': status == 0,
  'bisa_diunduh': false,
  'diajukan': '2026-12-11T08:00:00+08:00',
};

void main() {
  late ServerTiruan server;
  late PenyimpananMemori simpan;
  late List<Map<String, dynamic>> daftar;
  Map<String, dynamic>? terkirim;
  var dibatalkan = false;

  setUp(() {
    daftar = [];
    terkirim = null;
    dibatalkan = false;
    simpan = PenyimpananMemori({
      'sambutan': '1',
      'alamat': 'http://desa.test',
      'info': '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{"surat_tte":true}}',
      'token': 'penuh',
      'akun': '{"tipe":"warga","nama":"I KETUT BUDI","nik":"5103020000000003","peran":["warga"]}',
    });
    server = ServerTiruan()
      ..atur('GET /info', 200, infoContoh())
      ..atur('GET /auth/saya', 200, {
        'data': {
          'tipe': 'warga',
          'nama': 'I KETUT BUDI',
          'nik': '5103020000000003',
          'peran': ['warga'],
        },
      })
      ..atur('GET /artikel', 200, {
        'data': {'item': [], 'total': 0},
      })
      ..atur('GET /warga/surat', 200, {
        'data': [
          {
            'id': 12,
            'surat': 'Surat Keterangan Domisili',
            'nomor': '470/12/KKR/2026',
            'tanggal_tte': '2026-12-01',
            'diunduh': false,
          },
        ],
      })
      ..atur('GET /warga/format', 200, {
        'data': [
          {
            'id': 3,
            'nama': 'Surat Keterangan Usaha',
            'jalur': 'tte',
            'isian': [
              {'kunci': 'nama_usaha', 'label': 'Nama Usaha', 'tipe': 'text', 'wajib': true},
              {
                'kunci': 'dusun_lokasi_usaha',
                'label': 'Dusun Lokasi Usaha',
                'tipe': 'select-otomatis',
                'wajib': true,
                'pilihan': ['KAJA', 'KELOD'],
              },
              {'kunci': 'mulai_usaha', 'label': 'Mulai Usaha', 'tipe': 'date', 'wajib': false},
            ],
            'syarat': [
              {'id': 2, 'nama': 'Kartu Tanda Penduduk'},
            ],
          },
          {'id': 4, 'nama': 'Surat Keterangan Kelakuan Baik', 'jalur': 'biasa', 'isian': [], 'syarat': []},
        ],
      })
      ..atur('GET /warga/dokumen', 200, {
        'data': [
          {
            'id': 15,
            'nama': 'KTP Budi',
            'syarat_id': 2,
            'syarat': 'Kartu Tanda Penduduk',
            'jenis_berkas': 'jpg',
            'bisa_diubah': true,
          },
        ],
      });
    server.rute['GET /warga/permohonan'] = (_) => (200, {'data': daftar});
    server.rute['POST /warga/permohonan'] = (o) {
      terkirim = (o.data as Map).cast<String, dynamic>();
      final isian = terkirim!['isian'] as Map;
      if ((isian['nama_usaha'] as String).isEmpty) {
        return (
          422,
          {
            'message': 'Isian belum lengkap.',
            'errors': {
              'nama_usaha': ['Nama Usaha wajib diisi.'],
            },
          },
        );
      }
      daftar = [permohonan()];
      return (201, {'data': permohonan()});
    };
    server.rute['GET /warga/permohonan/7'] = (_) => (
      200,
      {
        'data': {
          ...(dibatalkan ? permohonan(status: 5, langkah: 0, batal: false) : permohonan()),
          'isian': {'nama_usaha': 'Warung Kopi Budi', 'dusun_lokasi_usaha': 'KAJA'},
          'syarat': [
            {'id': 2, 'nama': 'Kartu Tanda Penduduk', 'dokumen_id': 15, 'dokumen': 'KTP Budi', 'bukti_fisik': false},
          ],
          'riwayat': [
            {'aksi': 'ajukan', 'ke': 'menunggu_kadus', 'waktu': '2026-12-11T08:00:00+08:00'},
          ],
        },
      },
    );
    server.rute['POST /warga/permohonan/7/batal'] = (_) {
      dibatalkan = true;
      return (200, {'data': permohonan(status: 5, langkah: 0, batal: false)});
    };
  });

  Future<void> buka(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    final sesi = Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server);
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
  }

  testWidgets('ajukan surat TTE: isian -> syarat -> kirim -> sukses -> daftar -> rincian -> batalkan', (t) async {
    await buka(t);
    // Beranda tanpa permohonan: kartu ajakan.
    expect(find.text('Butuh surat keterangan?'), findsOneWidget);

    await t.tap(find.text('Surat').last);
    await tunggu(t);
    expect(find.text('Belum ada permohonan'), findsOneWidget);

    await t.tap(find.text('Ajukan surat'));
    await tunggu(t);
    expect(find.text('Surat Keterangan Kelakuan Baik'), findsOneWidget);

    // Cari.
    await t.enterText(find.byType(TextField), 'usaha');
    await tunggu(t, 3);
    expect(find.text('Surat Keterangan Kelakuan Baik'), findsNothing);
    await t.tap(find.text('Surat Keterangan Usaha'));
    await tunggu(t);

    // Langkah isian: validasi wajib.
    await t.tap(find.text('Lanjut'));
    await tunggu(t, 3);
    expect(find.text('Nama Usaha wajib diisi.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Nama Usaha *'), 'Warung Kopi Budi');
    await t.tap(find.text('Dusun Lokasi Usaha *'));
    await tunggu(t, 4);
    await t.tap(find.text('KAJA').last);
    await tunggu(t, 4);
    await t.tap(find.text('Lanjut'));
    await tunggu(t);

    // Langkah syarat: pilih KTP yang sudah ada.
    expect(find.text('Kartu Tanda Penduduk'), findsOneWidget);
    await t.tap(find.text('KTP Budi'));
    await tunggu(t, 3);
    await t.tap(find.text('Lanjut'));
    await tunggu(t);

    // Langkah kirim: no HP wajib.
    await t.tap(find.text('Kirim permohonan'));
    await tunggu(t, 3);
    expect(find.textContaining('Isi nomor HP'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Nomor HP / WhatsApp aktif *'), '081234567890');
    await t.tap(find.text('Kirim permohonan'));
    await tunggu(t, 20);

    expect(terkirim!['format_surat_id'], 3);
    expect(terkirim!['isian'], {'nama_usaha': 'Warung Kopi Budi', 'dusun_lokasi_usaha': 'KAJA', 'mulai_usaha': ''});
    expect(terkirim!['syarat'], {'2': 15});
    expect(terkirim!['no_hp_aktif'], '081234567890');
    expect(simpan.isi['no_hp'], '081234567890');

    expect(find.text('Permohonan terkirim!'), findsOneWidget);
    await t.tap(find.text('Lihat surat saya'));
    await tunggu(t, 20);

    // Kembali di tab Surat: permohonan tampil.
    expect(find.text('Sedang diproses'), findsOneWidget);
    expect(find.text('Di Kepala Dusun'), findsOneWidget);

    await t.tap(find.text('Surat Keterangan Usaha'));
    await tunggu(t, 20);
    expect(find.text('Menunggu verifikasi Kadus Banjar Kaja.'), findsOneWidget);
    expect(find.text('Verifikasi Kepala Dusun'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Warung Kopi Budi'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Nama Usaha'), findsOneWidget);

    await t.scrollUntilVisible(find.text('Batalkan permohonan'), -200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Batalkan permohonan'));
    await tunggu(t, 4);
    await t.tap(find.text('Ya, batalkan'));
    await tunggu(t, 10);
    expect(dibatalkan, isTrue);
    expect(find.text('Batalkan permohonan'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('galat isian dari server membawa kembali ke langkah isian', (t) async {
    await buka(t);
    await t.tap(find.text('Surat').last);
    await tunggu(t);
    await t.tap(find.text('Ajukan surat'));
    await tunggu(t);
    await t.tap(find.text('Surat Keterangan Usaha'));
    await tunggu(t);
    // Isi spasi saja (lolos validasi lokal? tidak: kosong). Pakai format tanpa wajib lewat server: kirim nama kosong.
    await t.enterText(find.widgetWithText(TextFormField, 'Nama Usaha *'), 'x');
    await t.tap(find.text('Dusun Lokasi Usaha *'));
    await tunggu(t, 4);
    await t.tap(find.text('KELOD').last);
    await tunggu(t, 4);
    await t.tap(find.text('Lanjut'));
    await tunggu(t);
    await t.tap(find.text('Lanjut'));
    await tunggu(t);
    server.rute['POST /warga/permohonan'] = (_) => (
      422,
      {
        'message': 'Isian belum lengkap.',
        'errors': {
          'nama_usaha': ['Nama usaha terlalu pendek.'],
        },
      },
    );
    await t.enterText(find.widgetWithText(TextFormField, 'Nomor HP / WhatsApp aktif *'), '081234567890');
    await t.tap(find.text('Kirim permohonan'));
    await tunggu(t, 12);
    expect(find.text('Nama usaha terlalu pendek.'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
  });

  testWidgets('tab surat ber-TTE menampilkan nomor dan tombol unduh', (t) async {
    await buka(t);
    await t.tap(find.text('Surat').last);
    await tunggu(t);
    await t.tap(find.text('Surat ber-TTE'));
    await tunggu(t);
    expect(find.text('Surat Keterangan Domisili'), findsOneWidget);
    expect(find.text('No. 470/12/KKR/2026'), findsOneWidget);
    expect(find.text('Unduh PDF'), findsOneWidget);
  });

  testWidgets('dokumen saya tampil dari layanan Dokumen', (t) async {
    await buka(t);
    await t.tap(find.text('Dokumen'));
    await tunggu(t);
    expect(find.text('Dokumen Saya'), findsOneWidget);
    expect(find.text('KTP Budi'), findsOneWidget);
    await t.tap(find.text('KTP Budi'));
    await tunggu(t, 4);
    expect(find.text('Lihat berkas'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
  });

  test('format tanggal isian', () {
    expect(tanggalIsian(DateTime(2026, 3, 5)), '05-03-2026');
    expect(bacaTanggalIsian('05-03-2026'), DateTime(2026, 3, 5));
    expect(bacaTanggalIsian('kosong'), isNull);
  });
}
