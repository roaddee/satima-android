import '../core/format.dart';
import 'info_desa.dart' show teks;

double? _angka(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');

class Agenda {
  Agenda({this.waktu, this.lokasi, this.koordinator});

  static Agenda? dariJson(Object? j) {
    if (j is! Map) return null;
    return Agenda(waktu: bacaWaktu(j['waktu']), lokasi: teks(j['lokasi']), koordinator: teks(j['koordinator']));
  }

  final DateTime? waktu;
  final String? lokasi, koordinator;
}

/// Artikel ringkas/rincian (`/artikel`, `/artikel/{id}`, `/agenda`).
class Artikel {
  Artikel({
    required this.id,
    required this.judul,
    this.gambar,
    this.kategori,
    this.kategoriId,
    this.penulis,
    this.dibaca = 0,
    this.headline = false,
    this.terbit,
    this.ringkasan,
    this.url,
    this.isi,
    this.gambarLain = const [],
    this.agenda,
  });

  factory Artikel.dariJson(Map<String, dynamic> j) => Artikel(
    id: (j['id'] as num).toInt(),
    judul: teks(j['judul']) ?? '',
    gambar: teks(j['gambar']),
    kategori: teks(j['kategori']),
    kategoriId: (j['kategori_id'] as num?)?.toInt(),
    penulis: teks(j['penulis']),
    dibaca: (j['dibaca'] as num?)?.toInt() ?? 0,
    headline: j['headline'] == true,
    terbit: bacaWaktu(j['terbit']),
    ringkasan: teks(j['ringkasan']),
    url: teks(j['url']),
    isi: teks(j['isi']),
    gambarLain: [for (final g in (j['gambar_lain'] as List? ?? const [])) '$g'],
    agenda: Agenda.dariJson(j['agenda']),
  );

  final int id;
  final String judul;
  final String? gambar, kategori, penulis, ringkasan, url, isi;
  final int? kategoriId;
  final int dibaca;
  final bool headline;
  final DateTime? terbit;
  final List<String> gambarLain;
  final Agenda? agenda;
}

class Album {
  Album({required this.id, required this.nama, this.sampul, this.jumlah = 0});

  factory Album.dariJson(Map<String, dynamic> j) => Album(
    id: (j['id'] as num).toInt(),
    nama: teks(j['nama']) ?? 'Album',
    sampul: teks(j['sampul']),
    jumlah: (j['jumlah'] as num?)?.toInt() ?? 0,
  );

  final int id;
  final String nama;
  final String? sampul;
  final int jumlah;
}

class Foto {
  Foto({required this.id, this.nama, this.gambar, this.kecil});

  factory Foto.dariJson(Map<String, dynamic> j) => Foto(
    id: (j['id'] as num).toInt(),
    nama: teks(j['nama']),
    gambar: teks(j['gambar']),
    kecil: teks(j['kecil']) ?? teks(j['gambar']),
  );

  final int id;
  final String? nama, gambar, kecil;
}

class PerangkatDesa {
  PerangkatDesa({
    required this.id,
    required this.nama,
    this.jabatan,
    this.tupoksi,
    this.foto,
    this.mediaSosial = const {},
    this.statusKehadiran,
    this.jamMasuk,
    this.hariLibur = false,
  });

  factory PerangkatDesa.dariJson(Map<String, dynamic> j) {
    final ms = <String, String>{};
    var m = j['media_sosial'];
    if (m is Map) {
      m.forEach((k, v) {
        final s = teks(v);
        if (s != null) ms['$k'] = s;
      });
    }
    final k = j['kehadiran'] is Map ? (j['kehadiran'] as Map) : null;
    return PerangkatDesa(
      id: (j['id'] as num?)?.toInt() ?? 0,
      nama: teks(j['nama']) ?? '-',
      jabatan: teks(j['jabatan']),
      tupoksi: teks(j['tupoksi']),
      foto: teks(j['foto']),
      mediaSosial: ms,
      statusKehadiran: teks(j['status_kehadiran']),
      jamMasuk: teks(k?['jam_masuk']),
      hariLibur: j['hari_libur'] == true,
    );
  }

  final int id;
  final String nama;
  final String? jabatan, tupoksi, foto, statusKehadiran, jamMasuk;
  final Map<String, String> mediaSosial;
  final bool hariLibur;

  bool get hadir => (statusKehadiran ?? '').toLowerCase() == 'hadir';
}

class Dokumentasi {
  Dokumentasi({this.persentase, this.keterangan, this.gambar, this.tanggal});
  final String? persentase, keterangan, gambar;
  final DateTime? tanggal;
}

class Pembangunan {
  Pembangunan({
    required this.id,
    required this.judul,
    this.lokasi,
    this.tahun,
    this.anggaran,
    this.sumberDana,
    this.pelaksana,
    this.progres,
    this.foto,
    this.keterangan,
    this.volume,
    this.waktu,
    this.manfaat,
    this.sifatProyek,
    this.realisasi,
    this.sumberBiaya = const {},
    this.lat,
    this.lng,
    this.dokumentasi = const [],
  });

  factory Pembangunan.dariJson(Map<String, dynamic> j) {
    final sb = <String, double>{};
    if (j['sumber_biaya'] is Map) {
      (j['sumber_biaya'] as Map).forEach((k, v) {
        final n = _angka(v);
        if (n != null && n > 0) sb['$k'] = n;
      });
    }
    return Pembangunan(
      id: (j['id'] as num).toInt(),
      judul: teks(j['judul']) ?? '-',
      lokasi: teks(j['lokasi']),
      tahun: (j['tahun_anggaran'] as num?)?.toInt(),
      anggaran: _angka(j['anggaran']),
      sumberDana: teks(j['sumber_dana']),
      pelaksana: teks(j['pelaksana']),
      progres: teks(j['progres']),
      foto: teks(j['foto']),
      keterangan: teks(j['keterangan']),
      volume: teks(j['volume']),
      waktu: teks(j['waktu']),
      manfaat: teks(j['manfaat']),
      sifatProyek: teks(j['sifat_proyek']),
      realisasi: _angka(j['realisasi_anggaran']),
      sumberBiaya: sb,
      lat: _angka(j['lat']),
      lng: _angka(j['lng']),
      dokumentasi: [
        for (final d in (j['dokumentasi'] as List? ?? const []))
          if (d is Map)
            Dokumentasi(
              persentase: teks(d['persentase']),
              keterangan: teks(d['keterangan']),
              gambar: teks(d['gambar']),
              tanggal: bacaWaktu(d['tanggal']),
            ),
      ],
    );
  }

  final int id;
  final String judul;
  final String? lokasi, sumberDana, pelaksana, progres, foto, keterangan, volume, waktu, manfaat, sifatProyek;
  final int? tahun;
  final double? anggaran, realisasi, lat, lng;
  final Map<String, double> sumberBiaya;
  final List<Dokumentasi> dokumentasi;

  /// "75%" / "75" -> 0.75
  double get persen {
    final n = double.tryParse((progres ?? '').replaceAll(RegExp(r'[^0-9.,]'), '').replaceAll(',', '.'));
    return n == null ? 0 : (n / 100).clamp(0, 1).toDouble();
  }
}

class Produk {
  Produk({
    required this.id,
    required this.nama,
    this.kategori,
    this.harga,
    this.hargaAkhir,
    this.potongan,
    this.satuan,
    this.deskripsi,
    this.foto = const [],
    this.pelapak,
    this.telepon,
    this.lat,
    this.lng,
  });

  factory Produk.dariJson(Map<String, dynamic> j) {
    final p = j['potongan'];
    return Produk(
      id: (j['id'] as num).toInt(),
      nama: teks(j['nama']) ?? '-',
      kategori: teks(j['kategori']),
      harga: _angka(j['harga']),
      hargaAkhir: _angka(j['harga_akhir']),
      potongan: p is Map ? (p['tipe'] == 'persen' ? '-${_angka(p['nilai'])?.round()}%' : '-${rupiah(_angka(p['nilai']))}') : null,
      satuan: teks(j['satuan']),
      deskripsi: teks(j['deskripsi']),
      foto: [for (final f in (j['foto'] as List? ?? const [])) '$f'],
      pelapak: teks(j['pelapak']),
      telepon: teks(j['telepon']),
      lat: _angka(j['lat']),
      lng: _angka(j['lng']),
    );
  }

  final int id;
  final String nama;
  final String? kategori, potongan, satuan, deskripsi, pelapak, telepon;
  final double? harga, hargaAkhir, lat, lng;
  final List<String> foto;

  bool get diskon => potongan != null && hargaAkhir != null && harga != null && hargaAkhir! < harga!;
}

class Kategori {
  Kategori(this.id, this.nama);
  factory Kategori.dariJson(Map<String, dynamic> j) =>
      Kategori((j['id'] as num).toInt(), teks(j['nama']) ?? teks(j['kategori']) ?? '-');
  final int id;
  final String nama;
}

/// Nomor HP Indonesia untuk wa.me: 0812.. -> 62812..
String? nomorWa(String? hp) {
  if (hp == null) return null;
  var s = hp.replaceAll(RegExp(r'[^0-9]'), '');
  if (s.isEmpty) return null;
  if (s.startsWith('0')) s = '62${s.substring(1)}';
  if (s.startsWith('8')) s = '62$s';
  return s;
}
