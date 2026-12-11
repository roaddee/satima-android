import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/ringkas.dart';
import '../../../../models/surat.dart';
import '../../../komponen/komponen.dart';

const _maksBita = 5 * 1024 * 1024;

/// Berkas yang dipilih untuk diunggah.
class BerkasPilihan {
  BerkasPilihan({required this.jalur, required this.nama, required this.ukuran});
  final String jalur, nama;
  final int ukuran;

  bool get gambar => RegExp(r'\.(jpe?g|png)$', caseSensitive: false).hasMatch(nama);
}

/// Lembar unggah/ubah dokumen. Mengembalikan [Dokumen] yang tersimpan.
Future<Dokumen?> tampilkanUnggahDokumen(BuildContext context, {SyaratRef? syarat, Dokumen? ubah}) =>
    showModalBottomSheet<Dokumen>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: _LembarUnggah(syarat: syarat, ubah: ubah),
      ),
    );

class _LembarUnggah extends StatefulWidget {
  const _LembarUnggah({this.syarat, this.ubah});

  final SyaratRef? syarat;
  final Dokumen? ubah;

  @override
  State<_LembarUnggah> createState() => _LembarUnggahState();
}

class _LembarUnggahState extends State<_LembarUnggah> {
  late final _nama = TextEditingController(text: widget.ubah?.nama ?? widget.syarat?.nama ?? '');
  List<SyaratRef>? _jenis;
  int? _idSyarat;
  BerkasPilihan? _berkas;
  double? _kemajuan;
  String? _galat;
  Map<String, List<String>> _galatIsian = const {};

  @override
  void initState() {
    super.initState();
    _idSyarat = widget.ubah?.syaratId ?? widget.syarat?.id;
    if (widget.syarat == null) _muatJenis();
  }

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _muatJenis() async {
    try {
      final d = await context.read<Sesi>().api.get('/warga/syarat');
      if (mounted) setState(() => _jenis = daftarDari(d).map(SyaratRef.dariJson).toList());
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _dariKamera(ImageSource sumber) async {
    try {
      final x = await ImagePicker().pickImage(source: sumber, imageQuality: 80, maxWidth: 2400);
      if (x == null) return;
      _setel(BerkasPilihan(jalur: x.path, nama: x.name, ukuran: await x.length()));
    } catch (_) {
      if (mounted) tampilkanPesan(context, 'Tidak bisa membuka kamera/galeri. Periksa izin aplikasi.');
    }
  }

  Future<void> _dariBerkas() async {
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png']);
    final f = r.firstOrNull;
    if (f?.path == null) return;
    _setel(BerkasPilihan(jalur: f!.path!, nama: f.name, ukuran: await f.xFile.length()));
  }

  void _setel(BerkasPilihan b) {
    if (b.ukuran > _maksBita) {
      setState(() => _galat = 'Ukuran berkas ${(b.ukuran / 1048576).toStringAsFixed(1)} MB. Maksimal 5 MB.');
      return;
    }
    setState(() {
      _berkas = b;
      _galat = null;
    });
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    if (nama.isEmpty || _idSyarat == null || (widget.ubah == null && _berkas == null)) {
      setState(
        () => _galat = widget.ubah == null
            ? 'Lengkapi nama, jenis dokumen, dan pilih berkas.'
            : 'Lengkapi nama dan jenis dokumen.',
      );
      return;
    }
    setState(() {
      _kemajuan = 0;
      _galat = null;
      _galatIsian = const {};
    });
    final b = _berkas;
    final api = context.read<Sesi>().api;
    final data = FormData.fromMap({
      'nama': nama,
      'id_syarat': '$_idSyarat',
      if (b != null) 'berkas': await MultipartFile.fromFile(b.jalur, filename: b.nama),
    });
    try {
      final path = widget.ubah == null ? '/warga/dokumen' : '/warga/dokumen/${widget.ubah!.id}';
      final r = await api.kirimBerkas(
        path,
        data,
        kemajuan: (v) {
          if (mounted) setState(() => _kemajuan = v);
        },
      );
      if (mounted) Navigator.of(context).pop(Dokumen.dariJson((r as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.pesan;
          _galatIsian = e.errors;
          _kemajuan = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final memuat = _kemajuan != null;
    final b = _berkas;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.ubah == null ? 'Unggah dokumen' : 'Ubah dokumen', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Foto KTP, KK, atau dokumen lain. JPG, PNG, atau PDF, maksimal 5 MB.',
            style: TextStyle(color: Warna.teksRedup),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _nama,
            decoration: InputDecoration(
              labelText: 'Nama dokumen',
              prefixIcon: const Icon(Icons.label_rounded),
              errorText: _galatIsian['nama']?.first,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.syarat != null)
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Jenis dokumen', prefixIcon: Icon(Icons.category_rounded)),
              child: Text(widget.syarat!.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
            )
          else
            DropdownButtonFormField<int>(
              initialValue: _idSyarat,
              isExpanded: true,
              items: [
                for (final j in _jenis ?? const <SyaratRef>[])
                  DropdownMenuItem(
                    value: j.id,
                    child: Text(j.nama, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: memuat ? null : (v) => setState(() => _idSyarat = v),
              decoration: InputDecoration(
                labelText: _jenis == null ? 'Memuat jenis dokumen…' : 'Jenis dokumen',
                prefixIcon: const Icon(Icons.category_rounded),
                errorText: _galatIsian['id_syarat']?.first,
              ),
            ),
          const SizedBox(height: 16),
          if (b != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: b.gambar && !b.jalur.startsWith('blob:')
                          ? Image.file(File(b.jalur), fit: BoxFit.cover)
                          : Container(
                              color: Colors.white,
                              child: const Icon(Icons.picture_as_pdf_rounded, color: Warna.koral),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${(b.ukuran / 1024).ceil()} KB',
                          style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: memuat ? null : () => setState(() => _berkas = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                _Sumber(Icons.photo_camera_rounded, 'Kamera', Warna.zamrud, () => _dariKamera(ImageSource.camera)),
                const SizedBox(width: 10),
                _Sumber(Icons.photo_library_rounded, 'Galeri', Warna.ungu, () => _dariKamera(ImageSource.gallery)),
                const SizedBox(width: 10),
                _Sumber(Icons.picture_as_pdf_rounded, 'Berkas', Warna.koral, _dariBerkas),
              ],
            ),
          if (widget.ubah != null && b == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Biarkan kosong bila berkas tidak diganti.',
                style: TextStyle(color: Warna.teksRedup, fontSize: 12.5),
              ),
            ),
          if (_galatIsian['berkas'] != null) ...[
            const SizedBox(height: 10),
            PanelPesan(pesan: _galatIsian['berkas']!.first),
          ],
          if (_galat != null && _galatIsian.isEmpty) ...[const SizedBox(height: 12), PanelPesan(pesan: _galat!)],
          if (memuat) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _kemajuan == 0 ? null : _kemajuan,
                minHeight: 6,
                color: Warna.zamrud,
              ),
            ),
          ],
          const SizedBox(height: 18),
          TombolUtama(
            label: widget.ubah == null ? 'Unggah' : 'Simpan',
            ikon: Icons.cloud_upload_rounded,
            memuat: memuat,
            onPressed: _simpan,
          ),
        ],
      ),
    );
  }
}

class _Sumber extends StatelessWidget {
  const _Sumber(this.ikon, this.label, this.warna, this.onTap);

  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: warna.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(ikon, color: warna, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w700, color: Color.lerp(warna, Colors.black, 0.25)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
