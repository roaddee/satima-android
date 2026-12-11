import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../core/unduh.dart';
import '../../../../models/ringkas.dart';
import '../../../../models/surat.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import 'unggah_dokumen.dart';

/// Dokumen Saya: berkas syarat surat yang tersimpan di desa.
class LayarDokumen extends StatefulWidget {
  const LayarDokumen({super.key});

  @override
  State<LayarDokumen> createState() => _LayarDokumenState();
}

class _LayarDokumenState extends State<LayarDokumen> {
  List<Dokumen>? _dokumen;
  String? _galat;
  int? _membuka;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/warga/dokumen');
      if (mounted) {
        setState(() {
          _dokumen = daftarDari(d).map(Dokumen.dariJson).toList();
          _galat = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _unggah() async {
    final d = await tampilkanUnggahDokumen(context);
    if (d != null) {
      if (mounted) tampilkanPesan(context, 'Dokumen "${d.nama}" tersimpan.');
      await _muat();
    }
  }

  Future<void> _lihat(Dokumen d) async {
    setState(() => _membuka = d.id);
    try {
      final j = await unduhBerkas(
        context.read<Sesi>().api,
        '/warga/dokumen/${d.id}/unduh',
        '${d.nama}-${d.id}.${d.jenisBerkas ?? 'pdf'}',
      );
      await bukaBerkas(j);
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _membuka = null);
    }
  }

  Future<void> _hapus(Dokumen d) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus dokumen?'),
        content: Text(
          d.dariKepalaKeluarga
              ? '"${d.nama}" hanya dihapus dari daftar Anda. Dokumen milik kepala keluarga tetap ada.'
              : '"${d.nama}" akan dihapus. Permohonan yang sudah terkirim tidak terpengaruh.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Warna.koral),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    try {
      await context.read<Sesi>().api.hapus('/warga/dokumen/${d.id}');
      if (mounted) tampilkanPesan(context, 'Dokumen dihapus.');
      await _muat();
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    }
  }

  void _menu(Dokumen d) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility_rounded, color: Warna.zamrud),
              title: const Text('Lihat berkas', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(c);
                _lihat(d);
              },
            ),
            if (d.bisaDiubah)
              ListTile(
                leading: const Icon(Icons.edit_rounded, color: Warna.langit),
                title: const Text('Ubah', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(c);
                  final baru = await tampilkanUnggahDokumen(context, ubah: d);
                  if (baru != null) await _muat();
                },
              ),
            if (d.bisaDiubah || d.dariKepalaKeluarga)
              ListTile(
                leading: const Icon(Icons.delete_rounded, color: Warna.koral),
                title: const Text(
                  'Hapus',
                  style: TextStyle(fontWeight: FontWeight.w700, color: Warna.koral),
                ),
                onTap: () {
                  Navigator.pop(c);
                  _hapus(d);
                },
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = _dokumen;
    return Scaffold(
      appBar: AppBar(title: const Text('Dokumen Saya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _unggah,
        backgroundColor: Warna.emas,
        foregroundColor: Warna.zamrudTua,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Unggah', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: _muat,
        child: _galat != null && l == null
            ? ListView(
                children: [GagalMuat(pesan: _galat!, onUlang: _muat)],
              )
            : l == null
            ? const Center(child: CircularProgressIndicator(color: Warna.zamrud))
            : l.isEmpty
            ? ListView(
                children: [
                  Kosong(
                    ikon: Icons.folder_open_rounded,
                    judul: 'Belum ada dokumen',
                    isi: 'Simpan foto KTP, KK, dan dokumen lain sekali saja, lalu pakai berkali-kali saat mengajukan surat.',
                    aksi: 'Unggah dokumen',
                    onAksi: _unggah,
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                itemCount: l.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final d = l[i];
                  final w = d.pdf ? Warna.koral : Warna.langit;
                  return Kartu(
                    padding: const EdgeInsets.all(14),
                    onTap: () => _menu(d),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: w.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: _membuka == d.id
                              ? Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: CircularProgressIndicator(strokeWidth: 2.4, color: w),
                                )
                              : Icon(d.pdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded, color: w),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.nama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  d.syarat,
                                  if (d.diunggah != null) tanggalPendek(d.diunggah!),
                                ].whereType<String>().join(' · '),
                                style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                              ),
                              if (d.dariKepalaKeluarga || !d.bisaDiubah) ...[
                                const SizedBox(height: 6),
                                CipStatus(
                                  label: d.dariKepalaKeluarga ? 'Dari kepala keluarga' : 'Dari kantor desa',
                                  warna: Warna.ungu,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Icon(Icons.more_vert_rounded, color: Warna.teksRedup),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
