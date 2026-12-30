import 'package:material_ui/material_ui.dart';

import '../../core/tautan.dart';
import '../../core/tema.dart';
import '../../core/varian.dart';
import 'komponen.dart';

/// Sumber resmi informasi pemerintahan yang tampil di aplikasi.
///
/// Kebijakan Google Play (Klaim yang Menyesatkan) mewajibkan aplikasi yang
/// menampilkan informasi pemerintah menautkan sumber aslinya dengan jelas dan
/// menyatakan bahwa aplikasi ini bukan aplikasi resmi pemerintah.
const sumberPemerintah = <(String, String)>[
  ('Kementerian Desa dan Pembangunan Daerah Tertinggal', 'https://kemendesa.go.id'),
  ('Ditjen Dukcapil Kemendagri (data kependudukan)', 'https://dukcapil.kemendagri.go.id'),
  ('Database Peraturan Ditjen PP Kemenkum', 'https://peraturan.go.id'),
];

const pernyataanBukanResmi =
    '${Varian.namaAplikasi} bukan aplikasi resmi pemerintah dan tidak mewakili instansi pemerintah mana pun. '
    'Kabar, surat, dan data desa berasal dari situs resmi masing-masing pemerintah desa.';

/// Kartu "Sumber informasi resmi": situs desa yang terhubung + tautan instansi pemerintah.
class KartuSumberInformasi extends StatelessWidget {
  const KartuSumberInformasi({super.key, this.situsDesa, this.namaDesa});

  /// Alamat situs desa yang sedang terhubung (null sebelum memilih desa).
  final String? situsDesa;
  final String? namaDesa;

  @override
  Widget build(BuildContext context) => Kartu(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.verified_user_rounded, color: Warna.zamrud, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text('Sumber informasi resmi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(pernyataanBukanResmi, style: TextStyle(color: Warna.teksRedup, fontSize: 13, height: 1.45)),
        const SizedBox(height: 6),
        if (situsDesa != null && situsDesa!.isNotEmpty)
          TautanSumber(label: 'Situs resmi ${namaDesa ?? 'desa'}', url: situsDesa!),
        for (final s in sumberPemerintah) TautanSumber(label: s.$1, url: s.$2),
      ],
    ),
  );
}

/// Satu baris tautan sumber yang bisa diketuk.
class TautanSumber extends StatelessWidget {
  const TautanSumber({super.key, required this.label, required this.url, this.terang = false});

  final String label;
  final String url;

  /// Untuk latar gelap.
  final bool terang;

  String get _tampil => url.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'/$'), '');

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => bukaTautan(url.startsWith('http') ? url : 'https://$url'),
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(Icons.open_in_new_rounded, size: 18, color: terang ? Warna.emas : Warna.zamrud),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: terang ? Colors.white : Warna.teks,
                  ),
                ),
                Text(
                  _tampil,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: terang ? Warna.emas : Warna.zamrud,
                    decoration: TextDecoration.underline,
                    decorationColor: terang ? Warna.emas : Warna.zamrud,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
