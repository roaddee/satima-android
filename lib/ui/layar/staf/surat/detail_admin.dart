import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tautan.dart';
import '../../../../core/tema.dart';
import '../../../../models/info_desa.dart' show teks;
import '../../../../models/staf.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import 'komponen_staf.dart';

/// Rincian surat e-Surat untuk admin/kades: unduh PDF bernomor, tandai dikirim, unggah PDF ber-TTE, batal cetak.
class LayarDetailAdmin extends StatefulWidget {
  const LayarDetailAdmin({super.key, required this.awal});

  final SuratStaf awal;

  @override
  State<LayarDetailAdmin> createState() => _LayarDetailAdminState();
}

class _LayarDetailAdminState extends State<LayarDetailAdmin> {
  SuratStaf? _s;
  String? _galat;
  bool _kirim = false;
  double? _kemajuan;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await context.read<Sesi>().api.get('/admin/surat/${widget.awal.id}');
      if (mounted) setState(() => _s = SuratStaf.dariJson((d as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  String get _jalur => '/admin/surat/${widget.awal.id}';

  Future<void> _aksi(Future<dynamic> Function() kerja, String sukses) async {
    setState(() => _kirim = true);
    try {
      final d = await kerja();
      if (!mounted) return;
      final peringatan = d is Map ? d['peringatan'] : null;
      if (peringatan is List && peringatan.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            icon: const Icon(Icons.warning_amber_rounded, color: Warna.oranye, size: 40),
            title: Text(sukses),
            content: Text('Perhatian:\n• ${peringatan.join('\n• ')}'),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Mengerti'))],
          ),
        );
      } else {
        tampilkanPesan(context, sukses);
      }
      await _muat();
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.galatIsian('berkas') ?? e.galatIsian('tanggal_tte') ?? e.pesan);
    } finally {
      if (mounted) {
        setState(() {
          _kirim = false;
          _kemajuan = null;
        });
      }
    }
  }

  Future<void> _tandai() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sudah diunggah ke e-Surat?'),
        content: const Text('Tandai bila PDF bernomor sudah Anda unggah ke e-Surat kabupaten untuk ditandatangani.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Belum')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sudah')),
        ],
      ),
    );
    if (ya != true) return;
    await _aksi(() => context.read<Sesi>().api.post('$_jalur/tandai-dikirim'), 'Ditandai: menunggu TTE.');
  }

  Future<void> _unggah({required bool ganti}) async {
    String? alasan;
    if (ganti) {
      alasan = await mintaAlasan(
        context,
        judul: 'Ganti PDF ber-TTE',
        keterangan: 'Surat ini sudah ber-TTE. Tuliskan alasan penggantian berkas (tercatat di riwayat).',
        tombol: 'Lanjut pilih PDF',
        warna: Warna.zamrud,
      );
      if (alasan == null) return;
    }
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    final f = r.firstOrNull;
    if (f == null || f.path == null || !mounted) return;
    final tanggal = await showDatePicker(
      context: context,
      helpText: 'Tanggal TTE',
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (tanggal == null || !mounted) return;
    final tgl = '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}';
    final api = context.read<Sesi>().api;
    setState(() => _kemajuan = 0);
    await _aksi(
      () async => api.kirimBerkas(
        '$_jalur/unggah-tte',
        FormData.fromMap({'berkas': await MultipartFile.fromFile(f.path!, filename: f.name), 'tanggal_tte': tgl, 'alasan': ?alasan}),
        kemajuan: (v) => mounted ? setState(() => _kemajuan = v) : null,
      ),
      'PDF ber-TTE tersimpan. Warga sudah bisa mengunduh.',
    );
  }

  Future<void> _batal() async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Batal cetak',
      keterangan: 'Surat online kembali ke antrean kantor desa. Nomor e-Surat dilepas dari surat ini.',
      tombol: 'Batalkan cetak',
    );
    if (alasan == null || !mounted) return;
    await _aksi(() => context.read<Sesi>().api.post('$_jalur/batal-cetak', data: {'alasan': alasan}), 'Cetak dibatalkan.');
  }

  @override
  Widget build(BuildContext context) {
    final s = _s ?? widget.awal;
    final p = s.pemohon;
    final t = s.tahap;
    final namaPdf = (s.nomor ?? 'surat-${s.id}').replaceAll('/', '-');
    return Scaffold(
      appBar: AppBar(title: const Text('Rincian surat')),
      body: _s == null && _galat != null
          ? GagalMuat(pesan: _galat!, onUlang: _muat)
          : RefreshIndicator(
              color: Warna.zamrud,
              onRefresh: _muat,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Row(
                    children: [
                      CipTahap(s: s),
                      const SizedBox(width: 8),
                      Text(
                        s.offline ? 'Datang ke kantor' : 'Lewat aplikasi',
                        style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(s.surat, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  if (s.nomor != null)
                    Text(
                      s.nomor!,
                      style: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w800),
                    ),
                  const SizedBox(height: 14),
                  if (_kemajuan != null) ...[
                    LinearProgressIndicator(value: _kemajuan == 0 ? null : _kemajuan, color: Warna.zamrud, backgroundColor: Warna.mint),
                    const SizedBox(height: 12),
                  ],
                  _PanelAksi(
                    tahap: t,
                    sibuk: _kirim,
                    onUnduhPdf: () => unduhLaluBuka(context, '$_jalur/unduh', '$namaPdf.pdf'),
                    onBagikanPdf: () => unduhLaluBuka(context, '$_jalur/unduh', '$namaPdf.pdf', bagikan: true),
                    onUnduhAsli: () => unduhLaluBuka(context, '$_jalur/unduh?versi=asli', '$namaPdf-asli.pdf'),
                    onTandai: _tandai,
                    onUnggah: () => _unggah(ganti: t == 'ber_tte' || t == 'diambil'),
                    onBatal: _batal,
                    onVerifikasi: s.tautanVerifikasi == null ? null : () => bukaTautan(s.tautanVerifikasi!),
                  ),
                  const SizedBox(height: 14),
                  KartuBagian(
                    judul: 'Data surat',
                    ikon: Icons.badge_rounded,
                    anak: [
                      BarisData('Warga', teks(p?['nama']) ?? s.penduduk),
                      BarisData('NIK', teks(p?['nik']) ?? s.nik),
                      BarisData('Dusun', teks(p?['dusun']) ?? s.dusun),
                      BarisData('Pengantar', s.nomorPengantar),
                      BarisData('Tgl. pengantar', s.tanggalPengantar == null ? null : tanggalPendek(s.tanggalPengantar!)),
                      BarisData('Tgl. TTE', s.tanggalTte == null ? null : tanggalPendek(s.tanggalTte!)),
                    ],
                  ),
                  if (s.daftar('riwayat').isNotEmpty)
                    KartuBagian(
                      judul: 'Riwayat',
                      ikon: Icons.history_rounded,
                      anak: [
                        for (final r in s.daftar('riwayat').reversed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 5, right: 10),
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(color: warnaTahap(teks(r['ke'])), shape: BoxShape.circle),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        labelTahap[teks(r['ke'])] ?? teks(r['aksi']) ?? '-',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                      ),
                                      if (teks(r['catatan']) != null) Text(teks(r['catatan'])!, style: const TextStyle(fontSize: 12.5)),
                                      if (bacaWaktu(r['waktu']) != null)
                                        Text(
                                          waktuRelatif(bacaWaktu(r['waktu'])!),
                                          style: const TextStyle(color: Warna.teksRedup, fontSize: 11.5),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}

class _PanelAksi extends StatelessWidget {
  const _PanelAksi({
    required this.tahap,
    required this.sibuk,
    required this.onUnduhPdf,
    required this.onBagikanPdf,
    required this.onUnduhAsli,
    required this.onTandai,
    required this.onUnggah,
    required this.onBatal,
    this.onVerifikasi,
  });

  final String? tahap;
  final bool sibuk;
  final VoidCallback onUnduhPdf, onBagikanPdf, onUnduhAsli, onTandai, onUnggah, onBatal;
  final VoidCallback? onVerifikasi;

  @override
  Widget build(BuildContext context) {
    final t = tahap;
    final (judul, isi, ikon) = switch (t) {
      'antrean_admin' => ('Siapkan di web', 'Isi nomor e-Surat dan cetak PDF lewat menu Surat TTE di web OpenSID.', Icons.computer_rounded),
      'siap_tte' => (
        'Unggah ke e-Surat',
        'Unduh PDF bernomor, unggah ke e-Surat kabupaten, lalu tandai sudah dikirim.',
        Icons.cloud_upload_rounded,
      ),
      'dikirim_tte' => ('Menunggu TTE', 'Setelah ditandatangani di e-Surat, unggah PDF ber-TTE di sini.', Icons.hourglass_top_rounded),
      'ber_tte' || 'diambil' => ('Surat selesai', 'PDF ber-TTE tersimpan dan bisa diunduh warga.', Icons.verified_rounded),
      _ => ('Tidak ada tindakan', 'Surat ini tidak memerlukan tindakan.', Icons.info_rounded),
    };
    final w = warnaTahap(t);
    final adaPdf = t == 'siap_tte' || t == 'dikirim_tte' || t == 'ber_tte' || t == 'diambil';
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: w.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(14)),
                child: Icon(ikon, color: w),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    Text(isi, style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          if (adaPdf) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: sibuk ? null : onUnduhPdf,
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: Text(t == 'ber_tte' || t == 'diambil' ? 'PDF ber-TTE' : 'Buka PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'Bagikan PDF',
                  onPressed: sibuk ? null : onBagikanPdf,
                  icon: const Icon(Icons.share_rounded),
                ),
              ],
            ),
          ],
          if (t == 'siap_tte') ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: sibuk ? null : onTandai,
              icon: const Icon(Icons.send_rounded),
              label: const Text('Tandai sudah dikirim ke e-Surat'),
            ),
          ],
          if (t == 'siap_tte' || t == 'dikirim_tte') ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: t == 'dikirim_tte' ? Warna.zamrud : Warna.zamrudTua),
              onPressed: sibuk ? null : onUnggah,
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Unggah PDF ber-TTE'),
            ),
          ],
          if (t == 'ber_tte' || t == 'diambil') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: sibuk ? null : onUnduhAsli,
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('PDF sebelum TTE'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: sibuk ? null : onUnggah,
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: const Text('Ganti berkas'),
                  ),
                ),
              ],
            ),
            if (onVerifikasi != null)
              TextButton.icon(
                onPressed: onVerifikasi,
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text('Buka tautan verifikasi'),
              ),
          ],
          if (t == 'siap_tte' || t == 'dikirim_tte') ...[
            const SizedBox(height: 4),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Warna.koral),
              onPressed: sibuk ? null : onBatal,
              icon: const Icon(Icons.undo_rounded),
              label: const Text('Batal cetak'),
            ),
          ],
        ],
      ),
    );
  }
}
