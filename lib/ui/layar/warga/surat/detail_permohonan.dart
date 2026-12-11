import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/ringkas.dart';
import '../../../../models/surat.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import 'aksi_unduh.dart';
import 'form_permohonan.dart';

const _labelTahap = {
  'menunggu_kadus': 'Masuk ke Kepala Dusun',
  'ditolak_kadus': 'Dikembalikan Kepala Dusun',
  'antrean_admin': 'Diteruskan ke kantor desa',
  'siap_tte': 'Surat dicetak dan diberi nomor',
  'dikirim_tte': 'Dikirim ke e-Surat untuk TTE',
  'ber_tte': 'Surat sudah ditandatangani',
  'diambil': 'Surat diunduh',
  'dibatalkan': 'Permohonan dibatalkan',
};

const _labelAksi = {
  'ajukan': 'Permohonan diajukan',
  'ajukan_ulang': 'Permohonan diajukan ulang',
  'batal_permohonan': 'Dibatalkan oleh pemohon',
  'batal_cetak': 'Cetakan dibatalkan admin',
  'cetak': 'Surat dicetak',
  'tandai_dikirim': 'Dikirim ke e-Surat',
  'unggah_tte': 'PDF ber-TTE diunggah',
  'ganti_berkas_tte': 'Berkas TTE diperbarui',
  'diunduh_warga': 'Surat diunduh',
};

/// Rincian permohonan: linimasa posisi, data, syarat, riwayat, dan aksi.
class LayarDetailPermohonan extends StatefulWidget {
  const LayarDetailPermohonan({super.key, required this.id});

  final int id;

  @override
  State<LayarDetailPermohonan> createState() => _LayarDetailPermohonanState();
}

class _LayarDetailPermohonanState extends State<LayarDetailPermohonan> {
  PermohonanDetail? _p;
  FormatSurat? _format;
  String? _galat;
  bool _membatalkan = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final api = context.read<Sesi>().api;
    try {
      final d = await api.get('/warga/permohonan/${widget.id}');
      final p = PermohonanDetail.dariJson((d as Map).cast<String, dynamic>());
      if (mounted) {
        setState(() {
          _p = p;
          _galat = null;
        });
      }
      if (_format == null) {
        try {
          final f = await api.get('/warga/format');
          final cocok = daftarDari(f).map(FormatSurat.dariJson).where((x) => x.id == p.formatSuratId).firstOrNull;
          if (mounted) setState(() => _format = cocok);
        } on ApiException {
          // Label isian jatuh ke nama kunci.
        }
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  String _labelIsian(String kunci) =>
      _format?.isian.where((i) => i.kunci == kunci).firstOrNull?.label ??
      kunci.replaceAll('_', ' ').replaceFirstMapped(RegExp(r'^\w'), (m) => m[0]!.toUpperCase());

  Future<void> _perbaiki() async {
    final f = _format;
    final p = _p;
    if (f == null || p == null) {
      tampilkanPesan(context, 'Jenis surat ini tidak lagi tersedia di Layanan Mandiri. Hubungi kantor desa.');
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LayarFormPermohonan(format: f, perbaiki: p),
      ),
    );
    if (ok == true) await _muat();
  }

  Future<void> _batalkan() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Batalkan permohonan?'),
        content: const Text(
          'Permohonan yang dibatalkan tidak bisa dilanjutkan. Anda perlu mengajukan ulang bila masih membutuhkan surat ini.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tidak')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Warna.koral),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    setState(() => _membatalkan = true);
    try {
      await context.read<Sesi>().api.post('/warga/permohonan/${widget.id}/batal');
      if (mounted) tampilkanPesan(context, 'Permohonan dibatalkan.');
      await _muat();
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _membatalkan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _galat != null
              ? GagalMuat(pesan: _galat!, onUlang: _muat)
              : const CircularProgressIndicator(color: Warna.zamrud),
        ),
      );
    }
    final w = warnaPermohonan(status: p.status, langkah: p.langkah, bisaDiunduh: p.bisaDiunduh);
    return Scaffold(
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: _muat,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            LatarAtas(
              tinggi: 150,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BackButton(color: Colors.white),
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.surat,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (p.diajukan != null) 'Diajukan ${tanggalPendek(p.diajukan!)}',
                                if (p.nomor != null) 'No. ${p.nomor}',
                              ].join(' · '),
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            const SizedBox(height: 16),
                            _KartuPosisi(p: p, warna: w),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.bisaDiperbaiki || p.bisaDibatalkan) ...[
                    Row(
                      children: [
                        if (p.bisaDiperbaiki)
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _perbaiki,
                              style: FilledButton.styleFrom(
                                backgroundColor: Warna.oranye,
                                minimumSize: const Size.fromHeight(50),
                              ),
                              icon: const Icon(Icons.edit_note_rounded),
                              label: const Text('Perbaiki & ajukan ulang'),
                            ),
                          ),
                        if (p.bisaDiperbaiki && p.bisaDibatalkan) const SizedBox(width: 10),
                        if (p.bisaDibatalkan)
                          Expanded(
                            flex: p.bisaDiperbaiki ? 0 : 1,
                            child: OutlinedButton.icon(
                              onPressed: _membatalkan ? null : _batalkan,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Warna.koral,
                                minimumSize: const Size(0, 50),
                              ),
                              icon: const Icon(Icons.cancel_outlined),
                              label: Text(p.bisaDiperbaiki ? 'Batal' : 'Batalkan permohonan'),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!p.dibatalkan)
                    _Bagian(
                      judul: 'Posisi surat',
                      child: LinimasaSurat(
                        langkah: p.langkah,
                        tte: p.jalurTte,
                        dusun: p.dusun,
                        selesaiDiunduh: p.status == 4,
                      ),
                    ),
                  if (p.isian.values.any((v) => v.trim().isNotEmpty))
                    _Bagian(
                      judul: 'Data permohonan',
                      child: Column(
                        children: [
                          for (final e in p.isian.entries)
                            if (e.value.trim().isNotEmpty) _Baris(_labelIsian(e.key), e.value),
                        ],
                      ),
                    ),
                  if (p.syarat.isNotEmpty)
                    _Bagian(
                      judul: 'Syarat',
                      child: Column(
                        children: [
                          for (final s in p.syarat)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    s.buktiFisik ? Icons.storefront_rounded : Icons.task_alt_rounded,
                                    color: s.buktiFisik ? Warna.oranye : Warna.zamrud,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                                        Text(
                                          s.buktiFisik ? 'Dibawa ke kantor desa' : (s.dokumen ?? 'Dokumen terlampir'),
                                          style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (p.keterangan != null) _Bagian(judul: 'Catatan Anda', child: Text(p.keterangan!)),
                  if (p.riwayat.isNotEmpty)
                    _Bagian(
                      judul: 'Riwayat',
                      child: Column(
                        children: [
                          for (final r in p.riwayat.reversed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(color: Warna.zamrudMuda, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _labelAksi[r.aksi] ?? _labelTahap[r.ke] ?? r.aksi.replaceAll('_', ' '),
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                        ),
                                        if (r.waktu != null)
                                          Text(
                                            '${tanggalPendek(r.waktu!)} · ${jam('${_dd(r.waktu!.hour)}:${_dd(r.waktu!.minute)}')}',
                                            style: const TextStyle(color: Warna.teksRedup, fontSize: 12),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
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
}

String _dd(int n) => n.toString().padLeft(2, '0');

class _KartuPosisi extends StatelessWidget {
  const _KartuPosisi({required this.p, required this.warna});

  final PermohonanDetail p;
  final Color warna;

  @override
  Widget build(BuildContext context) => Kartu(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: warna.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
              child: Icon(
                p.dibatalkan
                    ? Icons.block_rounded
                    : p.perluDilengkapi
                    ? Icons.edit_note_rounded
                    : p.bisaDiunduh
                    ? Icons.verified_rounded
                    : Icons.hourglass_top_rounded,
                color: warna,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'POSISI SAAT INI',
                    style: TextStyle(
                      color: Warna.teksRedup,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    p.posisiLabel ?? p.statusLabel ?? '-',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (p.posisiKeterangan != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: warna.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
            child: Text(
              p.posisiKeterangan!,
              style: TextStyle(color: Color.lerp(warna, Colors.black, 0.45), fontSize: 13.5, height: 1.45),
            ),
          ),
        ],
        if (p.bisaDiunduh && p.suratTteId != null) ...[
          const SizedBox(height: 12),
          TombolUnduhSurat(suratTteId: p.suratTteId!, nama: p.surat, nomor: p.nomor, sudahDiunduh: p.status == 4),
        ],
      ],
    ),
  );
}

class _Bagian extends StatelessWidget {
  const _Bagian({required this.judul, required this.child});

  final String judul;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai);

  final String label, nilai;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: Text(nilai, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        ),
      ],
    ),
  );
}
