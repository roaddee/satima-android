import '../core/format.dart';
import 'info_desa.dart' show teks;

/// Satu isian formulir surat (`GET /warga/format` -> isian[]).
class IsianForm {
  IsianForm({
    required this.kunci,
    required this.label,
    this.tipe = 'text',
    this.deskripsi,
    this.wajib = false,
    this.pilihan,
  });

  factory IsianForm.dariJson(Map<String, dynamic> j) => IsianForm(
    kunci: '${j['kunci']}',
    label: teks(j['label']) ?? '${j['kunci']}',
    tipe: teks(j['tipe']) ?? 'text',
    deskripsi: teks(j['deskripsi']),
    wajib: j['wajib'] == true,
    pilihan: j['pilihan'] is List ? [for (final p in j['pilihan'] as List) '$p'] : null,
  );

  final String kunci, label, tipe;
  final String? deskripsi;
  final bool wajib;
  final List<String>? pilihan;

  bool get adaPilihan => pilihan != null && pilihan!.isNotEmpty;
  bool get tanggal => const {'date', 'hari', 'hari-tanggal'}.contains(tipe);
}

class SyaratRef {
  SyaratRef({required this.id, required this.nama});

  factory SyaratRef.dariJson(Map<String, dynamic> j) =>
      SyaratRef(id: (j['id'] as num).toInt(), nama: teks(j['nama']) ?? 'Syarat ${j['id']}');

  final int id;
  final String nama;
}

/// Format surat Layanan Mandiri.
class FormatSurat {
  FormatSurat({
    required this.id,
    required this.nama,
    required this.jalurTte,
    this.isian = const [],
    this.syarat = const [],
  });

  factory FormatSurat.dariJson(Map<String, dynamic> j) => FormatSurat(
    id: (j['id'] as num).toInt(),
    nama: teks(j['nama']) ?? 'Surat',
    jalurTte: j['jalur'] == 'tte',
    isian: [
      for (final i in (j['isian'] as List? ?? const []))
        if (i is Map) IsianForm.dariJson(i.cast<String, dynamic>()),
    ],
    syarat: [
      for (final s in (j['syarat'] as List? ?? const []))
        if (s is Map) SyaratRef.dariJson(s.cast<String, dynamic>()),
    ],
  );

  final int id;
  final String nama;
  final bool jalurTte;
  final List<IsianForm> isian;
  final List<SyaratRef> syarat;
}

class SyaratTersimpan {
  SyaratTersimpan({required this.id, required this.nama, this.dokumenId, this.dokumen, this.buktiFisik = true});

  factory SyaratTersimpan.dariJson(Map<String, dynamic> j) => SyaratTersimpan(
    id: (j['id'] as num).toInt(),
    nama: teks(j['nama']) ?? 'Syarat',
    dokumenId: (j['dokumen_id'] as num?)?.toInt(),
    dokumen: teks(j['dokumen']),
    buktiFisik: j['bukti_fisik'] != false,
  );

  final int id;
  final String nama;
  final int? dokumenId;
  final String? dokumen;
  final bool buktiFisik;
}

/// Rincian permohonan (`GET /warga/permohonan/{id}`).
class PermohonanDetail {
  PermohonanDetail({
    required this.id,
    required this.surat,
    required this.formatSuratId,
    required this.jalurTte,
    required this.status,
    this.statusLabel,
    this.suratTteId,
    this.posisiLabel,
    this.posisiKeterangan,
    this.langkah = 0,
    this.dusun,
    this.nomor,
    this.tanggalTte,
    this.bisaDiperbaiki = false,
    this.bisaDibatalkan = false,
    this.bisaDiunduh = false,
    this.diajukan,
    this.isian = const {},
    this.syarat = const [],
    this.keterangan,
    this.riwayat = const [],
  });

  factory PermohonanDetail.dariJson(Map<String, dynamic> j) {
    final posisi = (j['posisi'] as Map?)?.cast<String, dynamic>() ?? {};
    final isian = <String, String>{};
    if (j['isian'] is Map) (j['isian'] as Map).forEach((k, v) => isian['$k'] = '${v ?? ''}');
    return PermohonanDetail(
      id: (j['id'] as num).toInt(),
      surat: teks(j['surat']) ?? 'Surat',
      formatSuratId: (j['format_surat_id'] as num?)?.toInt() ?? 0,
      jalurTte: j['jalur'] == 'tte',
      status: (j['status'] as num?)?.toInt() ?? 0,
      statusLabel: teks(j['status_label']),
      suratTteId: (j['surat_tte_id'] as num?)?.toInt(),
      posisiLabel: teks(posisi['label']),
      posisiKeterangan: teks(posisi['keterangan']),
      langkah: (posisi['langkah'] as num?)?.toInt() ?? 0,
      dusun: teks(j['dusun']),
      nomor: teks(j['nomor']),
      tanggalTte: bacaWaktu(j['tanggal_tte']),
      bisaDiperbaiki: j['bisa_diperbaiki'] == true,
      bisaDibatalkan: j['bisa_dibatalkan'] == true,
      bisaDiunduh: j['bisa_diunduh'] == true,
      diajukan: bacaWaktu(j['diajukan']),
      isian: isian,
      syarat: [
        for (final s in (j['syarat'] as List? ?? const []))
          if (s is Map) SyaratTersimpan.dariJson(s.cast<String, dynamic>()),
      ],
      keterangan: teks(j['keterangan']),
      riwayat: [
        for (final r in (j['riwayat'] as List? ?? const []))
          if (r is Map) (aksi: teks(r['aksi']) ?? '', ke: teks(r['ke']), waktu: bacaWaktu(r['waktu'])),
      ],
    );
  }

  final int id, formatSuratId, status, langkah;
  final String surat;
  final bool jalurTte, bisaDiperbaiki, bisaDibatalkan, bisaDiunduh;
  final String? statusLabel, posisiLabel, posisiKeterangan, dusun, nomor, keterangan;
  final int? suratTteId;
  final DateTime? tanggalTte, diajukan;
  final Map<String, String> isian;
  final List<SyaratTersimpan> syarat;
  final List<({String aksi, String? ke, DateTime? waktu})> riwayat;

  bool get dibatalkan => status == 5;
  bool get perluDilengkapi => status == 0;
}

/// Surat ber-TTE milik warga (`GET /warga/surat`).
class SuratTte {
  SuratTte({required this.id, required this.surat, this.nomor, this.tanggalTte, this.diunduh = false});

  factory SuratTte.dariJson(Map<String, dynamic> j) => SuratTte(
    id: (j['id'] as num).toInt(),
    surat: teks(j['surat']) ?? 'Surat',
    nomor: teks(j['nomor']),
    tanggalTte: bacaWaktu(j['tanggal_tte']),
    diunduh: j['diunduh'] == true,
  );

  final int id;
  final String surat;
  final String? nomor;
  final DateTime? tanggalTte;
  final bool diunduh;
}

/// Dokumen warga (`GET /warga/dokumen`).
class Dokumen {
  Dokumen({
    required this.id,
    required this.nama,
    this.syaratId,
    this.syarat,
    this.jenisBerkas,
    this.diunggah,
    this.bisaDiubah = false,
    this.dariKepalaKeluarga = false,
  });

  factory Dokumen.dariJson(Map<String, dynamic> j) => Dokumen(
    id: (j['id'] as num).toInt(),
    nama: teks(j['nama']) ?? 'Dokumen',
    syaratId: (j['syarat_id'] as num?)?.toInt(),
    syarat: teks(j['syarat']),
    jenisBerkas: teks(j['jenis_berkas']),
    diunggah: bacaWaktu(j['diunggah']),
    bisaDiubah: j['bisa_diubah'] == true,
    dariKepalaKeluarga: j['dari_kepala_keluarga'] == true,
  );

  final int id;
  final String nama;
  final int? syaratId;
  final String? syarat, jenisBerkas;
  final DateTime? diunggah;
  final bool bisaDiubah, dariKepalaKeluarga;

  bool get pdf => jenisBerkas == 'pdf';
}
