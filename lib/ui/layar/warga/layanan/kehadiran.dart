import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/layanan.dart';
import '../../../../models/ringkas.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';

/// Kehadiran perangkat desa hari ini + lapor bila tercatat hadir tapi tidak ada di kantor.
class LayarKehadiranPerangkat extends StatefulWidget {
  const LayarKehadiranPerangkat({super.key});

  @override
  State<LayarKehadiranPerangkat> createState() => _LayarKehadiranPerangkatState();
}

class _LayarKehadiranPerangkatState extends State<LayarKehadiranPerangkat> {
  List<KehadiranPerangkat>? _item;
  bool _tampil = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await context.read<Sesi>().api.get('/warga/kehadiran-perangkat');
      if (!mounted) return;
      setState(() {
        _tampil = d is! Map || d['tampilkan'] != false;
        _item = daftarDari(d).map(KehadiranPerangkat.dariJson).toList();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _lapor(KehadiranPerangkat k) async {
    final ket = TextEditingController();
    final kirim = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Laporkan ${k.nama}', style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 6),
            const Text(
              'Gunakan bila perangkat tercatat hadir tetapi tidak ada di kantor desa. Laporan dikirim ke desa, sekali sehari per perangkat.',
              style: TextStyle(color: Warna.teksRedup),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ket,
              minLines: 2,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Keterangan (opsional)', hintText: 'Contoh: pukul 10.00 meja pelayanan kosong'),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Warna.koral, minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.pop(c, true),
              icon: const Icon(Icons.flag_rounded),
              label: const Text('Kirim laporan'),
            ),
          ],
        ),
      ),
    );
    if (kirim != true || !mounted) return;
    try {
      await context.read<Sesi>().api.post('/warga/kehadiran-perangkat/${k.id}/lapor', data: {if (ket.text.trim().isNotEmpty) 'keterangan': ket.text.trim()});
      if (mounted) tampilkanPesan(context, 'Terima kasih, laporan Anda sudah diterima desa.');
      _muat();
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final hadir = item?.where((k) => k.hadir).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Kehadiran perangkat')),
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (item == null)
              Padding(
                padding: const EdgeInsets.only(top: 100),
                child: Center(child: _galat != null ? GagalMuat(pesan: _galat!, onUlang: _muat) : const CircularProgressIndicator(color: Warna.zamrud)),
              )
            else if (!_tampil || item.isEmpty)
              const Kosong(
                ikon: Icons.how_to_reg_rounded,
                judul: 'Belum ditampilkan',
                isi: 'Desa belum menampilkan kehadiran perangkat di layanan mandiri.',
              )
            else ...[
              Muncul(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: Warna.gradienUtama, borderRadius: BorderRadius.circular(Ukuran.radius)),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: item.isEmpty ? 0 : hadir / item.length,
                              strokeWidth: 7,
                              color: Warna.emas,
                              backgroundColor: Colors.white24,
                            ),
                            Text('$hadir/${item.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Hadir hari ini', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                            Text(tanggalPanjang(DateTime.now()), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < item.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Muncul(
                    tunda: Duration(milliseconds: 50 * (i + 1)),
                    geser: 10,
                    child: _Baris(k: item[i], onLapor: () => _lapor(item[i])),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.k, required this.onLapor});

  final KehadiranPerangkat k;
  final VoidCallback onLapor;

  @override
  Widget build(BuildContext context) {
    final warna = k.hadir ? Warna.zamrud : ((k.status ?? '').isEmpty ? Warna.teksRedup : Warna.oranye);
    return Kartu(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Stack(
            children: [
              ClipOval(child: SizedBox(width: 50, height: 50, child: GambarJaringan(url: k.foto, ikon: Icons.person_rounded))),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: warna, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                if (k.jabatan != null) Text(k.jabatan!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
                const SizedBox(height: 4),
                Text(
                  [
                    (k.status ?? '').isEmpty ? 'Belum absen' : k.status![0].toUpperCase() + k.status!.substring(1),
                    if (k.jamMasuk != null) 'masuk ${jam(k.jamMasuk)}',
                    if (k.jamKeluar != null) 'pulang ${jam(k.jamKeluar)}',
                  ].join(' · '),
                  style: TextStyle(color: warna, fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (k.sudahDilaporkan)
            const Tooltip(message: 'Sudah Anda laporkan hari ini', child: Icon(Icons.flag_rounded, color: Warna.koral))
          else if (k.bisaDilaporkan)
            IconButton(tooltip: 'Laporkan', onPressed: onLapor, icon: const Icon(Icons.outlined_flag_rounded, color: Warna.koral)),
        ],
      ),
    );
  }
}
