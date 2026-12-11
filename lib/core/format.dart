const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/// "Selamat pagi" dst. menurut jam setempat.
String salam([DateTime? waktu]) {
  final j = (waktu ?? DateTime.now()).hour;
  if (j >= 4 && j < 11) return 'Selamat pagi';
  if (j >= 11 && j < 15) return 'Selamat siang';
  if (j >= 15 && j < 18) return 'Selamat sore';
  return 'Selamat malam';
}

DateTime? bacaWaktu(Object? s) => s == null ? null : DateTime.tryParse('$s')?.toLocal();

/// "Kamis, 11 Desember 2026"
String tanggalPanjang(DateTime t) => '${_hari[t.weekday - 1]}, ${t.day} ${_bulan[t.month - 1]} ${t.year}';

/// "11 Des 2026"
String tanggalPendek(DateTime t) => '${t.day} ${_bulan[t.month - 1].substring(0, 3)} ${t.year}';

/// "3 jam lalu", "kemarin", atau tanggal.
String waktuRelatif(DateTime t, [DateTime? sekarang]) {
  final n = sekarang ?? DateTime.now();
  final d = n.difference(t);
  if (d.isNegative) return tanggalPendek(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays == 1) return 'kemarin';
  if (d.inDays < 7) return '${d.inDays} hari lalu';
  return tanggalPendek(t);
}

/// "08:00:00" -> "08.00"
String jam(String? s) {
  if (s == null || s.isEmpty) return '-';
  final p = s.split(':');
  return p.length >= 2 ? '${p[0].padLeft(2, '0')}.${p[1]}' : s;
}

/// 1250000 -> "Rp 1.250.000"
String rupiah(num? n) {
  if (n == null) return '-';
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}Rp $b';
}

/// Nama bulan pendek & hari untuk kalender kecil.
String bulanPendek(DateTime t) => _bulan[t.month - 1].substring(0, 3).toUpperCase();
String namaHari(DateTime t) => _hari[t.weekday - 1];
