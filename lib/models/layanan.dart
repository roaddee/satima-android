import '../core/format.dart';
import 'info_desa.dart' show teks;

double? _angka(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
int? _bulat(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

/// Program bantuan yang diterima warga (`GET /warga/bantuan`).
class Bantuan {
  Bantuan({
    required this.id,
    required this.nama,
    this.keterangan,
    this.sasaran,
    this.asalDana,
    this.mulai,
    this.selesai,
    this.aktif = false,
    this.nomorKartu,
    this.namaKartu,
    this.nikKartu,
    this.alamatKartu,
    this.bisaDiunduh = false,
  });

  factory Bantuan.dariJson(Map<String, dynamic> j) {
    final k = j['kartu'] is Map ? (j['kartu'] as Map) : const {};
    return Bantuan(
      id: (j['id'] as num).toInt(),
      nama: teks(j['nama']) ?? 'Program bantuan',
      keterangan: teks(j['keterangan']),
      sasaran: teks(j['sasaran']),
      asalDana: teks(j['asal_dana']),
      mulai: bacaWaktu(j['mulai']),
      selesai: bacaWaktu(j['selesai']),
      aktif: j['aktif'] == true,
      nomorKartu: teks(k['nomor']),
      namaKartu: teks(k['nama']),
      nikKartu: teks(k['nik']),
      alamatKartu: teks(k['alamat']),
      bisaDiunduh: k['bisa_diunduh'] == true,
    );
  }

  final int id;
  final String nama;
  final String? keterangan, sasaran, asalDana, nomorKartu, namaKartu, nikKartu, alamatKartu;
  final DateTime? mulai, selesai;
  final bool aktif, bisaDiunduh;

  String get labelSasaran => switch (sasaran) {
    'penduduk' => 'Perorangan',
    'keluarga' => 'Keluarga',
    'rumah_tangga' => 'Rumah tangga',
    _ => 'Kelompok',
  };
}

class Tanggapan {
  Tanggapan({this.nama, this.isi, this.waktu});
  final String? nama, isi;
  final DateTime? waktu;
}

/// Pengaduan warga (`/warga/pengaduan`).
class Pengaduan {
  Pengaduan({
    required this.id,
    required this.judul,
    this.status = 1,
    this.statusLabel,
    this.jumlahTanggapan = 0,
    this.dibuat,
    this.isi,
    this.foto,
    this.tanggapan = const [],
  });

  factory Pengaduan.dariJson(Map<String, dynamic> j) => Pengaduan(
    id: (j['id'] as num).toInt(),
    judul: teks(j['judul']) ?? '-',
    status: _bulat(j['status']) ?? 1,
    statusLabel: teks(j['status_label']),
    jumlahTanggapan: _bulat(j['jumlah_tanggapan']) ?? 0,
    dibuat: bacaWaktu(j['dibuat']),
    isi: teks(j['isi']),
    foto: teks(j['foto']),
    tanggapan: [
      for (final t in (j['tanggapan'] as List? ?? const []))
        if (t is Map) Tanggapan(nama: teks(t['nama']), isi: teks(t['isi']), waktu: bacaWaktu(t['waktu'])),
    ],
  );

  final int id;
  final String judul;
  final int status, jumlahTanggapan;
  final String? statusLabel, isi, foto;
  final DateTime? dibuat;
  final List<Tanggapan> tanggapan;

  String get label => statusLabel ?? switch (status) {
    2 => 'Diproses',
    3 => 'Selesai',
    _ => 'Menunggu',
  };
}

/// Pesan Layanan Mandiri (`/warga/pesan`).
class Pesan {
  Pesan({required this.id, required this.subjek, this.kotak = 'masuk', this.pengirim, this.dibaca = true, this.waktu, this.cuplikan, this.isi});

  factory Pesan.dariJson(Map<String, dynamic> j) => Pesan(
    id: '${j['id']}',
    subjek: teks(j['subjek']) ?? '(tanpa subjek)',
    kotak: teks(j['kotak']) ?? 'masuk',
    pengirim: teks(j['pengirim']),
    dibaca: j['dibaca'] != false,
    waktu: bacaWaktu(j['waktu']),
    cuplikan: teks(j['cuplikan']),
    isi: teks(j['isi']),
  );

  final String id, subjek, kotak;
  final String? pengirim, cuplikan, isi;
  final bool dibaca;
  final DateTime? waktu;
}

/// Kehadiran perangkat untuk warga (`/warga/kehadiran-perangkat`).
class KehadiranPerangkat {
  KehadiranPerangkat({
    required this.id,
    required this.nama,
    this.jabatan,
    this.foto,
    this.status,
    this.jamMasuk,
    this.jamKeluar,
    this.sudahDilaporkan = false,
    this.bisaDilaporkan = false,
  });

  factory KehadiranPerangkat.dariJson(Map<String, dynamic> j) => KehadiranPerangkat(
    id: (j['id'] as num).toInt(),
    nama: teks(j['nama']) ?? '-',
    jabatan: teks(j['jabatan']),
    foto: teks(j['foto']),
    status: teks(j['status_kehadiran']),
    jamMasuk: teks(j['jam_masuk']),
    jamKeluar: teks(j['jam_keluar']),
    sudahDilaporkan: j['sudah_dilaporkan'] == true,
    bisaDilaporkan: j['bisa_dilaporkan'] == true,
  );

  final int id;
  final String nama;
  final String? jabatan, foto, status, jamMasuk, jamKeluar;
  final bool sudahDilaporkan, bisaDilaporkan;

  bool get hadir => (status ?? '').toLowerCase() == 'hadir';
}

/// Status lapak warga (`GET /warga/lapak`).
class LapakSaya {
  LapakSaya({
    this.terdaftar = false,
    this.status,
    this.telepon,
    this.jumlahProduk = 0,
    this.batasPerHari = 0,
    this.sisaHariIni = 0,
    this.maksFoto = 3,
    this.kategori = const [],
    this.satuan = const [],
  });

  factory LapakSaya.dariJson(Map<String, dynamic> j) => LapakSaya(
    terdaftar: j['terdaftar'] == true,
    status: teks(j['status']),
    telepon: teks(j['telepon']),
    jumlahProduk: _bulat(j['jumlah_produk']) ?? 0,
    batasPerHari: _bulat(j['batas_per_hari']) ?? 0,
    sisaHariIni: _bulat(j['sisa_hari_ini']) ?? 0,
    maksFoto: _bulat(j['maks_foto']) ?? 3,
    kategori: [
      for (final k in (j['kategori'] as List? ?? const []))
        if (k is Map) (id: (k['id'] as num).toInt(), nama: teks(k['nama']) ?? '-'),
    ],
    satuan: [for (final s in (j['satuan'] as List? ?? const [])) '$s'],
  );

  final bool terdaftar;
  final String? status, telepon;
  final int jumlahProduk, batasPerHari, sisaHariIni, maksFoto;
  final List<({int id, String nama})> kategori;
  final List<String> satuan;

  bool get aktif => status == 'aktif';
}

/// Produk milik warga (`/warga/lapak/produk`).
class ProdukSaya {
  ProdukSaya({
    required this.id,
    required this.nama,
    this.kategori,
    this.kategoriId,
    this.harga,
    this.hargaAkhir,
    this.tipePotongan,
    this.potongan,
    this.satuan,
    this.deskripsi,
    this.status,
    this.foto = const [],
  });

  factory ProdukSaya.dariJson(Map<String, dynamic> j) {
    final p = j['potongan'];
    return ProdukSaya(
      id: (j['id'] as num).toInt(),
      nama: teks(j['nama']) ?? '-',
      kategori: teks(j['kategori']),
      kategoriId: _bulat(j['kategori_id']),
      harga: _angka(j['harga']),
      hargaAkhir: _angka(j['harga_akhir']),
      tipePotongan: p is Map ? (p['tipe'] == 'persen' ? 1 : 2) : null,
      potongan: p is Map ? _angka(p['nilai'])?.round() : null,
      satuan: teks(j['satuan']),
      deskripsi: teks(j['deskripsi']),
      status: teks(j['status']),
      foto: [
        for (final f in (j['foto'] as List? ?? const []))
          if (f is Map) (nama: '${f['nama']}', url: teks(f['url'])) else (nama: '$f', url: '$f'),
      ],
    );
  }

  final int id;
  final String nama;
  final String? kategori, satuan, deskripsi, status;
  final int? kategoriId, tipePotongan, potongan;
  final double? harga, hargaAkhir;
  final List<({String nama, String? url})> foto;

  /// Status produk dari server: 1/aktif, 0/menunggu.
  bool get aktif => status == '1' || status == 'aktif';
}

/// Biodata warga (`GET /warga/profil`).
class Biodata {
  Biodata(this.j);

  final Map<String, dynamic> j;

  String? operator [](String k) => teks(j[k]);

  List<Map<String, dynamic>> get anggota => [
    for (final a in (j['anggota_keluarga'] as List? ?? const []))
      if (a is Map) a.cast<String, dynamic>(),
  ];

  List<Map<String, dynamic>> get kelompok => [
    for (final a in (j['kelompok'] as List? ?? const []))
      if (a is Map) a.cast<String, dynamic>(),
  ];
}
