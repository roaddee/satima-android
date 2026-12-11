import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../core/unduh.dart';
import '../../../../models/staf.dart';
import '../../../komponen/komponen.dart';

Color warnaTahap(String? t) => switch (t) {
  'menunggu_kadus' => Warna.oranye,
  'ditolak_kadus' || 'dibatalkan' => Warna.koral,
  'antrean_admin' => Warna.langit,
  'siap_tte' => Warna.ungu,
  'dikirim_tte' => Warna.tosca,
  'ber_tte' || 'diambil' => Warna.zamrud,
  _ => Warna.teksRedup,
};

class CipTahap extends StatelessWidget {
  const CipTahap({super.key, required this.s});

  final SuratStaf s;

  @override
  Widget build(BuildContext context) {
    final w = warnaTahap(s.tahap);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: w.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(8)),
      child: Text(
        s.label,
        style: TextStyle(color: w, fontWeight: FontWeight.w800, fontSize: 11.5),
      ),
    );
  }
}

/// Kartu surat untuk daftar perangkat desa.
class KartuSuratStaf extends StatelessWidget {
  const KartuSuratStaf({super.key, required this.s, this.onTap, this.ekor});

  final SuratStaf s;
  final VoidCallback? onTap;
  final Widget? ekor;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: warnaTahap(s.tahap).withValues(alpha: 0.13), borderRadius: BorderRadius.circular(14)),
          child: Icon(s.offline ? Icons.storefront_rounded : Icons.phone_android_rounded, color: warnaTahap(s.tahap)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.surat,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                [s.penduduk, if (s.dusun != null) s.dusun].whereType<String>().join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Warna.teksRedup, fontSize: 13),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  CipTahap(s: s),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.nomor ??
                          (s.nomorPengantar != null
                              ? 'Pengantar ${s.nomorPengantar}'
                              : (s.diperbarui != null ? waktuRelatif(s.diperbarui!) : '')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Warna.teksRedup, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ekor ?? const Icon(Icons.chevron_right_rounded, color: Warna.teksRedup),
      ],
    ),
  );
}

/// Baris label–nilai dalam kartu rincian.
class BarisData extends StatelessWidget {
  const BarisData(this.label, this.nilai, {super.key});

  final String label;
  final String? nilai;

  @override
  Widget build(BuildContext context) {
    if ((nilai ?? '').trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(label, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
          ),
          Expanded(
            child: Text(nilai!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}

class KartuBagian extends StatelessWidget {
  const KartuBagian({super.key, required this.judul, required this.ikon, required this.anak});

  final String judul;
  final IconData ikon;
  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Kartu(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ikon, color: Warna.zamrud, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...anak,
        ],
      ),
    ),
  );
}

/// Unduh lalu buka berkas (dengan penanda memuat sederhana).
Future<void> unduhLaluBuka(BuildContext context, String jalur, String nama, {bool bagikan = false}) async {
  tampilkanPesan(context, 'Mengunduh…');
  try {
    final f = await unduhBerkas(context.read<Sesi>().api, jalur, nama, namaServer: true);
    if (bagikan) {
      await bagikanBerkas(f);
    } else {
      await bukaBerkas(f);
    }
  } on ApiException catch (e) {
    if (context.mounted) tampilkanPesan(context, e.pesan);
  }
}

/// Lembar isian satu teks wajib (alasan tolak/batal). Mengembalikan teks atau null.
Future<String?> mintaAlasan(
  BuildContext context, {
  required String judul,
  required String keterangan,
  required String tombol,
  Color warna = Warna.koral,
}) {
  final c = TextEditingController();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (k) => StatefulBuilder(
      builder: (k, atur) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewInsetsOf(k).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(judul, style: Theme.of(k).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(keterangan, style: const TextStyle(color: Warna.teksRedup)),
            const SizedBox(height: 14),
            TextField(
              controller: c,
              autofocus: true,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => atur(() {}),
              decoration: const InputDecoration(labelText: 'Alasan *'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: warna, minimumSize: const Size.fromHeight(52)),
              onPressed: c.text.trim().length < 3 ? null : () => Navigator.pop(k, c.text.trim()),
              child: Text(tombol),
            ),
          ],
        ),
      ),
    ),
  );
}
