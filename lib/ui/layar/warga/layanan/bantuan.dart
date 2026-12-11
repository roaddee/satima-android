import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../core/unduh.dart';
import '../../../../models/layanan.dart';
import '../../../../models/ringkas.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import '../../umum/profil.dart' show samarkanNik;

/// Program bantuan sosial yang diterima warga dan keluarganya.
class LayarBantuan extends StatefulWidget {
  const LayarBantuan({super.key});

  @override
  State<LayarBantuan> createState() => _LayarBantuanState();
}

class _LayarBantuanState extends State<LayarBantuan> {
  List<Bantuan>? _item;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await context.read<Sesi>().api.get('/warga/bantuan');
      if (mounted) setState(() => _item = daftarDari(d).map(Bantuan.dariJson).toList());
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final aktif = item?.where((b) => b.aktif).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan sosial')),
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: _muat,
        child: item == null
            ? ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(child: _galat != null ? GagalMuat(pesan: _galat!, onUlang: _muat) : const CircularProgressIndicator(color: Warna.zamrud)),
                ],
              )
            : item.isEmpty
            ? ListView(
                children: const [
                  Kosong(
                    ikon: Icons.volunteer_activism_rounded,
                    judul: 'Belum ada bantuan',
                    isi: 'Anda dan keluarga belum terdaftar sebagai penerima program bantuan desa.',
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Muncul(
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(gradient: Warna.gradienUtama, borderRadius: BorderRadius.circular(Ukuran.radius)),
                      child: Row(
                        children: [
                          Text('$aktif', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'program bantuan sedang berjalan untuk Anda dan keluarga (${item.length} tercatat).',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Icon(Icons.volunteer_activism_rounded, color: Warna.emasMuda, size: 34),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < item.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Muncul(tunda: Duration(milliseconds: 80 * (i + 1)), geser: 14, child: KartuBantuan(b: item[i])),
                    ),
                ],
              ),
      ),
    );
  }
}

class KartuBantuan extends StatefulWidget {
  const KartuBantuan({super.key, required this.b});

  final Bantuan b;

  @override
  State<KartuBantuan> createState() => _KartuBantuanState();
}

class _KartuBantuanState extends State<KartuBantuan> {
  double? _kemajuan;

  Future<void> _unduh() async {
    setState(() => _kemajuan = 0);
    try {
      final jalur = await unduhBerkas(
        context.read<Sesi>().api,
        '/warga/bantuan/${widget.b.id}/kartu',
        'kartu-bantuan-${widget.b.id}',
        namaServer: true,
        kemajuan: (v) => mounted ? setState(() => _kemajuan = v) : null,
      );
      await bukaBerkas(jalur);
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _kemajuan = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.b;
    final periode = [if (b.mulai != null) tanggalPendek(b.mulai!), if (b.selesai != null) tanggalPendek(b.selesai!)].join(' – ');
    return Kartu(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu peserta bergaya kartu anggota.
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: b.aktif
                  ? const LinearGradient(colors: [Color(0xFF0B7A5E), Color(0xFF14B88A)], begin: Alignment.topLeft, end: Alignment.bottomRight)
                  : const LinearGradient(colors: [Color(0xFF6B7A75), Color(0xFF9AA8A3)]),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -10,
                  top: -10,
                  child: Icon(Icons.volunteer_activism_rounded, size: 90, color: Colors.white.withValues(alpha: 0.12)),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: b.aktif ? Warna.emas : Colors.white24, borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            b.aktif ? 'AKTIF' : 'SELESAI',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: b.aktif ? Warna.zamrudTua : Colors.white),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(b.labelSasaran, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(b.nama, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    Text(
                      b.nomorKartu ?? 'Tanpa nomor kartu',
                      style: const TextStyle(color: Colors.white, fontSize: 16, letterSpacing: 1.6, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [b.namaKartu, if (b.nikKartu != null) samarkanNik(b.nikKartu)].whereType<String>().join(' · '),
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (periode.isNotEmpty) _Info(ikon: Icons.date_range_rounded, teks: periode),
                if (b.asalDana != null) _Info(ikon: Icons.account_balance_rounded, teks: 'Sumber dana: ${b.asalDana}'),
                if (b.keterangan != null) ...[
                  const SizedBox(height: 4),
                  Text(b.keterangan!, style: const TextStyle(color: Warna.teksRedup, fontSize: 13, height: 1.45)),
                ],
                if (b.bisaDiunduh) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _kemajuan == null ? _unduh : null,
                    icon: _kemajuan == null
                        ? const Icon(Icons.download_rounded)
                        : SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, value: _kemajuan == 0 ? null : _kemajuan)),
                    label: const Text('Unduh kartu peserta'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.ikon, required this.teks});

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(ikon, size: 16, color: Warna.zamrud),
        const SizedBox(width: 8),
        Expanded(child: Text(teks, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
      ],
    ),
  );
}
