import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tautan.dart';
import '../../../core/tema.dart';
import '../../../models/info.dart';
import '../../komponen/komponen.dart';
import '../../komponen/sumber_informasi.dart';
import '../../komponen/surat_komponen.dart';
import 'galeri.dart';

/// Rincian artikel/agenda: gambar besar, isi HTML, gambar lain.
class LayarDetailArtikel extends StatefulWidget {
  const LayarDetailArtikel({super.key, required this.id, this.awal});

  final int id;

  /// Ringkasan yang sudah ada (judul & gambar tampil lebih dulu).
  final Artikel? awal;

  @override
  State<LayarDetailArtikel> createState() => _LayarDetailArtikelState();
}

class _LayarDetailArtikelState extends State<LayarDetailArtikel> {
  Artikel? _a;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _a = widget.awal;
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/artikel/${widget.id}');
      if (mounted) setState(() => _a = Artikel.dariJson((d as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    if (a == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _galat != null ? GagalMuat(pesan: _galat!, onUlang: _muat) : const CircularProgressIndicator(color: Warna.zamrud),
        ),
      );
    }
    final gambarSemua = [if (a.gambar != null) a.gambar!, ...a.gambarLain];
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: a.gambar == null ? 0 : 280,
            pinned: true,
            backgroundColor: Warna.zamrudTua,
            foregroundColor: Colors.white,
            actions: [
              if (a.url != null)
                IconButton(
                  tooltip: 'Bagikan',
                  icon: const Icon(Icons.share_rounded),
                  onPressed: () => SharePlus.instance.share(ShareParams(text: '${a.judul}\n${a.url}')),
                ),
            ],
            flexibleSpace: a.gambar == null
                ? null
                : FlexibleSpaceBar(
                    background: GestureDetector(
                      onTap: () => bukaPenampil(context, gambarSemua, 0),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Hero(tag: 'artikel-${a.id}', child: GambarJaringan(url: a.gambar)),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x66000000), Colors.transparent, Color(0x22000000)],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (a.kategori != null) CipStatus(label: a.kategori!, warna: Warna.zamrud),
                  const SizedBox(height: 10),
                  Text(a.judul, style: Theme.of(context).textTheme.headlineSmall?.copyWith(height: 1.25)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      if (a.penulis != null) _Meta(Icons.person_rounded, a.penulis!),
                      if (a.terbit != null) _Meta(Icons.schedule_rounded, tanggalPendek(a.terbit!)),
                      _Meta(Icons.visibility_rounded, '${a.dibaca}× dibaca'),
                    ],
                  ),
                  if (a.agenda != null) ...[const SizedBox(height: 16), KartuAgenda(agenda: a.agenda!)],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: a.isi == null
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: HtmlWidget(
                      a.isi!,
                      textStyle: const TextStyle(fontSize: 15.5, height: 1.65, color: Warna.teks),
                      onTapUrl: (u) => bukaTautan(u),
                      onTapImage: (m) {
                        final src = m.sources.firstOrNull?.url;
                        if (src != null) bukaPenampil(context, [src], 0);
                      },
                      customStylesBuilder: (e) => switch (e.localName) {
                        'img' => {'border-radius': '12px'},
                        'table' => {'border': '1px solid #E3EAE6'},
                        _ => null,
                      },
                    ),
                  ),
          ),
          if (a.gambarLain.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  itemCount: a.gambarLain.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => bukaPenampil(context, gambarSemua, i + (a.gambar == null ? 0 : 1)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(width: 150, child: GambarJaringan(url: a.gambarLain[i])),
                    ),
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TautanSumber(
                label: 'Sumber: situs resmi desa',
                url: a.url ?? context.read<Sesi>().alamat ?? '',
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.ikon, this.teks);

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(ikon, size: 15, color: Warna.teksRedup),
      const SizedBox(width: 4),
      Text(teks, style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
    ],
  );
}

/// Kartu waktu & tempat agenda.
class KartuAgenda extends StatelessWidget {
  const KartuAgenda({super.key, required this.agenda});

  final Agenda agenda;

  @override
  Widget build(BuildContext context) {
    final w = agenda.waktu;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Warna.emasMuda, borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
      child: Row(
        children: [
          if (w != null) KotakTanggal(t: w),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (w != null)
                  Text(
                    '${namaHari(w)}, ${jam('${w.hour}:${w.minute.toString().padLeft(2, '0')}')}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                if (agenda.lokasi != null) Text('📍 ${agenda.lokasi}', style: const TextStyle(fontSize: 13)),
                if (agenda.koordinator != null)
                  Text('Koordinator: ${agenda.koordinator}', style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kalender kecil: bulan di atas, tanggal besar.
class KotakTanggal extends StatelessWidget {
  const KotakTanggal({super.key, required this.t, this.lalu = false});

  final DateTime t;
  final bool lalu;

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: bayanganLembut(),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 3),
          color: lalu ? Warna.teksRedup : Warna.koral,
          child: Text(
            bulanPendek(t),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text('${t.day}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.1)),
        ),
      ],
    ),
  );
}
