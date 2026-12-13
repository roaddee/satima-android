import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/biometrik.dart';
import 'core/notifikasi.dart';
import 'core/penyimpanan.dart';
import 'core/sesi.dart';
import 'core/varian.dart';

Future<String> namaPerangkat() async {
  if (kIsWeb) return 'Peramban';
  if (defaultTargetPlatform == TargetPlatform.android) {
    final a = await DeviceInfoPlugin().androidInfo;
    final merek = a.brand.isEmpty ? '' : a.brand[0].toUpperCase() + a.brand.substring(1);
    return '$merek ${a.model}'.trim();
  }
  return 'Aplikasi ${Varian.namaAplikasi}';
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final sesi = Sesi(
    penyimpanan: PenyimpananPerangkat(),
    namaPerangkat: namaPerangkat,
    biometrik: kIsWeb ? null : BiometrikPerangkat(Varian.namaAplikasi),
  )..mulai();
  runApp(SatimaApp(sesi: sesi));
  pasangNotifikasi(sesi);
}
