import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/info.dart';
import '../../komponen/daftar_berhalaman.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';
import 'agenda.dart';
import 'detail_artikel.dart';
import 'galeri.dart';
import 'lapak.dart';
import 'pembangunan.dart';
import 'perangkat_desa.dart';

/// Pintasan informasi desa (dipakai juga di Beranda).
const pintasanInfo = <(IconData, String, Color)>[
  (Icons.event_rounded, 'Agenda', Warna.ungu),
  (Icons.photo_library_rounded, 'Galeri', Warna.merahMuda),
  (Icons.construction_rounded, 'Pembangunan', Warna.oranye),
  (Icons.groups_rounded, 'Perangkat', Warna.zamrud),
  (Icons.storefront_rounded, 'Lapak', Warna.langit),
];

/// Buka layar informasi desa menurut nama layanan. Mengembalikan false bila tidak dikenal.
bool bukaInfo(BuildContext context, String layanan) {
  final Widget? layar = switch (layanan) {
    'Agenda' => const LayarAgenda(),
    'Galeri' => const LayarGaleri(),
    'Pembangunan' => const LayarPembangunan(),
    'Perangkat' || 'Perangkat Desa' => const LayarPerangkatDesa(),
    'Lapak' => const LayarLapak(),
    'Kabar' => const TabKabar(mandiri: true),
    _ => null,
  };
  if (layar == null) return false;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => layar));
  return true;
}

void bukaArtikel(BuildContext context, int id, {Artikel? awal}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LayarDetailArtikel(id: id, awal: awal)));

/// Tab Kabar: sorotan, pintasan informasi desa, kategori, dan daftar berita.
class TabKabar extends StatefulWidget {
  const TabKabar({super.key, this.mandiri = false});

  /// Dibuka sebagai layar sendiri (bukan tab): langsung memuat dan punya tombol kembali.
  final bool mandiri;

  @override
  State<TabKabar> createState() => TabKabarState();
}

class TabKabarState extends State<TabKabar> {
  final _kunci = GlobalKey<DaftarBerhalamanState<Artikel>>();
  List<Kategori> _kategori = [];
  List<Artikel> _sorotan = [];
  int? _pilih;
  bool _dimuat = false;

  @override
  void initState() {
    super.initState();
    if (widget.mandiri) muat();
  }

  /// Dipanggil saat tab dibuka: muat sekali, sesudahnya tarik untuk menyegarkan.
  void muat() {
    if (_dimuat) return;
    _dimuat = true;
    _muatKepala();
  }

  Future<void> _muatKepala() async {
    final api = context.read<Sesi>().api;
    try {
      final hasil = await Future.wait([
        api.get('/artikel/kategori'),
        api.get('/artikel', query: {'headline': 1, 'per_halaman': 5}),
      ]);
      if (!mounted) return;
      setState(() {
        _kategori = [for (final k in (hasil[0] as List? ?? const [])) if (k is Map) Kategori.dariJson(k.cast<String, dynamic>())];
        _sorotan = halamanDari(hasil[1], Artikel.dariJson).item;
      });
    } on ApiException {
      // Kepala opsional; daftar berita punya tampilan galatnya sendiri.
    }
  }

  void _pilihKategori(int? id) {
    setState(() => _pilih = id);
    _kunci.currentState?.segarkan();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    final atas = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: DaftarBerhalaman<Artikel>(
        key: _kunci,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        muat: (h) async {
          if (h == 1 && _dimuat) _muatKepala();
          return halamanDari(
            await api.get('/artikel', query: {'halaman': h, 'per_halaman': 10, 'kategori': ?_pilih}),
            Artikel.dariJson,
          );
        },
        kepala: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, atas + 18, 20, 22),
              decoration: const BoxDecoration(
                gradient: Warna.gradienUtama,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.mandiri) ...[
                        const BackButton(color: Colors.white),
                        const SizedBox(width: 4),
                      ],
                      const Text('Kabar Desa', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text('Berita, kegiatan, dan potensi desa dalam genggaman.', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final p in pintasanInfo)
                        Expanded(child: _Pintasan(ikon: p.$1, label: p.$2, onTap: () => bukaInfo(context, p.$2))),
                    ],
                  ),
                ],
              ),
            ),
            if (_sorotan.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('Sorotan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              ),
              const SizedBox(height: 10),
              _Sorotan(item: _sorotan),
            ],
            const SizedBox(height: 14),
            if (_kategori.isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    PilPilihan(label: 'Semua', aktif: _pilih == null, onTap: () => _pilihKategori(null)),
                    for (final k in _kategori) PilPilihan(label: k.nama, aktif: _pilih == k.id, onTap: () => _pilihKategori(k.id)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
        kosong: const Kosong(ikon: Icons.newspaper_rounded, judul: 'Belum ada kabar', isi: 'Berita desa terbaru akan tampil di sini.'),
        pembuat: (c, a, i) => Muncul(
          tunda: Duration(milliseconds: (i % 10) * 40),
          geser: 12,
          child: KartuBerita(a: a, onTap: () => bukaArtikel(c, a.id, awal: a)),
        ),
      ),
    );
  }
}

class _Pintasan extends StatelessWidget {
  const _Pintasan({required this.ikon, required this.label, required this.onTap});

  final IconData ikon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(ikon, color: Warna.emasMuda),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    ),
  );
}

class _Sorotan extends StatefulWidget {
  const _Sorotan({required this.item});

  final List<Artikel> item;

  @override
  State<_Sorotan> createState() => _SorotanState();
}

class _SorotanState extends State<_Sorotan> {
  final _pc = PageController(viewportFraction: 0.88);
  int _ke = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 200,
        child: PageView.builder(
          controller: _pc,
          itemCount: widget.item.length,
          onPageChanged: (i) => setState(() => _ke = i),
          itemBuilder: (c, i) {
            final a = widget.item[i];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Material(
                borderRadius: BorderRadius.circular(Ukuran.radius),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => bukaArtikel(c, a.id, awal: a),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GambarJaringan(url: a.gambar, ikon: Icons.newspaper_rounded),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(gradient: Warna.gradienEmas, borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                (a.kategori ?? 'Sorotan').toUpperCase(),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Warna.zamrudTua, letterSpacing: 0.5),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              a.judul,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16.5, height: 1.25),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      if (widget.item.length > 1) ...[
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.item.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _ke ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == _ke ? Warna.zamrud : Warna.garis, borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
      ],
    ],
  );
}

/// Kartu berita mendatar: gambar kecil di kiri, judul & waktu di kanan.
class KartuBerita extends StatelessWidget {
  const KartuBerita({super.key, required this.a, this.onTap});

  final Artikel a;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(10),
    onTap: onTap,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(width: 96, height: 88, child: GambarJaringan(url: a.gambar, ikon: Icons.newspaper_rounded)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (a.kategori != null)
                Text(
                  a.kategori!.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Warna.zamrud, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                ),
              const SizedBox(height: 2),
              Text(a.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, height: 1.3)),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (a.terbit != null) ...[
                    const Icon(Icons.schedule_rounded, size: 13, color: Warna.teksRedup),
                    const SizedBox(width: 3),
                    Text(waktuRelatif(a.terbit!), style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                    const SizedBox(width: 10),
                  ],
                  const Icon(Icons.visibility_rounded, size: 13, color: Warna.teksRedup),
                  const SizedBox(width: 3),
                  Text('${a.dibaca}', style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
