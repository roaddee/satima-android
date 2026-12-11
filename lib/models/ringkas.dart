import '../core/format.dart';
import 'info_desa.dart' show teks;

/// Ringkasan permohonan surat warga (`GET /warga/permohonan`).
class PermohonanRingkas {
  PermohonanRingkas({
    required this.id,
    required this.surat,
    required this.jalurTte,
    required this.status,
    this.statusLabel,
    this.posisiLabel,
    this.posisiKeterangan,
    this.langkah = 0,
    this.bisaDiunduh = false,
    this.bisaDiperbaiki = false,
    this.diajukan,
  });

  factory PermohonanRingkas.dariJson(Map<String, dynamic> j) {
    final posisi = (j['posisi'] as Map?)?.cast<String, dynamic>() ?? {};
    return PermohonanRingkas(
      id: (j['id'] as num).toInt(),
      surat: teks(j['surat']) ?? 'Surat',
      jalurTte: j['jalur'] == 'tte',
      status: (j['status'] as num?)?.toInt() ?? 0,
      statusLabel: teks(j['status_label']),
      posisiLabel: teks(posisi['label']),
      posisiKeterangan: teks(posisi['keterangan']),
      langkah: (posisi['langkah'] as num?)?.toInt() ?? 0,
      bisaDiunduh: j['bisa_diunduh'] == true,
      bisaDiperbaiki: j['bisa_diperbaiki'] == true,
      diajukan: bacaWaktu(j['diajukan']),
    );
  }

  final int id;
  final String surat;
  final bool jalurTte;
  final int status;
  final String? statusLabel, posisiLabel, posisiKeterangan;
  final int langkah;
  final bool bisaDiunduh, bisaDiperbaiki;
  final DateTime? diajukan;

  /// Masih berjalan (belum selesai diambil / dibatalkan).
  bool get aktif => status <= 3 && langkah != 0;
}

/// Ringkasan artikel (`GET /artikel`).
class ArtikelRingkas {
  ArtikelRingkas({required this.id, required this.judul, this.gambar, this.kategori, this.terbit, this.ringkasan});

  factory ArtikelRingkas.dariJson(Map<String, dynamic> j) => ArtikelRingkas(
    id: (j['id'] as num).toInt(),
    judul: teks(j['judul']) ?? '',
    gambar: teks(j['gambar']),
    kategori: teks(j['kategori']),
    terbit: bacaWaktu(j['terbit']),
    ringkasan: teks(j['ringkasan']),
  );

  final int id;
  final String judul;
  final String? gambar, kategori, ringkasan;
  final DateTime? terbit;
}

/// Ambil daftar dari jawaban yang berupa larik atau halaman `{item: [...]}`.
List<Map<String, dynamic>> daftarDari(dynamic data) {
  final l = data is Map ? data['item'] : data;
  if (l is! List) return const [];
  return [
    for (final x in l)
      if (x is Map) x.cast<String, dynamic>(),
  ];
}
