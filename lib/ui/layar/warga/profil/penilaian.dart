import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../komponen/komponen.dart';

const _wajah = ['😍', '🙂', '😐', '😞'];

/// Lembar penilaian layanan desa (pilihan dari `GET /info`).
Future<void> tampilkanPenilaian(BuildContext context) async {
  final sesi = context.read<Sesi>();
  var pilihan = sesi.info?.pilihanPenilaian ?? const [];
  if (pilihan.isEmpty) {
    pilihan = const [(id: 1, nama: 'Sangat puas'), (id: 2, nama: 'Puas'), (id: 3, nama: 'Cukup'), (id: 4, nama: 'Kurang')];
  }
  final dipilih = await showModalBottomSheet<int>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bagaimana layanan desa hari ini?', textAlign: TextAlign.center, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 6),
            const Text('Penilaian Anda membantu desa melayani lebih baik.', textAlign: TextAlign.center, style: TextStyle(color: Warna.teksRedup)),
            const SizedBox(height: 20),
            Row(
              children: [
                for (var i = 0; i < pilihan.length; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.pop(c, pilihan[i].id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: [
                            Text(_wajah[i.clamp(0, _wajah.length - 1)], style: const TextStyle(fontSize: 40)),
                            const SizedBox(height: 6),
                            Text(pilihan[i].nama, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (dipilih == null || !context.mounted) return;
  try {
    await sesi.api.post('/warga/penilaian', data: {'pilihan': dipilih});
    if (context.mounted) tampilkanPesan(context, 'Terima kasih atas penilaian Anda! 🙏');
  } on ApiException catch (e) {
    if (context.mounted) tampilkanPesan(context, e.pesan);
  }
}
