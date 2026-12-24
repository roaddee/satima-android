import 'info_desa.dart' show teks;

enum TipeAkun { warga, staf }

/// Jawaban `GET /auth/saya`.
class Akun {
  Akun({
    required this.tipe,
    required this.nama,
    this.nik,
    this.username,
    this.grup,
    this.peran = const [],
    this.dusun = const [],
    this.wajibGantiPin = false,
  });

  factory Akun.dariJson(Map<String, dynamic> j) => Akun(
    tipe: j['tipe'] == 'staf' ? TipeAkun.staf : TipeAkun.warga,
    nama: teks(j['nama']) ?? '-',
    nik: teks(j['nik']),
    username: teks(j['username']),
    grup: teks(j['grup']),
    peran: [for (final p in (j['peran'] as List? ?? const [])) '$p'],
    dusun: [for (final d in (j['dusun'] as List? ?? const [])) '$d'],
    wajibGantiPin: j['wajib_ganti_pin'] == true,
  );

  Map<String, dynamic> keJson() => {
    'tipe': tipe.name,
    'nama': nama,
    'nik': nik,
    'username': username,
    'grup': grup,
    'peran': peran,
    'dusun': dusun,
    'wajib_ganti_pin': wajibGantiPin,
  };

  final TipeAkun tipe;
  final String nama;
  final String? nik, username;

  /// Nama grup pengguna OpenSID (staf), mis. "Administrator".
  final String? grup;
  final List<String> peran, dusun;
  final bool wajibGantiPin;

  bool punya(String p) => peran.contains(p);

  /// Terhubung ke data perangkat desa yang aktif: hanya akun ini yang memakai absen.
  bool get perangkatDesa => punya('perangkat');

  /// Nama panggilan: kata pertama, huruf kapital di awal ("I KETUT BUDI" -> "Ketut" bila diawali I/Ni/Ida).
  String get panggilan {
    final kata = _kataTanpaAwalan;
    if (kata.isEmpty) return nama;
    final pilih = kata.first;
    final bersih = pilih.replaceAll(RegExp(r'[^A-Za-z\-]'), '');
    if (bersih.isEmpty) return pilih;
    return bersih[0].toUpperCase() + bersih.substring(1).toLowerCase();
  }

  String get inisial => inisialNama(nama);

  List<String> get _kataTanpaAwalan => _kataNama(nama);
}

const _awalan = {'i', 'ni', 'ida', 'gusti', 'anak', 'agung', 'ag', 'a.a.', 'dr.', 'drs.', 'h.', 'hj.'};

List<String> _kataNama(String nama) {
  final kata = nama.split(RegExp(r'\s+')).where((k) => k.isNotEmpty).toList();
  final sisa = kata.where((k) => !_awalan.contains(k.toLowerCase())).toList();
  return sisa.isEmpty ? kata : sisa;
}

/// Inisial nama, melewati awalan Bali/gelar ("I Ketut Budi" -> "KB").
String inisialNama(String nama) {
  final kata = _kataNama(nama);
  if (kata.isEmpty) return '?';
  if (kata.length == 1) return kata.first[0].toUpperCase();
  return (kata.first[0] + kata.last[0]).toUpperCase();
}

/// Label ramah untuk peran staf.
String labelPeran(String peran) => switch (peran) {
  'kadus' => 'Kepala Dusun',
  'admin' => 'Persuratan',
  'arsip' => 'Arsip TTE',
  'perangkat' => 'Perangkat Desa',
  _ => peran,
};
