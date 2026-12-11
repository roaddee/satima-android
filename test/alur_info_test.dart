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

Map<String, dynamic> artikel(int id, String judul, {int kategori = 1, bool headline = false}) => {
  'id': id,
  'judul': judul,
  'ringkasan': 'Ringkasan $judul',
  'gambar': null,
  'kategori': kategori == 1 ? 'Berita Desa' : 'Budaya',
  'kategori_id': kategori,
  'penulis': 'Admin',
  'dibaca': 42,
  'headline': headline,
  'terbit': '2026-12-10T09:00:00+08:00',
  'url': 'http://desa.test/artikel/$id',
};

Map<String, dynamic> halaman(List<Object> item) => {
  'data': {'item': item, 'halaman': 1, 'per_halaman': 10, 'total': item.length},
};

void main() {
  late ServerTiruan server;

  setUp(() {
    server = ServerTiruan()
      ..atur('GET /info', 200, infoContoh())
      ..atur('GET /auth/saya', 200, {
        'data': {'tipe': 'warga', 'nama': 'I KETUT BUDI', 'nik': '5103020000000003', 'peran': ['warga']},
      })
      ..atur('GET /warga/permohonan', 200, {'data': []})
      ..atur('GET /artikel/kategori', 200, {
        'data': [
          {'id': 1, 'nama': 'Berita Desa'},
          {'id': 2, 'nama': 'Budaya'},
        ],
      })
      ..atur('GET /artikel/5', 200, {
        'data': {
          ...artikel(5, 'Ngaben massal Banjar Kaja', kategori: 2),
          'isi': '<p>Upacara berjalan <b>lancar</b> dan khidmat.</p>',
          'gambar_lain': [],
        },
      })
      ..atur('GET /agenda', 200, halaman([
        {
          ...artikel(9, 'Rapat paruman desa'),
          'agenda': {'waktu': '2026-12-20T19:00:00+08:00', 'lokasi': 'Balai Banjar Kaja', 'koordinator': 'Kelian'},
        },
      ]))
      ..atur('GET /galeri', 200, halaman([
        {'id': 3, 'nama': 'Lomba ogoh-ogoh', 'sampul': null, 'jumlah': 2},
      ]))
      ..atur('GET /galeri/3', 200, halaman([
        {'id': 31, 'nama': 'Foto 1', 'gambar': null},
        {'id': 32, 'nama': 'Foto 2', 'gambar': null},
      ]))
      ..atur('GET /perangkat', 200, {
        'data': [
          {'id': 1, 'nama': 'I Made Perbekel', 'jabatan': 'Perbekel', 'status_kehadiran': 'hadir', 'tupoksi': 'Memimpin desa.'},
          {'id': 2, 'nama': 'Ni Luh Sekdes', 'jabatan': 'Sekretaris Desa', 'status_kehadiran': null},
        ],
      })
      ..atur('GET /pembangunan', 200, halaman([
        {
          'id': 4,
          'judul': 'Pengaspalan jalan banjar',
          'lokasi': 'Banjar Kelod',
          'tahun_anggaran': 2026,
          'anggaran': 150000000,
          'sumber_dana': 'Dana Desa',
          'progres': '60%',
          'foto': null,
        },
      ]))
      ..atur('GET /pembangunan/4', 200, {
        'data': {
          'id': 4,
          'judul': 'Pengaspalan jalan banjar',
          'lokasi': 'Banjar Kelod',
          'tahun_anggaran': 2026,
          'anggaran': 150000000,
          'sumber_dana': 'Dana Desa',
          'pelaksana': 'TPK Desa',
          'progres': '60%',
          'volume': '300 m',
          'sumber_biaya': {'Dana Desa': 150000000, 'Swadaya': 0},
          'dokumentasi': [],
        },
      })
      ..atur('GET /lapak/kategori', 200, {
        'data': [
          {'id': 1, 'nama': 'Makanan'},
          {'id': 2, 'nama': 'Kerajinan'},
        ],
      });
    server.rute['GET /artikel'] = (o) {
      final q = o.queryParameters;
      if ('${q['headline']}' == '1') return (200, halaman([artikel(5, 'Ngaben massal Banjar Kaja', kategori: 2, headline: true)]));
      if ('${q['kategori']}' == '2') return (200, halaman([artikel(5, 'Ngaben massal Banjar Kaja', kategori: 2)]));
      return (200, halaman([artikel(5, 'Ngaben massal Banjar Kaja', kategori: 2), artikel(6, 'Posyandu balita bulan Desember')]));
    };
    server.rute['GET /lapak/produk'] = (o) {
      final semua = [
        {
          'id': 11,
          'nama': 'Kopi bubuk Kekeran',
          'kategori': 'Makanan',
          'harga': 50000,
          'harga_akhir': 45000,
          'potongan': {'tipe': 'persen', 'nilai': 10},
          'satuan': 'bungkus',
          'deskripsi': 'Kopi robusta sangrai.',
          'foto': [],
          'pelapak': 'Ni Kadek Ayu',
          'telepon': '081234567890',
        },
        {'id': 12, 'nama': 'Anyaman bambu', 'kategori': 'Kerajinan', 'harga': 75000, 'harga_akhir': 75000, 'foto': [], 'pelapak': 'I Wayan'},
      ];
      final k = o.queryParameters['kategori'];
      return (200, halaman([for (final p in semua) if (k == null || (k == 2) == (p['kategori'] == 'Kerajinan')) p]));
    };
  });

  Future<void> buka(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 740));
    final simpan = PenyimpananMemori({
      'sambutan': '1',
      'alamat': 'http://desa.test',
      'info': '{"desa":{"nama":"Kekeran"},"server":{},"fitur":{"surat_tte":true}}',
      'token': 'penuh',
      'akun': '{"tipe":"warga","nama":"I KETUT BUDI","nik":"5103020000000003","peran":["warga"]}',
    });
    final sesi = Sesi(penyimpanan: simpan, buatDio: () => Dio()..httpClientAdapter = server);
    await sesi.mulai();
    await t.pumpWidget(SatimaApp(sesi: sesi));
    await tunggu(t);
  }

  testWidgets('tab Kabar: sorotan, filter kategori, baca artikel', (t) async {
    await buka(t);
    await t.tap(find.text('Kabar').last);
    await tunggu(t);
    expect(find.text('Kabar Desa'), findsOneWidget);
    expect(find.text('Sorotan'), findsOneWidget);
    expect(find.text('Posyandu balita bulan Desember'), findsOneWidget);

    await t.tap(find.text('Budaya').first);
    await tunggu(t);
    expect(find.text('Posyandu balita bulan Desember'), findsNothing);

    await t.tap(find.text('Ngaben massal Banjar Kaja').last);
    await tunggu(t, 20);
    expect(find.textContaining('khidmat', findRichText: true), findsOneWidget);
  });

  testWidgets('pintasan Kabar: agenda, galeri, perangkat, pembangunan', (t) async {
    await buka(t);
    await t.tap(find.text('Kabar').last);
    await tunggu(t);

    await t.tap(find.text('Agenda').last);
    await tunggu(t);
    expect(find.text('Rapat paruman desa'), findsOneWidget);
    expect(find.text('Balai Banjar Kaja'), findsOneWidget);
    await t.pageBack();
    await tunggu(t);

    await t.tap(find.text('Galeri').last);
    await tunggu(t);
    await t.tap(find.text('Lomba ogoh-ogoh'));
    await tunggu(t);
    expect(server.catatan.any((o) => o.path.endsWith('/galeri/3')), isTrue);
    await t.pageBack();
    await tunggu(t);
    await t.pageBack();
    await tunggu(t);

    await t.tap(find.text('Perangkat').last);
    await tunggu(t);
    expect(find.text('I Made Perbekel'), findsOneWidget);
    await t.pageBack();
    await tunggu(t);

    await t.tap(find.text('Pembangunan').last);
    await tunggu(t);
    expect(find.text('Pengaspalan jalan banjar'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    await t.tap(find.text('Pengaspalan jalan banjar'));
    await tunggu(t, 20);
    expect(find.text('TPK Desa'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Rincian sumber biaya'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Swadaya'), findsNothing); // biaya nol disembunyikan
  });

  testWidgets('lapak dari Beranda: filter kategori, rincian produk & tombol WhatsApp', (t) async {
    await buka(t);
    await t.tap(find.text('Lapak').first);
    await tunggu(t);
    expect(find.text('Kopi bubuk Kekeran'), findsOneWidget);
    expect(find.text('-10%'), findsOneWidget);

    await t.tap(find.text('Kerajinan'));
    await tunggu(t);
    expect(find.text('Kopi bubuk Kekeran'), findsNothing);
    expect(find.text('Anyaman bambu'), findsOneWidget);

    await t.tap(find.text('Semua'));
    await tunggu(t);
    await t.tap(find.text('Kopi bubuk Kekeran'));
    await tunggu(t, 20);
    expect(find.text('Pesan lewat WhatsApp'), findsOneWidget);
    expect(find.text('Ni Kadek Ayu'), findsOneWidget);
    expect(find.text('/ bungkus'), findsOneWidget);
  });
}
