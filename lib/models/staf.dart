import '../core/format.dart';
import 'info_desa.dart' show teks;

/// Tahap alur surat e-Surat (sama dengan enum server).
const labelTahap = {
  'menunggu_kadus': 'Menunggu Kadus',
  'ditolak_kadus': 'Ditolak Kadus',
  'antrean_admin': 'Antrean kantor',
  'siap_tte': 'Siap ke e-Surat',
  'dikirim_tte': 'Menunggu TTE',
  'ber_tte': 'Sudah ber-TTE',
  'diambil': 'Sudah diunduh',
  'dibatalkan': 'Dibatalkan',
};

/// Surat jalur e-Surat untuk perangkat desa (`SuratStaf`).
class SuratStaf {
  SuratStaf({
    required this.id,
    required this.surat,
    this.jalur,
    this.tahap,
    this.tahapLabel,
    this.penduduk,
    this.nik,
    this.dusun,
    this.nomor,
    this.nomorPengantar,
    this.tanggalPengantar,
    this.tanggalTte,
    this.tautanVerifikasi,
    this.diperbarui,
    this.mentah = const {},
  });

  factory SuratStaf.dariJson(Map<String, dynamic> j) => SuratStaf(
    id: (j['id'] as num).toInt(),
    surat: teks(j['surat']) ?? 'Surat',
    jalur: teks(j['jalur']),
    tahap: teks(j['tahap']),
    tahapLabel: teks(j['tahap_label']),
    penduduk: teks(j['penduduk']),
    nik: teks(j['nik']),
    dusun: teks(j['dusun']),
    nomor: teks(j['nomor']),
    nomorPengantar: teks(j['nomor_pengantar']),
    tanggalPengantar: bacaWaktu(j['tanggal_pengantar']),
    tanggalTte: bacaWaktu(j['tanggal_tte']),
    tautanVerifikasi: teks(j['tautan_verifikasi']),
    diperbarui: bacaWaktu(j['diperbarui']),
    mentah: j,
  );

  final int id;
  final String surat;
  final String? jalur, tahap, tahapLabel, penduduk, nik, dusun, nomor, nomorPengantar, tautanVerifikasi;
  final DateTime? tanggalPengantar, tanggalTte, diperbarui;

  /// Jawaban lengkap (rincian: pemohon, isian, syarat, putaran, riwayat, ...).
  final Map<String, dynamic> mentah;

  String get label => tahapLabel ?? labelTahap[tahap] ?? (tahap ?? '-');
  bool get offline => jalur == 'offline';

  Map<String, dynamic>? get pemohon => (mentah['pemohon'] as Map?)?.cast<String, dynamic>();

  Map<String, String> get isian => {
    if (mentah['isian'] is Map)
      for (final e in (mentah['isian'] as Map).entries) '${e.key}': '${e.value}',
  };

  List<Map<String, dynamic>> daftar(String kunci) => [
    for (final x in (mentah[kunci] as List? ?? const []))
      if (x is Map) x.cast<String, dynamic>(),
  ];
}

/// Status absen hari ini (`/staf/kehadiran/status`).
class StatusKehadiran {
  StatusKehadiran(this.j);

  final Map<String, dynamic> j;

  bool get aktif => j['aktif'] != false;
  bool get bisaMasuk => j['bisa_masuk'] == true;
  bool get bisaKeluar => j['bisa_keluar'] == true;
  bool get wajibSelfie => j['wajib_selfie'] == true;
  String? get pesan => teks(j['pesan']);
  Map<String, dynamic>? get jamKerja => (j['jam_kerja'] as Map?)?.cast<String, dynamic>();
  Map<String, dynamic>? get sedangHadir => (j['sedang_hadir'] as Map?)?.cast<String, dynamic>();
  double? get radius => (j['radius_meter'] as num?)?.toDouble();
  double? get akurasiMaks => (j['akurasi_maks'] as num?)?.toDouble();
  ({double lat, double lng})? get kantor {
    final k = j['kantor'];
    if (k is! Map || k['lat'] == null || k['lng'] == null) return null;
    return (lat: (k['lat'] as num).toDouble(), lng: (k['lng'] as num).toDouble());
  }

  List<String> get alasanKeluar => [for (final a in (j['alasan_keluar'] as List? ?? const [])) '$a'];
  List<Map<String, dynamic>> get catatan => [
    for (final c in (j['catatan'] as List? ?? const []))
      if (c is Map) c.cast<String, dynamic>(),
  ];
}
