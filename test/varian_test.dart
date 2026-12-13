// Uji varian desa (desa terkunci). Dijalankan CI dengan:
//   flutter test --dart-define-from-file=test/varian_uji.json test/varian_test.dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:satima/app.dart';
import 'package:satima/core/penyimpanan.dart';
import 'package:satima/core/sesi.dart';
import 'package:satima/core/varian.dart';

import 'server_tiruan.dart';

void main() {
  testWidgets('varian desa: langsung ke layar masuk tanpa pilih desa, tanpa tombol Ganti desa', (t) async {
    final server = ServerTiruan()..atur('GET /info', 200, infoContoh());
    final sesi = Sesi(
      penyimpanan: PenyimpananMemori({'sambutan': '1'}),
      buatDio: () => Dio()..httpClientAdapter = server,
    );
    await sesi.mulai();
    expect(sesi.tahap, Tahap.masuk);
    expect(sesi.alamat, 'https://desa.contoh.id');
    await sesi.gantiServer();
    expect(sesi.tahap, Tahap.masuk);

    await t.binding.setSurfaceSize(const Size(360, 740));
    await t.pumpWidget(SatimaApp(sesi: sesi));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Ganti desa'), findsNothing);
    expect(server.catatan.any((o) => o.path == '/info'), isTrue);
  }, skip: !Varian.desaTetap);
}
