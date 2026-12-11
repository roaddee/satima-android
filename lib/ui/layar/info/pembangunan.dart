import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tautan.dart';
import '../../../core/tema.dart';
import '../../../models/info.dart';
import '../../komponen/daftar_berhalaman.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';
import 'galeri.dart';

/// Daftar kegiatan pembangunan desa dengan progres dan anggaran.
class LayarPembangunan extends StatelessWidget {
  const LayarPembangunan({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembangunan desa')),
      body: DaftarBerhalaman<Pembangunan>(
        muat: (h) async => halamanDari(await api.get('/pembangunan', query: {'halaman': h, 'per_halaman': 15}), Pembangunan.dariJson),
        jarak: 16,
        kosong: const Kosong(
          ikon: Icons.engineering_rounded,
          judul: 'Belum ada kegiatan',
          isi: 'Kegiatan pembangunan desa akan tampil di sini, lengkap dengan progresnya.',
        ),
        pembuat: (c, p, i) => Muncul(
          tunda: Duration(milliseconds: (i % 10) * 50),
          geser: 14,
          child: KartuPembangunan(
            p: p,
            onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => LayarDetailPembangunan(awal: p))),
          ),
        ),
      ),
    );
  }
}

class KartuPembangunan extends StatelessWidget {
  const KartuPembangunan({super.key, required this.p, this.onTap});

  final Pembangunan p;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: EdgeInsets.zero,
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Ukuran.radius)),
          child: SizedBox(
            height: 150,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GambarJaringan(url: p.foto, ikon: Icons.engineering_rounded),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black54],
                    ),
                  ),
                ),
                if (p.tahun != null)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(gradient: Warna.gradienEmas, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        'TA ${p.tahun}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Warna.zamrudTua),
                      ),
                    ),
                  ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Text(
                    p.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.lokasi != null)
                Row(
                  children: [
                    const Icon(Icons.place_rounded, size: 15, color: Warna.koral),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        p.lokasi!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Warna.teksRedup, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 10),
              BilahProgres(persen: p.persen),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.payments_rounded, size: 16, color: Warna.zamrud),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      rupiah(p.anggaran),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.zamrudTua),
                    ),
                  ),
                  if (p.sumberDana != null)
                    Flexible(
                      child: Text(
                        p.sumberDana!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Bilah progres beranimasi dengan label persen.
class BilahProgres extends StatelessWidget {
  const BilahProgres({super.key, required this.persen});

  final double persen;

  @override
  Widget build(BuildContext context) {
    final selesai = persen >= 1;
    return Row(
      children: [
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: persen),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 9,
                backgroundColor: Warna.mint,
                color: selesai ? Warna.zamrud : Warna.emas,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          selesai ? 'Selesai' : '${(persen * 100).round()}%',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: selesai ? Warna.zamrud : Warna.oranye),
        ),
      ],
    );
  }
}

class LayarDetailPembangunan extends StatefulWidget {
  const LayarDetailPembangunan({super.key, required this.awal});

  final Pembangunan awal;

  @override
  State<LayarDetailPembangunan> createState() => _LayarDetailPembangunanState();
}

class _LayarDetailPembangunanState extends State<LayarDetailPembangunan> {
  late Pembangunan _p = widget.awal;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final d = await context.read<Sesi>().api.get('/pembangunan/${widget.awal.id}');
      if (mounted) setState(() => _p = Pembangunan.dariJson((d as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final dok = p.dokumentasi.where((d) => d.gambar != null).toList();
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: Warna.zamrudTua,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    onTap: p.foto == null ? null : () => bukaPenampil(context, [p.foto!], 0, judul: [p.judul]),
                    child: GambarJaringan(url: p.foto, ikon: Icons.engineering_rounded),
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black38, Colors.transparent, Colors.black45],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            sliver: SliverList.list(
              children: [
                Text(p.judul, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Progres pekerjaan', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      BilahProgres(persen: p.persen),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _Angka(label: 'Anggaran', nilai: rupiah(p.anggaran), warna: Warna.zamrudTua),
                          ),
                          if (p.realisasi != null && p.realisasi! > 0)
                            Expanded(
                              child: _Angka(label: 'Realisasi', nilai: rupiah(p.realisasi), warna: Warna.oranye),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_memuat)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
                  ),
                if (_galat != null) TextButton.icon(onPressed: _muat, icon: const Icon(Icons.refresh_rounded), label: Text(_galat!)),
                const SizedBox(height: 16),
                Kartu(
                  child: Column(
                    children: [
                      _Baris(ikon: Icons.place_rounded, label: 'Lokasi', isi: p.lokasi),
                      _Baris(ikon: Icons.calendar_month_rounded, label: 'Tahun anggaran', isi: p.tahun?.toString()),
                      _Baris(ikon: Icons.account_balance_wallet_rounded, label: 'Sumber dana', isi: p.sumberDana),
                      _Baris(ikon: Icons.handyman_rounded, label: 'Pelaksana', isi: p.pelaksana),
                      _Baris(ikon: Icons.straighten_rounded, label: 'Volume', isi: p.volume),
                      _Baris(ikon: Icons.schedule_rounded, label: 'Waktu', isi: p.waktu),
                      _Baris(ikon: Icons.category_rounded, label: 'Sifat proyek', isi: p.sifatProyek),
                      _Baris(ikon: Icons.volunteer_activism_rounded, label: 'Manfaat', isi: p.manfaat),
                    ],
                  ),
                ),
                if (p.sumberBiaya.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Kartu(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Rincian sumber biaya', style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        for (final e in p.sumberBiaya.entries)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(e.key, style: const TextStyle(color: Warna.teksRedup)),
                                ),
                                Text(rupiah(e.value), style: const TextStyle(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (p.keterangan != null) ...[const SizedBox(height: 16), Text(p.keterangan!, style: const TextStyle(height: 1.55))],
                if (p.lat != null && p.lng != null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (!await bukaPeta(p.lat!, p.lng!) && context.mounted) tampilkanPesan(context, 'Tidak bisa membuka peta.');
                    },
                    icon: const Icon(Icons.map_rounded),
                    label: const Text('Lihat lokasi di peta'),
                  ),
                ],
                if (dok.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const JudulBagian(judul: 'Dokumentasi progres'),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 170,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: dok.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (c, i) {
                        final d = dok[i];
                        return GestureDetector(
                          onTap: () => bukaPenampil(c, [for (final x in dok) x.gambar!], i, judul: [for (final x in dok) x.keterangan]),
                          child: SizedBox(
                            width: 150,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        GambarJaringan(url: d.gambar),
                                        if (d.persentase != null)
                                          Positioned(
                                            right: 6,
                                            top: 6,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(color: Warna.zamrud, borderRadius: BorderRadius.circular(10)),
                                              child: Text(
                                                d.persentase!,
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  d.tanggal != null ? tanggalPendek(d.tanggal!) : (d.keterangan ?? ''),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5, color: Warna.teksRedup),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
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

class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.nilai, required this.warna});

  final String label, nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          nilai,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: warna),
        ),
      ),
    ],
  );
}

class _Baris extends StatelessWidget {
  const _Baris({required this.ikon, required this.label, required this.isi});

  final IconData ikon;
  final String label;
  final String? isi;

  @override
  Widget build(BuildContext context) {
    if (isi == null || isi!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(10)),
            child: Icon(ikon, size: 17, color: Warna.zamrud),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                Text(isi!, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
