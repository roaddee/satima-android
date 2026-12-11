import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/tema.dart';

/// Muncul pelan dari bawah (untuk animasi bertahap di beranda).
class Muncul extends StatefulWidget {
  const Muncul({super.key, required this.child, this.tunda = Duration.zero, this.geser = 24});

  final Widget child;
  final Duration tunda;
  final double geser;

  @override
  State<Muncul> createState() => _MunculState();
}

class _MunculState extends State<Muncul> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final _kurva = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.tunda, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _kurva,
    builder: (_, child) => Opacity(
      opacity: _kurva.value,
      child: Transform.translate(offset: Offset(0, widget.geser * (1 - _kurva.value)), child: child),
    ),
    child: widget.child,
  );
}

/// Latar hijau bergradien dengan ornamen lingkaran & motif garis lembut.
class LatarGradien extends StatelessWidget {
  const LatarGradien({super.key, required this.child, this.radiusBawah = 32, this.gradien = Warna.gradienUtama});

  final Widget child;
  final double radiusBawah;
  final Gradient gradien;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.vertical(bottom: Radius.circular(radiusBawah)),
    child: DecoratedBox(
      decoration: BoxDecoration(gradient: gradien),
      child: CustomPaint(painter: _OrnamenPainter(), child: child),
    ),
  );
}

class _OrnamenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final isi = Paint()..color = Colors.white.withValues(alpha: 0.06);
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.05), size.width * 0.34, isi);
    canvas.drawCircle(Offset(size.width * 0.05, size.height * 1.02), size.width * 0.28, isi);

    // Motif terasering: lengkung-lengkung tipis di sudut kanan bawah.
    final garis = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final pusat = Offset(size.width * 1.05, size.height * 1.1);
    for (var i = 1; i <= 7; i++) {
      canvas.drawArc(Rect.fromCircle(center: pusat, radius: 26.0 * i + 30), math.pi, math.pi / 2, false, garis);
    }
    // Bintik emas kecil.
    final emas = Paint()..color = Warna.emas.withValues(alpha: 0.55);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.28), 3, emas);
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.42), 2, emas);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo desa bundar dengan bingkai putih; jatuh ke ikon bila gambar tak ada.
class LogoDesa extends StatelessWidget {
  const LogoDesa({super.key, this.url, this.ukuran = 48});

  final String? url;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final cadangan = Icon(Icons.account_balance_rounded, color: Warna.zamrud, size: ukuran * 0.5);
    return Container(
      width: ukuran,
      height: ukuran,
      padding: EdgeInsets.all(ukuran * 0.1),
      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: bayanganLembut()),
      child: ClipOval(
        child: url == null
            ? Center(child: cadangan)
            : CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.contain,
                errorWidget: (_, _, _) => Center(child: cadangan),
                placeholder: (_, _) => const SizedBox(),
              ),
      ),
    );
  }
}

class Kartu extends StatelessWidget {
  const Kartu({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.warna});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? warna;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: warna ?? Colors.white,
      borderRadius: BorderRadius.circular(Ukuran.radius),
      boxShadow: bayanganLembut(),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(Ukuran.radius),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// Tombol utama dengan status memuat.
class TombolUtama extends StatelessWidget {
  const TombolUtama({super.key, required this.label, this.onPressed, this.memuat = false, this.ikon});

  final String label;
  final VoidCallback? onPressed;
  final bool memuat;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: memuat ? null : onPressed,
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: memuat
          ? const SizedBox(
              key: ValueKey('m'),
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
            )
          : Row(
              key: const ValueKey('l'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label),
                if (ikon != null) ...[const SizedBox(width: 8), Icon(ikon, size: 20)],
              ],
            ),
    ),
  );
}

/// Kotak pesan galat/info di dalam formulir.
class PanelPesan extends StatelessWidget {
  const PanelPesan({super.key, required this.pesan, this.galat = true});

  final String pesan;
  final bool galat;

  @override
  Widget build(BuildContext context) {
    final w = galat ? Warna.koral : Warna.langit;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: w.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
        border: Border.all(color: w.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(galat ? Icons.error_outline_rounded : Icons.info_outline_rounded, color: w, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pesan,
              style: TextStyle(color: Color.lerp(w, Colors.black, 0.35), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon layanan berwarna di beranda.
class IkonLayanan extends StatelessWidget {
  const IkonLayanan({
    super.key,
    required this.ikon,
    required this.label,
    required this.warna,
    this.onTap,
    this.lencana,
  });

  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback? onTap;
  final String? lencana;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [warna.withValues(alpha: 0.16), warna.withValues(alpha: 0.28)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(ikon, color: Color.lerp(warna, Colors.black, 0.12), size: 28),
              ),
              if (lencana != null)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Warna.koral,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      lencana!,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Warna.teks),
          ),
        ],
      ),
    ),
  );
}

class JudulBagian extends StatelessWidget {
  const JudulBagian({super.key, required this.judul, this.aksi, this.onAksi});

  final String judul;
  final String? aksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Ukuran.jarak, 8, 8, 10),
    child: Row(
      children: [
        Expanded(child: Text(judul, style: Theme.of(context).textTheme.titleMedium)),
        if (aksi != null) TextButton(onPressed: onAksi, child: Text(aksi!)),
      ],
    ),
  );
}

/// Lembar "segera hadir" untuk fitur tahap berikutnya.
Future<void> tampilkanSegera(BuildContext context, String fitur, {IconData ikon = Icons.rocket_launch_rounded}) =>
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(gradient: Warna.gradienEmas, shape: BoxShape.circle),
              child: Icon(ikon, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 18),
            Text('$fitur segera hadir', style: Theme.of(c).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Fitur ini sedang disiapkan dan akan tersedia pada pembaruan aplikasi berikutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Warna.teksRedup),
            ),
            const SizedBox(height: 22),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Siap, ditunggu!')),
          ],
        ),
      ),
    );

void tampilkanPesan(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}

/// Avatar inisial bergradien.
class AvatarInisial extends StatelessWidget {
  const AvatarInisial({super.key, required this.inisial, this.ukuran = 46});

  final String inisial;
  final double ukuran;

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: Warna.gradienEmas,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
    ),
    child: Text(
      inisial,
      style: TextStyle(color: Warna.zamrudTua, fontWeight: FontWeight.w800, fontSize: ukuran * 0.36),
    ),
  );
}

/// Latar gradien setinggi [tinggi] (ditambah tinggi bilah status) di belakang [child]; isi di atasnya boleh
/// "menumpang" ke tepi bawah latar (kartu melayang) tanpa kehilangan area sentuh.
class LatarAtas extends StatelessWidget {
  const LatarAtas({super.key, required this.tinggi, required this.child});

  final double tinggi;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: tinggi + MediaQuery.paddingOf(context).top,
        child: const LatarGradien(child: SizedBox.expand()),
      ),
      child,
    ],
  );
}

/// Gambar dari server dengan latar gradien saat memuat/gagal.
class GambarJaringan extends StatelessWidget {
  const GambarJaringan({super.key, required this.url, this.fit = BoxFit.cover, this.ikon = Icons.image_rounded});

  final String? url;
  final BoxFit fit;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    final kosong = DecoratedBox(
      decoration: const BoxDecoration(gradient: Warna.gradienUtama),
      child: Center(child: Icon(ikon, color: Colors.white38, size: 36)),
    );
    if (url == null) return kosong;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, _) => Container(color: Warna.mint),
      errorWidget: (_, _, _) => kosong,
    );
  }
}

/// Pil pilihan (filter kategori).
class PilPilihan extends StatelessWidget {
  const PilPilihan({super.key, required this.label, required this.aktif, required this.onTap});

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Material(
      color: aktif ? Warna.zamrud : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: aktif ? Warna.zamrud : Warna.garis),
          ),
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: aktif ? Colors.white : Warna.teks),
          ),
        ),
      ),
    ),
  );
}
