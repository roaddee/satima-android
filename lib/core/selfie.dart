import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/layar/staf/layar_selfie.dart';

/// Hasil selfie absen yang lolos cek keaktifan wajah di perangkat.
class HasilSelfie {
  const HasilSelfie({required this.foto, required this.langkah, required this.durasiMs});

  final Uint8List foto;

  /// Kode langkah yang dijalankan sesuai urutan acak, mis. `['kanan', 'senyum', 'kiri']`.
  final List<String> langkah;
  final int durasiMs;
}

/// Sumber selfie; bisa diganti di uji. Null bila dibatalkan.
Future<HasilSelfie?> Function(BuildContext context, String judul) ambilSelfie = _kamera;

Future<HasilSelfie?> _kamera(BuildContext context, String judul) => Navigator.of(context).push<HasilSelfie>(
  MaterialPageRoute(fullscreenDialog: true, builder: (_) => LayarSelfie(judul: judul)),
);
