/// Jawaban `GET /info`.
class InfoDesa {
  InfoDesa({
    required this.nama,
    this.kecamatan,
    this.kabupaten,
    this.provinsi,
    this.alamatKantor,
    this.telepon,
    this.email,
    this.website,
    this.kepalaDesa,
    this.logo,
    this.kantor,
    this.sebutanDesa = 'Desa',
    this.sebutanDusun = 'Dusun',
    this.versiOpensid,
    this.versiApi,
    this.suratTte = false,
    this.pilihanPenilaian = const [],
    required this.mentah,
  });

  factory InfoDesa.dariJson(Map<String, dynamic> j) {
    final d = (j['desa'] as Map?)?.cast<String, dynamic>() ?? {};
    final s = (j['server'] as Map?)?.cast<String, dynamic>() ?? {};
    final f = (j['fitur'] as Map?)?.cast<String, dynamic>() ?? {};
    return InfoDesa(
      nama: teks(d['nama']) ?? 'Desa',
      kecamatan: teks(d['kecamatan']),
      kabupaten: teks(d['kabupaten']),
      provinsi: teks(d['provinsi']),
      alamatKantor: teks(d['alamat_kantor']),
      telepon: teks(d['telepon']),
      email: teks(d['email']),
      website: teks(d['website']),
      kepalaDesa: teks(d['kepala_desa']),
      logo: teks(d['logo']),
      kantor: teks(d['kantor']),
      sebutanDesa: teks(d['sebutan_desa']) ?? 'Desa',
      sebutanDusun: teks(d['sebutan_dusun']) ?? 'Dusun',
      versiOpensid: teks(s['versi_opensid']),
      versiApi: teks(s['versi_api']),
      suratTte: f['surat_tte'] == true,
      pilihanPenilaian: [
        for (final p in (j['pilihan_penilaian'] as List? ?? const []))
          if (p is Map) (id: (p['id'] as num).toInt(), nama: '${p['nama']}'),
      ],
      mentah: j,
    );
  }

  final String nama;
  final String? kecamatan, kabupaten, provinsi, alamatKantor, telepon, email, website, kepalaDesa, logo, kantor;
  final String sebutanDesa, sebutanDusun;
  final String? versiOpensid, versiApi;
  final bool suratTte;
  final List<({int id, String nama})> pilihanPenilaian;
  final Map<String, dynamic> mentah;

  /// "Desa Kekeran" (tanpa dobel bila nama sudah memuat sebutan).
  String get namaLengkap => nama.toLowerCase().startsWith(sebutanDesa.toLowerCase()) ? nama : '$sebutanDesa $nama';

  String get wilayah => [if (kecamatan != null) 'Kec. $kecamatan', if (kabupaten != null) 'Kab. $kabupaten'].join(', ');
}

String? teks(Object? v) {
  if (v == null) return null;
  final s = '$v'.trim();
  return s.isEmpty ? null : s;
}
