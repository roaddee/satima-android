import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/info.dart';
import '../../komponen/daftar_berhalaman.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';

/// Album galeri desa.
class LayarGaleri extends StatelessWidget {
  const LayarGaleri({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    return Scaffold(
      appBar: AppBar(title: const Text('Galeri desa')),
      body: DaftarBerhalaman<Album>(
        muat: (h) async => halamanDari(await api.get('/galeri', query: {'halaman': h, 'per_halaman': 20}), Album.dariJson),
        grid: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.86,
        ),
        kosong: const Kosong(ikon: Icons.photo_library_rounded, judul: 'Belum ada album', isi: 'Foto kegiatan desa akan tampil di sini.'),
        pembuat: (c, a, i) => Muncul(
          tunda: Duration(milliseconds: (i % 10) * 40),
          geser: 12,
          child: GestureDetector(
            onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => LayarAlbum(album: a))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(Ukuran.radius), boxShadow: bayanganLembut()),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GambarJaringan(url: a.sampul, ikon: Icons.photo_library_rounded),
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.photo_rounded, size: 13, color: Colors.white),
                                const SizedBox(width: 3),
                                Text('${a.jumlah}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(a.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LayarAlbum extends StatefulWidget {
  const LayarAlbum({super.key, required this.album});

  final Album album;

  @override
  State<LayarAlbum> createState() => _LayarAlbumState();
}

class _LayarAlbumState extends State<LayarAlbum> {
  final List<Foto> _semua = [];

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    return Scaffold(
      appBar: AppBar(title: Text(widget.album.nama)),
      body: DaftarBerhalaman<Foto>(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        muat: (h) async {
          final hasil = halamanDari(await api.get('/galeri/${widget.album.id}', query: {'halaman': h, 'per_halaman': 30}), Foto.dariJson);
          if (h == 1) _semua.clear();
          _semua.addAll(hasil.item);
          return hasil;
        },
        grid: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
        kosong: const Kosong(ikon: Icons.photo_rounded, judul: 'Album kosong', isi: 'Belum ada foto di album ini.'),
        pembuat: (c, f, i) => GestureDetector(
          onTap: () => bukaPenampil(c, [for (final x in _semua) x.gambar ?? ''], i, judul: [for (final x in _semua) x.nama]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Hero(tag: 'foto-$i', child: GambarJaringan(url: f.kecil)),
          ),
        ),
      ),
    );
  }
}

/// Penampil foto layar penuh: geser antarfoto, cubit untuk perbesar.
void bukaPenampil(BuildContext context, List<String> url, int awal, {List<String?>? judul}) {
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => _Penampil(url: url, awal: awal, judul: judul),
      transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
    ),
  );
}

class _Penampil extends StatefulWidget {
  const _Penampil({required this.url, required this.awal, this.judul});

  final List<String> url;
  final int awal;
  final List<String?>? judul;

  @override
  State<_Penampil> createState() => _PenampilState();
}

class _PenampilState extends State<_Penampil> {
  late int _ke = widget.awal;
  late final _pc = PageController(initialPage: widget.awal);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final judul = widget.judul?.elementAtOrNull(_ke);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text('${_ke + 1} / ${widget.url.length}', style: const TextStyle(color: Colors.white, fontSize: 16)),
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pc,
            itemCount: widget.url.length,
            onPageChanged: (i) => setState(() => _ke = i),
            itemBuilder: (_, i) => InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Hero(tag: 'foto-$i', child: GambarJaringan(url: widget.url[i], fit: BoxFit.contain)),
              ),
            ),
          ),
          if (judul != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 30),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]),
                ),
                child: Text(judul, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}
