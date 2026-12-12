import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/varian.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';

/// Tiga halaman perkenalan pada pembukaan pertama.
class LayarSambutan extends StatefulWidget {
  const LayarSambutan({super.key});

  @override
  State<LayarSambutan> createState() => _LayarSambutanState();
}

class _Halaman {
  const _Halaman(this.ikon, this.judul, this.isi, this.kartu, this.warna);
  final IconData ikon;
  final String judul, isi;
  final List<(IconData, String, String)> kartu;
  final Color warna;
}

const _halaman = [
  _Halaman(
    Icons.description_rounded,
    'Urus surat\ntanpa antre',
    'Ajukan surat keterangan dari rumah. Cukup isi formulir dan lampirkan syarat lewat ponsel.',
    [(Icons.check_circle_rounded, 'Surat Keterangan Usaha', 'Disetujui Kepala Dusun')],
    Warna.emas,
  ),
  _Halaman(
    Icons.travel_explore_rounded,
    'Pantau posisi\nsuratmu',
    'Lihat suratmu sedang di mana: Kepala Dusun, kantor desa, atau tanda tangan elektronik. Unduh PDF-nya begitu selesai.',
    [(Icons.verified_rounded, 'Sudah ber-TTE', 'Siap diunduh')],
    Warna.zamrudMuda,
  ),
  _Halaman(
    Icons.diversity_3_rounded,
    'Desa dalam\ngenggaman',
    'Kabar desa, agenda, bantuan, pengaduan, sampai lapak produk warga. Semua di satu aplikasi.',
    [(Icons.campaign_rounded, 'Agenda baru', 'Gotong royong Minggu pagi')],
    Warna.koral,
  ),
];

class _LayarSambutanState extends State<LayarSambutan> {
  final _pc = PageController();
  int _ke = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_ke < _halaman.length - 1) {
      _pc.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    } else {
      context.read<Sesi>().selesaiSambutan();
    }
  }

  @override
  Widget build(BuildContext context) {
    final akhir = _ke == _halaman.length - 1;
    return Scaffold(
      backgroundColor: Warna.zamrudTua,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Warna.gradienUtama),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                child: Row(
                  children: [
                    const _Merek(),
                    const Spacer(),
                    if (!akhir)
                      TextButton(
                        onPressed: () => context.read<Sesi>().selesaiSambutan(),
                        style: TextButton.styleFrom(foregroundColor: Colors.white70),
                        child: const Text('Lewati'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: _halaman.length,
                  onPageChanged: (i) => setState(() => _ke = i),
                  itemBuilder: (_, i) => _IsiHalaman(h: _halaman[i]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                child: Row(
                  children: [
                    for (var i = 0; i < _halaman.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(right: 6),
                        width: i == _ke ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _ke ? Warna.emas : Colors.white24,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    const Spacer(),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: akhir ? 160 : 64,
                      height: 64,
                      child: FilledButton(
                        onPressed: _lanjut,
                        style: FilledButton.styleFrom(
                          backgroundColor: Warna.emas,
                          foregroundColor: Warna.zamrudTua,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(64, 64),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                        ),
                        child: akhir
                            ? const Text('Mulai', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))
                            : const Icon(Icons.arrow_forward_rounded, size: 28),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Merek extends StatelessWidget {
  const _Merek();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(gradient: Warna.gradienEmas, borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.spa_rounded, color: Warna.zamrudTua, size: 20),
      ),
      const SizedBox(width: 10),
      const Text(
        Varian.namaAplikasi,
        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3),
      ),
    ],
  );
}

class _IsiHalaman extends StatelessWidget {
  const _IsiHalaman({required this.h});

  final _Halaman h;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Center(child: _Ilustrasi(h: h)),
        ),
        Text(
          h.judul,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 14),
        Text(h.isi, style: const TextStyle(color: Colors.white70, fontSize: 15.5, height: 1.5)),
        const SizedBox(height: 32),
      ],
    ),
  );
}

/// Lingkaran bercahaya dengan ikon besar dan kartu notifikasi melayang.
class _Ilustrasi extends StatelessWidget {
  const _Ilustrasi({required this.h});

  final _Halaman h;

  @override
  Widget build(BuildContext context) {
    final (ikonKartu, judulKartu, isiKartu) = h.kartu.first;
    return SizedBox(
      width: 300,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06)),
          ),
          Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.08)),
          ),
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [h.warna, Color.lerp(h.warna, Colors.white, 0.35)!]),
              boxShadow: [BoxShadow(color: h.warna.withValues(alpha: 0.45), blurRadius: 40, spreadRadius: 4)],
            ),
            child: Icon(h.ikon, color: Colors.white, size: 60),
          ),
          Positioned(
            bottom: 18,
            right: 0,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 10)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(10)),
                      child: Icon(ikonKartu, color: Warna.zamrud, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(judulKartu, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        Text(isiKartu, style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 30,
            left: 10,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Warna.emas),
            ),
          ),
        ],
      ),
    );
  }
}
