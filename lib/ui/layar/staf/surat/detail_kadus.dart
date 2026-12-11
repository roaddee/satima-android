import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/info_desa.dart' show teks;
import '../../../../models/staf.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import '../../warga/surat/form_permohonan.dart' show tanggalIsian;
import 'komponen_staf.dart';

/// Rincian permohonan untuk Kepala Dusun: data pemohon, isian, syarat, lalu setujui/tolak.
class LayarDetailKadus extends StatefulWidget {
  const LayarDetailKadus({super.key, required this.awal});

  final SuratStaf awal;

  @override
  State<LayarDetailKadus> createState() => _LayarDetailKadusState();
}

class _LayarDetailKadusState extends State<LayarDetailKadus> {
  SuratStaf? _s;
  String? _galat;
  bool _kirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await context.read<Sesi>().api.get('/kadus/antrean/${widget.awal.id}');
      if (mounted) setState(() => _s = SuratStaf.dariJson((d as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _setujui() async {
    final hasil = await showModalBottomSheet<({String nomor, DateTime tanggal})>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _LembarSetujui(),
    );
    if (hasil == null || !mounted) return;
    setState(() => _kirim = true);
    try {
      final d = await context.read<Sesi>().api.post(
        '/kadus/antrean/${widget.awal.id}/setujui',
        data: {'nomor_pengantar': hasil.nomor, 'tanggal_pengantar': tanggalIsian(hasil.tanggal)},
      );
      final peringatan = d is Map ? d['peringatan'] : null;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.verified_rounded, color: Warna.zamrud, size: 44),
          title: const Text('Disetujui'),
          content: Text(
            'Permohonan diteruskan ke kantor desa dengan pengantar ${hasil.nomor}.'
            '${peringatan is List && peringatan.isNotEmpty ? '\n\nPerhatian: ${peringatan.join(' ')}' : ''}',
            textAlign: TextAlign.center,
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Oke'))],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.galatIsian('nomor_pengantar') ?? e.galatIsian('tanggal_pengantar') ?? e.pesan);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  Future<void> _tolak() async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Tolak permohonan',
      keterangan: 'Warga akan menerima pesan berisi alasan ini dan bisa mengajukan ulang setelah melengkapi.',
      tombol: 'Tolak permohonan',
    );
    if (alasan == null || !mounted) return;
    setState(() => _kirim = true);
    try {
      await context.read<Sesi>().api.post('/kadus/antrean/${widget.awal.id}/tolak', data: {'alasan': alasan});
      if (mounted) {
        tampilkanPesan(context, 'Permohonan ditolak. Warga sudah diberi tahu.');
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s ?? widget.awal;
    final p = s.pemohon;
    final boleh = _s?.mentah['boleh_putus'] == true && s.tahap == 'menunggu_kadus';
    final alasanTidak = teks(_s?.mentah['alasan_tidak_boleh']);
    final putaran = s.daftar('putaran');
    return Scaffold(
      appBar: AppBar(title: const Text('Permohonan warga')),
      body: _s == null && _galat != null
          ? GagalMuat(pesan: _galat!, onUlang: _muat)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              children: [
                Row(
                  children: [
                    CipTahap(s: s),
                    const Spacer(),
                    if (s.diperbarui != null)
                      Text(waktuRelatif(s.diperbarui!), style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(s.surat, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                if (_s == null)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: Warna.zamrud),
                    ),
                  ),
                if (_s != null) ...[
                  KartuBagian(
                    judul: 'Pemohon',
                    ikon: Icons.person_rounded,
                    anak: [
                      BarisData('Nama', teks(p?['nama']) ?? s.penduduk),
                      BarisData('NIK', teks(p?['nik']) ?? s.nik),
                      BarisData(
                        'Alamat',
                        [
                          teks(p?['alamat_sekarang']),
                          if (p?['rt'] != null) 'RT ${p!['rt']}',
                          if (p?['rw'] != null) 'RW ${p!['rw']}',
                        ].whereType<String>().join(', '),
                      ),
                      BarisData('Dusun', teks(p?['dusun']) ?? s.dusun),
                      BarisData('No. HP', teks(s.mentah['no_hp_aktif'])),
                    ],
                  ),
                  if (s.isian.isNotEmpty)
                    KartuBagian(
                      judul: 'Isian permohonan',
                      ikon: Icons.edit_note_rounded,
                      anak: [for (final e in s.isian.entries) BarisData(e.key, e.value)],
                    ),
                  KartuBagian(
                    judul: 'Syarat',
                    ikon: Icons.fact_check_rounded,
                    anak: [
                      if (s.daftar('syarat').isEmpty) const Text('Tidak ada syarat.', style: TextStyle(color: Warna.teksRedup)),
                      for (final y in s.daftar('syarat'))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(y['dokumen_id'] != null ? Icons.description_rounded : Icons.inventory_rounded, color: Warna.langit),
                          title: Text('${y['nama']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${y['dokumen'] ?? '-'}'),
                          trailing: y['dokumen_id'] == null
                              ? null
                              : IconButton(
                                  tooltip: 'Lihat dokumen',
                                  icon: const Icon(Icons.visibility_rounded, color: Warna.zamrud),
                                  onPressed: () => unduhLaluBuka(
                                    context,
                                    '/kadus/antrean/${s.id}/syarat/${y['dokumen_id']}',
                                    'syarat-${y['dokumen_id']}',
                                  ),
                                ),
                        ),
                    ],
                  ),
                  if (teks(s.mentah['keterangan']) != null)
                    KartuBagian(judul: 'Catatan warga', ikon: Icons.chat_rounded, anak: [Text(teks(s.mentah['keterangan'])!)]),
                  if (putaran.isNotEmpty)
                    KartuBagian(
                      judul: 'Riwayat keputusan',
                      ikon: Icons.history_rounded,
                      anak: [
                        for (final r in putaran)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              'Putaran ${r['putaran']}: ${r['status'] ?? '-'}'
                              '${r['nomor_pengantar'] != null ? ' · ${r['nomor_pengantar']}' : ''}'
                              '${r['alasan'] != null ? ' · ${r['alasan']}' : ''}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                      ],
                    ),
                  if (!boleh && alasanTidak != null && s.tahap == 'menunggu_kadus') PanelPesan(pesan: alasanTidak, galat: false),
                  if (s.nomorPengantar != null)
                    KartuBagian(
                      judul: 'Pengantar',
                      ikon: Icons.receipt_long_rounded,
                      anak: [
                        BarisData('Nomor', s.nomorPengantar),
                        BarisData('Tanggal', s.tanggalPengantar == null ? null : tanggalPanjang(s.tanggalPengantar!)),
                      ],
                    ),
                ],
              ],
            ),
      bottomNavigationBar: boleh
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Warna.koral,
                          minimumSize: const Size.fromHeight(54),
                          side: const BorderSide(color: Warna.koral),
                        ),
                        onPressed: _kirim ? null : _tolak,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                        onPressed: _kirim ? null : _setujui,
                        icon: _kirim
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Icon(Icons.check_rounded),
                        label: const Text('Setujui'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _LembarSetujui extends StatefulWidget {
  const _LembarSetujui();

  @override
  State<_LembarSetujui> createState() => _LembarSetujuiState();
}

class _LembarSetujuiState extends State<_LembarSetujui> {
  final _nomor = TextEditingController();
  DateTime _tanggal = DateTime.now();

  @override
  void dispose() {
    _nomor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Setujui permohonan', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text(
          'Isi nomor dan tanggal surat pengantar Kadus. Nomor ini ikut tercetak di surat desa.',
          style: TextStyle(color: Warna.teksRedup),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nomor,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Nomor surat pengantar *', hintText: 'Contoh: 012/KAJA/XII/2026'),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
          onTap: () async {
            final t = await showDatePicker(context: context, initialDate: _tanggal, firstDate: DateTime(2020), lastDate: DateTime.now());
            if (t != null) setState(() => _tanggal = t);
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Tanggal pengantar *', suffixIcon: Icon(Icons.calendar_month_rounded)),
            child: Text(tanggalPanjang(_tanggal)),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _nomor.text.trim().isEmpty ? null : () => Navigator.pop(context, (nomor: _nomor.text.trim(), tanggal: _tanggal)),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Setujui & teruskan ke kantor desa'),
        ),
      ],
    ),
  );
}
