import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tautan.dart';
import '../../../core/tema.dart';
import '../../../models/akun.dart' show TipeAkun, inisialNama;
import '../../../models/info.dart';
import '../../komponen/daftar_berhalaman.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';
import '../warga/layanan/lapak_saya.dart';
import 'galeri.dart';

/// Lapak desa: produk UMKM warga, filter kategori & cari, pesan lewat WhatsApp.
class LayarLapak extends StatefulWidget {
  const LayarLapak({super.key});

  @override
  State<LayarLapak> createState() => _LayarLapakState();
}

class _LayarLapakState extends State<LayarLapak> {
  List<Kategori> _kategori = [];
  int? _pilih;
  String _cari = '';
  Timer? _tunda;
  final _kunci = GlobalKey<DaftarBerhalamanState<Produk>>();

  @override
  void initState() {
    super.initState();
    _muatKategori();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    super.dispose();
  }

  Future<void> _muatKategori() async {
    try {
      final d = await context.read<Sesi>().api.get('/lapak/kategori');
      if (!mounted) return;
      setState(() => _kategori = [for (final k in (d as List? ?? const [])) if (k is Map) Kategori.dariJson(k.cast<String, dynamic>())]);
    } on ApiException {
      // Kategori opsional; daftar produk tetap tampil.
    }
  }

  void _ubah({int? kategori, String? cari, bool hapusKategori = false}) {
    setState(() {
      if (hapusKategori) _pilih = null;
      if (kategori != null) _pilih = kategori;
      if (cari != null) _cari = cari;
    });
    _kunci.currentState?.segarkan();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lapak desa'),
        actions: [
          if (context.read<Sesi>().akun?.tipe == TipeAkun.warga)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LayarLapakSaya())),
                icon: const Icon(Icons.store_mall_directory_rounded),
                label: const Text('Lapak saya'),
              ),
            ),
        ],
      ),
      body: DaftarBerhalaman<Produk>(
        key: _kunci,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        muat: (h) async => halamanDari(
          await api.get(
            '/lapak/produk',
            query: {'halaman': h, 'per_halaman': 20, 'kategori': ?_pilih, if (_cari.isNotEmpty) 'cari': _cari},
          ),
          Produk.dariJson,
        ),
        kepala: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: TextField(
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(hintText: 'Cari produk warga…', prefixIcon: Icon(Icons.search_rounded)),
                onChanged: (s) {
                  _tunda?.cancel();
                  _tunda = Timer(const Duration(milliseconds: 500), () => _ubah(cari: s.trim()));
                },
                onSubmitted: (s) => _ubah(cari: s.trim()),
              ),
            ),
            if (_kategori.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                  children: [
                    PilPilihan(label: 'Semua', aktif: _pilih == null, onTap: () => _ubah(hapusKategori: true)),
                    for (final k in _kategori) PilPilihan(label: k.nama, aktif: _pilih == k.id, onTap: () => _ubah(kategori: k.id)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
        grid: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.66,
        ),
        kosong: Kosong(
          ikon: Icons.storefront_rounded,
          judul: _cari.isEmpty ? 'Lapak masih sepi' : 'Produk tidak ditemukan',
          isi: _cari.isEmpty ? 'Produk UMKM warga desa akan tampil di sini.' : 'Coba kata kunci lain.',
        ),
        pembuat: (c, p, i) => Muncul(
          tunda: Duration(milliseconds: (i % 10) * 40),
          geser: 12,
          child: KartuProduk(p: p, onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => LayarDetailProduk(p: p)))),
        ),
      ),
    );
  }
}

class KartuProduk extends StatelessWidget {
  const KartuProduk({super.key, required this.p, this.onTap});

  final Produk p;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: EdgeInsets.zero,
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Ukuran.radius)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(tag: 'produk-${p.id}', child: GambarJaringan(url: p.foto.firstOrNull, ikon: Icons.shopping_bag_rounded)),
                if (p.diskon)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Warna.koral, borderRadius: BorderRadius.circular(10)),
                      child: Text(p.potongan!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.25)),
              const SizedBox(height: 4),
              Text(
                rupiah(p.hargaAkhir ?? p.harga),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.zamrud, fontSize: 15),
              ),
              if (p.diskon)
                Text(
                  rupiah(p.harga),
                  style: const TextStyle(decoration: TextDecoration.lineThrough, color: Warna.teksRedup, fontSize: 12),
                ),
              if (p.pelapak != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.storefront_rounded, size: 13, color: Warna.teksRedup),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(p.pelapak!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class LayarDetailProduk extends StatefulWidget {
  const LayarDetailProduk({super.key, required this.p});

  final Produk p;

  @override
  State<LayarDetailProduk> createState() => _LayarDetailProdukState();
}

class _LayarDetailProdukState extends State<LayarDetailProduk> {
  int _ke = 0;

  Future<void> _pesan() async {
    final p = widget.p;
    final wa = nomorWa(p.telepon);
    if (wa == null) {
      tampilkanPesan(context, 'Pelapak belum mencantumkan nomor WhatsApp.');
      return;
    }
    final ok = await bukaWa(wa, pesan: 'Halo ${p.pelapak ?? ''}, saya tertarik dengan "${p.nama}" di Lapak Desa. Apakah masih tersedia?');
    if (!ok && mounted) tampilkanPesan(context, 'Tidak bisa membuka WhatsApp.');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final foto = p.foto.isEmpty ? <String?>[null] : p.foto;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 330,
            pinned: true,
            backgroundColor: Warna.zamrudTua,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: foto.length,
                    onPageChanged: (i) => setState(() => _ke = i),
                    itemBuilder: (c, i) => GestureDetector(
                      onTap: p.foto.isEmpty ? null : () => bukaPenampil(c, p.foto, i, judul: [for (final _ in p.foto) p.nama]),
                      child: i == 0
                          ? Hero(tag: 'produk-${p.id}', child: GambarJaringan(url: foto[i], ikon: Icons.shopping_bag_rounded))
                          : GambarJaringan(url: foto[i]),
                    ),
                  ),
                  if (foto.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < foto.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _ke ? 20 : 7,
                              height: 7,
                              decoration: BoxDecoration(color: i == _ke ? Colors.white : Colors.white60, borderRadius: BorderRadius.circular(4)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
            sliver: SliverList.list(
              children: [
                if (p.kategori != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(10)),
                      child: Text(p.kategori!, style: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(p.nama, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 10,
                  children: [
                    Text(rupiah(p.hargaAkhir ?? p.harga), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Warna.zamrud)),
                    if (p.diskon)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(rupiah(p.harga), style: const TextStyle(decoration: TextDecoration.lineThrough, color: Warna.teksRedup)),
                      ),
                    if (p.satuan != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('/ ${p.satuan}', style: const TextStyle(color: Warna.teksRedup)),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Kartu(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      AvatarInisial(inisial: inisialNama(p.pelapak ?? 'Pelapak'), ukuran: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Pelapak', style: TextStyle(color: Warna.teksRedup, fontSize: 12)),
                            Text(p.pelapak ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      if (p.lat != null && p.lng != null)
                        IconButton.filledTonal(
                          tooltip: 'Lokasi',
                          onPressed: () => bukaPeta(p.lat!, p.lng!),
                          icon: const Icon(Icons.map_rounded),
                        ),
                    ],
                  ),
                ),
                if (p.deskripsi != null) ...[
                  const SizedBox(height: 18),
                  const Text('Deskripsi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text(p.deskripsi!, style: const TextStyle(height: 1.55)),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366), minimumSize: const Size.fromHeight(54)),
            onPressed: _pesan,
            icon: const Icon(Icons.chat_rounded),
            label: const Text('Pesan lewat WhatsApp'),
          ),
        ),
      ),
    );
  }
}

