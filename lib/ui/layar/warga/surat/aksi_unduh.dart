import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../core/unduh.dart';
import '../../../komponen/komponen.dart';

/// Tombol "Unduh PDF" + "Bagikan" untuk surat ber-TTE.
class TombolUnduhSurat extends StatefulWidget {
  const TombolUnduhSurat({
    super.key,
    required this.suratTteId,
    required this.nama,
    this.nomor,
    this.sudahDiunduh = false,
    this.onSelesai,
  });

  final int suratTteId;
  final String nama;
  final String? nomor;
  final bool sudahDiunduh;
  final VoidCallback? onSelesai;

  @override
  State<TombolUnduhSurat> createState() => _TombolUnduhSuratState();
}

class _TombolUnduhSuratState extends State<TombolUnduhSurat> {
  double? _kemajuan;
  String? _berkas;

  String get _namaBerkas {
    final dasar = widget.nomor == null ? widget.nama : '${widget.nama} ${widget.nomor}';
    return '${dasar.replaceAll('/', '-')}.pdf';
  }

  Future<String?> _ambil() async {
    if (_berkas != null) return _berkas;
    setState(() => _kemajuan = 0);
    try {
      final jalur = await unduhBerkas(
        context.read<Sesi>().api,
        '/warga/surat/${widget.suratTteId}/unduh',
        _namaBerkas,
        kemajuan: (v) {
          if (mounted) setState(() => _kemajuan = v);
        },
      );
      _berkas = jalur;
      widget.onSelesai?.call();
      return jalur;
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
      return null;
    } finally {
      if (mounted) setState(() => _kemajuan = null);
    }
  }

  Future<void> _buka() async {
    final j = await _ambil();
    if (j == null) return;
    try {
      await bukaBerkas(j);
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    }
  }

  Future<void> _bagikan() async {
    final j = await _ambil();
    if (j != null) await bagikanBerkas(j, teks: widget.nama);
  }

  @override
  Widget build(BuildContext context) {
    final memuat = _kemajuan != null;
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: memuat ? null : _buka,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            icon: memuat
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                      value: (_kemajuan ?? 0) > 0 ? _kemajuan : null,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_rounded, size: 20),
            label: Text(memuat ? 'Mengunduh…' : (widget.sudahDiunduh ? 'Buka PDF' : 'Unduh PDF')),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 46,
          width: 46,
          child: OutlinedButton(
            onPressed: memuat ? null : _bagikan,
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(46, 46)),
            child: const Icon(Icons.share_rounded, size: 20, color: Warna.zamrud),
          ),
        ),
      ],
    );
  }
}
