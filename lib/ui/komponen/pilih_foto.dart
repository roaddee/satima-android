import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/tema.dart';
import 'komponen.dart';

/// Foto yang dipilih warga (bita disimpan agar pratinjau & unggah sama di semua platform).
class FotoPilihan {
  FotoPilihan(this.nama, this.bita);
  final String nama;
  final Uint8List bita;

  MultipartFile keMultipart() => MultipartFile.fromBytes(bita, filename: nama);
}

/// Lembar pilihan Kamera / Galeri. [banyak] = boleh pilih beberapa dari galeri.
Future<List<FotoPilihan>> pilihFoto(BuildContext context, {bool banyak = false, int maks = 1}) async {
  final sumber = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Row(
          children: [
            Expanded(child: _Sumber(ikon: Icons.photo_camera_rounded, label: 'Kamera', onTap: () => Navigator.pop(c, ImageSource.camera))),
            const SizedBox(width: 12),
            Expanded(child: _Sumber(ikon: Icons.photo_library_rounded, label: 'Galeri', onTap: () => Navigator.pop(c, ImageSource.gallery))),
          ],
        ),
      ),
    ),
  );
  if (sumber == null) return const [];
  try {
    final picker = ImagePicker();
    final List<XFile> x;
    if (banyak && sumber == ImageSource.gallery && maks > 1) {
      x = await picker.pickMultiImage(imageQuality: 80, maxWidth: 1600, limit: maks);
    } else {
      final f = await picker.pickImage(source: sumber, imageQuality: 80, maxWidth: 1600);
      x = [?f];
    }
    return [for (final f in x.take(maks)) FotoPilihan(f.name, await f.readAsBytes())];
  } catch (_) {
    if (context.mounted) tampilkanPesan(context, 'Tidak bisa membuka kamera/galeri. Periksa izin aplikasi.');
    return const [];
  }
}

class _Sumber extends StatelessWidget {
  const _Sumber({required this.ikon, required this.label, required this.onTap});

  final IconData ikon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.mint,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Icon(ikon, color: Warna.zamrud, size: 30),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    ),
  );
}

/// Kotak foto kecil dengan tombol hapus.
class KotakFoto extends StatelessWidget {
  const KotakFoto({super.key, this.bita, this.url, this.onHapus, this.ukuran = 84});

  final Uint8List? bita;
  final String? url;
  final VoidCallback? onHapus;
  final double ukuran;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: ukuran,
    height: ukuran,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: bita != null ? Image.memory(bita!, fit: BoxFit.cover) : GambarJaringan(url: url),
        ),
        if (onHapus != null)
          Positioned(
            right: 4,
            top: 4,
            child: GestureDetector(
              onTap: onHapus,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Kotak "tambah foto" bergaris putus.
class TambahFoto extends StatelessWidget {
  const TambahFoto({super.key, required this.onTap, this.ukuran = 84, this.label = 'Foto'});

  final VoidCallback onTap;
  final double ukuran;
  final String label;

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.mint,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_a_photo_rounded, color: Warna.zamrud),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Warna.zamrud)),
          ],
        ),
      ),
    ),
  );
}
