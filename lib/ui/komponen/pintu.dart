import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/tema.dart';

/// Gambar di balik pintu.
enum GambarPintu { agenda, kabar, galeri, pembangunan, perangkat, lapak }

/// Menu berbentuk pintu melengkung khas "Pintu Desa": daun pintunya membuka saat tampil dan memperlihatkan
/// gambar isi menunya. [info] berisi keterangan singkat, mis. "3 mendatang".
class PintuMenu extends StatefulWidget {
  const PintuMenu({
    super.key,
    required this.gambar,
    required this.label,
    required this.info,
    required this.onTap,
    this.tunda = Duration.zero,
  });

  final GambarPintu gambar;
  final String label;
  final String info;
  final VoidCallback onTap;
  final Duration tunda;

  @override
  State<PintuMenu> createState() => _PintuMenuState();
}

class _PintuMenuState extends State<PintuMenu> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final _buka = CurvedAnimation(parent: _c, curve: Curves.easeInOutCubic);
  bool _ditekan = false;
  bool _mulai = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mulai) return;
    _mulai = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      Future.delayed(widget.tunda, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _buka.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${widget.label}, ${widget.info}',
    excludeSemantics: true,
    onTap: widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _ditekan = true),
      onTapUp: (_) => setState(() => _ditekan = false),
      onTapCancel: () => setState(() => _ditekan = false),
      child: AnimatedScale(
        scale: _ditekan ? 0.94 : 1,
        duration: const Duration(milliseconds: 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 100 / 116,
              child: RepaintBoundary(
                child: CustomPaint(painter: _PintuPainter(widget.gambar, _buka, DateTime.now().day)),
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(widget.label, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            ),
            const SizedBox(height: 1),
            Text(
              widget.info,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Warna.zamrud, fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

const _krem = Color(0xFFFFF8E7);
const _kayu = Color(0xFF0A6650);
const _bata = Color(0xFFD9704A);
const _kulit = Color(0xFFE9B48A);
const _kulitTua = Color(0xFFC98D62);
const _hitam = Color(0xFF17332A);

/// Bantuan menggambar bentuk datar.
extension _Gambar on Canvas {
  void kotak(double x, double y, double w, double h, Color c, [double r = 0]) =>
      drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), Paint()..color = c);

  void bulat(double x, double y, double r, Color c) => drawCircle(Offset(x, y), r, Paint()..color = c);

  void garis(double x1, double y1, double x2, double y2, Color c, double tebal) => drawLine(
    Offset(x1, y1),
    Offset(x2, y2),
    Paint()
      ..color = c
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.round,
  );

  void segi(List<(double, double)> titik, Color c) =>
      drawPath(Path()..addPolygon([for (final (x, y) in titik) Offset(x, y)], true), Paint()..color = c);

  void miring(double x, double y, double derajat, VoidCallback isi) {
    save();
    translate(x, y);
    rotate(derajat * math.pi / 180);
    isi();
    restore();
  }
}

/// Bidang gambar 100 x 116 satuan.
class _PintuPainter extends CustomPainter {
  _PintuPainter(this.gambar, this.buka, this.tanggal) : super(repaint: buka);

  final GambarPintu gambar;
  final Animation<double> buka;
  final int tanggal;

  /// Bingkai melengkung elips dengan jarak [d] dari tepi.
  Path _lengkung(double d) {
    final kiri = 4 + d, kanan = 96 - d, atas = 1 + d, bawah = 108.0;
    return Path()
      ..moveTo(kiri, bawah)
      ..lineTo(kiri, 48)
      ..arcToPoint(Offset(kanan, 48), radius: Radius.elliptical((kanan - kiri) / 2, 48 - atas))
      ..lineTo(kanan, bawah)
      ..close();
  }

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 100);

    final luar = _lengkung(0);
    c.drawPath(
      luar.shift(const Offset(0, 5)),
      Paint()
        ..color = Warna.zamrudTua.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    c.drawPath(luar, Paint()..color = Colors.white);
    c.drawPath(
      _lengkung(2.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = Warna.gradienEmas.createShader(const Rect.fromLTWH(0, 0, 100, 110)),
    );

    final dalam = _lengkung(5.5);
    c.save();
    c.clipPath(dalam);
    final (langitAtas, langitBawah, lantai) = switch (gambar) {
      GambarPintu.agenda => (Warna.zamrudTua, Warna.zamrud, const Color(0xFF053D2F)),
      GambarPintu.kabar => (Warna.zamrud, const Color(0xFF5FD0AF), Warna.zamrudTua),
      GambarPintu.galeri => (const Color(0xFFFFD98A), Warna.emasMuda, const Color(0xFFE9A72F)),
      GambarPintu.pembangunan => (const Color(0xFF9FE5CF), Warna.mint, const Color(0xFF3FA585)),
      GambarPintu.perangkat => (Warna.emasMuda, const Color(0xFFFFE2A3), Warna.zamrud),
      GambarPintu.lapak => (const Color(0xFF0E8E6D), const Color(0xFF8FE0C6), const Color(0xFFE9B04A)),
    };
    const bidang = Rect.fromLTWH(0, 0, 100, 108);
    c.drawRect(
      bidang,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [langitAtas, langitBawah],
        ).createShader(bidang),
    );
    c.kotak(0, 95, 100, 13, lantai);
    switch (gambar) {
      case GambarPintu.agenda:
        _agenda(c);
      case GambarPintu.kabar:
        _kabar(c);
      case GambarPintu.galeri:
        _galeri(c);
      case GambarPintu.pembangunan:
        _pembangunan(c);
      case GambarPintu.perangkat:
        _perangkat(c);
      case GambarPintu.lapak:
        _lapak(c);
    }
    _daunPintu(c, buka.value);
    c.restore();

    // Undakan di depan pintu.
    c.kotak(2, 106, 96, 5, const Color(0xFFDCE8E2), 1.6);
    c.kotak(0, 110, 100, 5, const Color(0xFFC6D8CF), 1.8);
    c.restore();
  }

  /// Dua daun pintu kayu; pada posisi terbuka masih terlihat tipis di kiri dan kanan.
  void _daunPintu(Canvas c, double t) {
    final lebar = 40.5 - 33 * t;
    final naik = 6 * t;
    for (final kanan in [false, true]) {
      c.save();
      if (kanan) {
        c.translate(100, 0);
        c.scale(-1, 1);
      }
      c.translate(9.5, 0);
      final daun = Path()..addPolygon([Offset.zero, Offset(lebar, 0), Offset(lebar, 108 - naik), const Offset(0, 108)], true);
      c.drawPath(daun, Paint()..color = Color.lerp(Warna.zamrud, _kayu, t)!);
      c.clipPath(daun);
      final panel = Paint()
        ..color = Warna.zamrudTua.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      final s = lebar / 40.5;
      c.drawRRect(RRect.fromLTRBR(7 * s, 28, 34 * s, 56, Radius.circular(3 * s)), panel);
      c.drawRRect(RRect.fromLTRBR(7 * s, 64, 34 * s, 96, Radius.circular(3 * s)), panel);
      c.garis(lebar - 0.5, 0, lebar - 0.5, 108, Warna.emas.withValues(alpha: 0.8), 1);
      c.drawOval(Rect.fromCenter(center: Offset(lebar - 4 * s - 0.8, 60), width: 4 * s + 0.8, height: 5), Paint()..color = Warna.emas);
      c.restore();
    }
  }

  void _agenda(Canvas c) {
    for (final (x, y, r) in [(30.0, 26.0, 0.9), (43.0, 15.0, 1.2), (64.0, 21.0, 0.9), (75.0, 33.0, 1.2), (22.0, 41.0, 0.8)]) {
      c.bulat(x, y, r, Warna.emasMuda);
    }
    // Kalender dinding dengan tanggal hari ini.
    c.kotak(26, 40, 50, 55, Colors.black.withValues(alpha: 0.18), 6);
    c.kotak(24, 37, 50, 55, _krem, 6);
    c.drawRRect(
      RRect.fromLTRBAndCorners(24, 37, 74, 51, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)),
      Paint()..color = Warna.emas,
    );
    for (final x in [35.0, 49.0, 63.0]) {
      c.bulat(x, 43.5, 2, Warna.zamrudTua);
      c.garis(x, 34, x, 43, Colors.white, 2.4);
    }
    final teks = TextPainter(
      text: TextSpan(
        text: '$tanggal',
        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 24, height: 1, fontWeight: FontWeight.w800, color: Warna.zamrudTua),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    teks.paint(c, Offset(49 - teks.width / 2, 54));
    teks.dispose();
    for (var i = 0; i < 5; i++) {
      c.kotak(30.5 + i * 7.8, 83, 5, 3.6, i == 2 ? _bata : Warna.zamrudMuda.withValues(alpha: 0.45), 1);
    }
    // Jam kecil.
    c.bulat(73, 86, 11, Warna.zamrudTua);
    c.bulat(73, 86, 9.4, Colors.white);
    c.garis(73, 86, 73, 80.5, _hitam, 1.6);
    c.garis(73, 86, 77, 88, Warna.oranye, 1.6);
    c.bulat(73, 86, 1.3, _hitam);
  }

  void _kabar(Canvas c) {
    // Koran.
    c.miring(39, 68, -7, () {
      c.kotak(-18, -25, 40, 54, Colors.black.withValues(alpha: 0.14), 3);
      c.kotak(-20, -28, 40, 54, _krem, 3);
      c.kotak(-15.5, -23, 31, 5.5, Warna.zamrudTua, 1.2);
      c.kotak(-15.5, -14, 15, 14, const Color(0xFFBDEBDC), 1.5);
      c.segi([(-15.5, 0), (-9, -8), (-5, -3.5), (-3, -6), (-0.5, -2.5), (-0.5, 0)], Warna.zamrud);
      c.bulat(-4, -10, 1.9, Warna.emas);
      for (var i = 0; i < 4; i++) {
        c.kotak(3, -13.5 + i * 4, i == 3 ? 8 : 12.5, 1.7, const Color(0xFF9DB5AB), 0.8);
      }
      for (var i = 0; i < 4; i++) {
        c.kotak(-15.5, 5 + i * 4.4, i == 3 ? 20 : 31, 1.7, const Color(0xFF9DB5AB), 0.8);
      }
    });
    // Pengeras suara.
    c.miring(61, 78, -18, () {
      c.kotak(-7, 5, 5.5, 13, _bata, 2);
      c.drawPath(
        Path()
          ..moveTo(-3, -6)
          ..lineTo(14, -14)
          ..lineTo(14, 14)
          ..lineTo(-3, 6)
          ..close(),
        Paint()..shader = Warna.gradienEmas.createShader(const Rect.fromLTWH(-4, -14, 20, 28)),
      );
      c.kotak(-12, -6, 10, 12, Colors.white, 3);
      c.drawOval(const Rect.fromLTWH(11, -14, 6, 28), Paint()..color = const Color(0xFFD98A0B));
    });
    final suara = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (final r in [9.0, 15.0]) {
      c.drawArc(Rect.fromCircle(center: const Offset(62, 54), radius: r), -1.75, 1.25, false, suara);
    }
  }

  void _galeri(Canvas c) {
    // Tali dan jepitan foto.
    c.drawArc(
      const Rect.fromLTWH(4, 8, 92, 26),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = Warna.zamrudTua.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    c.miring(35, 53, -9, () {
      c.kotak(-14, -18, 28, 35, Colors.white, 2);
      c.kotak(-11, -15, 22, 23, const Color(0xFF0E8E6D), 1);
      c.bulat(4, -7, 4, _krem);
      c.segi([(-11, 8), (-11, 0), (-4, -5), (3, 3), (7, 0), (11, 4), (11, 8)], Warna.zamrudTua);
      c.kotak(-1.8, -21, 3.6, 7, _bata, 1);
    });
    c.miring(65, 55, 7, () {
      c.kotak(-15, -18, 31, 38, Colors.black.withValues(alpha: 0.1), 2);
      c.kotak(-16, -20, 31, 38, Colors.white, 2);
      c.kotak(-13, -17, 25, 26, const Color(0xFFFFB26B), 1);
      c.bulat(0, -5, 5.5, const Color(0xFFFFF1C9));
      c.segi([(-13, 9), (-13, 1), (-6, -4), (1, 2), (6, -2), (12, 3), (12, 9)], Warna.zamrud);
      c.segi([(-13, 9), (-13, 5), (-2, 3), (12, 7), (12, 9)], Warna.zamrudTua);
      c.kotak(-2, -23, 3.6, 7, Warna.zamrud, 1);
    });
    // Kamera.
    c.kotak(39, 74, 11, 7, Warna.zamrudTua, 2);
    c.kotak(29, 78, 42, 25, Warna.zamrudTua, 5);
    c.kotak(29, 84, 42, 5, Warna.zamrud);
    c.bulat(50, 90.5, 10.5, _krem);
    c.bulat(50, 90.5, 8, _hitam);
    c.bulat(50, 90.5, 4.8, Warna.zamrudMuda);
    c.bulat(47.6, 88, 1.8, Colors.white);
    c.bulat(65, 81.6, 1.9, Warna.emas);
  }

  void _pembangunan(Canvas c) {
    c.bulat(29, 36, 7, const Color(0xFFFFE08F));
    c.drawOval(const Rect.fromLTWH(-10, 78, 70, 40), Paint()..color = const Color(0xFF7CCFB3));
    c.drawOval(const Rect.fromLTWH(45, 82, 70, 40), Paint()..color = const Color(0xFF62BD9E));
    c.kotak(0, 97, 100, 12, const Color(0xFF3FA585));
    // Derek menara.
    const kuning = Color(0xFFF0A21B);
    c.garis(68, 24, 68, 97, kuning, 1.6);
    c.garis(74, 24, 74, 97, kuning, 1.6);
    for (var y = 30.0; y < 94; y += 8) {
      c.garis(68, y, 74, y + 8, kuning, 1);
      c.garis(74, y, 68, y + 8, kuning, 1);
    }
    c.garis(22, 28, 86, 28, kuning, 2.6);
    c.garis(71, 14, 30, 27, Warna.zamrudTua, 0.9);
    c.garis(71, 14, 84, 27, Warna.zamrudTua, 0.9);
    c.segi([(68, 25), (71, 13), (74, 25)], kuning);
    c.kotak(80, 28, 8, 8, Warna.zamrudTua, 1);
    c.kotak(66, 29, 10, 9, Warna.zamrudTua, 1.5);
    c.kotak(68, 31, 5, 4, const Color(0xFFBDEBDC), 0.8);
    // Beban yang diangkat.
    c.garis(39, 28, 39, 46, Warna.zamrudTua, 0.9);
    c.segi([(39, 45), (31, 50), (47, 50)], Warna.zamrudTua);
    c.kotak(30, 50, 18, 5, _bata, 0.8);
    // Bangunan setengah jadi.
    for (var baris = 0; baris < 6; baris++) {
      final penuh = baris < 4;
      for (var i = 0; i < (penuh ? 5 : 5 - (baris - 2)); i++) {
        final x = 22 + i * 8.2 + (baris.isOdd ? 2 : 0);
        c.kotak(x, 91 - baris * 5.4, 7.4, 4.6, i.isEven == baris.isEven ? _bata : const Color(0xFFE88B66), 0.6);
      }
    }
    c.kotak(35, 78, 11, 19, Warna.zamrudTua, 1);
    c.kotak(20, 96, 47, 2.4, _krem, 0.6);
    // Kerucut pengaman.
    c.segi([(77, 101), (81, 86), (85, 101)], Warna.oranye);
    c.segi([(78.4, 96), (79.4, 92), (82.6, 92), (83.6, 96)], Colors.white);
    c.kotak(74.5, 100.5, 13, 2.6, Warna.oranye, 1);
  }

  void _perangkat(Canvas c) {
    // Balai desa.
    c.segi([(16, 48), (34, 30), (66, 30), (84, 48)], _bata);
    c.segi([(34, 30), (42, 19), (58, 19), (66, 30)], const Color(0xFFB9552F));
    c.kotak(48.8, 11, 2.4, 9, Warna.emas, 1);
    c.kotak(18, 48, 64, 3, Warna.zamrudTua);
    c.kotak(22, 51, 56, 46, _krem);
    for (final x in [22.0, 38.0, 58.0, 74.0]) {
      c.kotak(x, 51, 4, 46, Warna.emas.withValues(alpha: 0.75));
    }
    _orang(c, 31, 73, 0.82, _kulitTua, const Color(0xFF14A37C), (x) {
      // Berkerudung.
      c.drawOval(Rect.fromCenter(center: const Offset(0, -1), width: 21, height: 24), Paint()..color = _krem);
      c.drawOval(Rect.fromCenter(center: const Offset(0, 0), width: 12.5, height: 14), Paint()..color = x);
      c.segi([(-9, 5), (9, 5), (0, 19)], _krem);
    });
    _orang(c, 69, 73, 0.82, _kulit, const Color(0xFF14A37C), (x) {
      c.bulat(0, -10.5, 4.2, _hitam);
      c.bulat(0, -2, 9.6, _hitam);
      c.drawOval(Rect.fromCenter(center: const Offset(0, 1), width: 14.5, height: 15), Paint()..color = x);
    });
    _orang(c, 50, 70, 1.08, _kulit, Warna.zamrudTua, (x) {
      c.bulat(0, 0, 8.6, x);
      c.segi([(-8.8, -3), (-7.6, -12), (7.6, -12), (8.8, -3)], _hitam);
      c.kotak(-1.4, -9.5, 2.8, 2.8, Warna.emas, 1.4);
    });
  }

  void _orang(Canvas c, double x, double y, double skala, Color kulit, Color baju, void Function(Color) kepala) {
    c.save();
    c.translate(x, y);
    c.scale(skala);
    c.drawRRect(
      RRect.fromLTRBAndCorners(-15, 12, 15, 45, topLeft: const Radius.circular(11), topRight: const Radius.circular(11)),
      Paint()..color = baju,
    );
    c.kotak(-3.2, 6, 6.4, 9, Color.lerp(kulit, Colors.black, 0.08)!, 2);
    c.segi([(-5, 11.5), (0, 19), (5, 11.5)], _krem);
    c.garis(0, 20, 0, 40, Colors.white.withValues(alpha: 0.35), 0.8);
    c.kotak(5, 20, 5.5, 2.6, Warna.emas, 0.8);
    kepala(kulit);
    c.bulat(-2.9, 0.8, 0.9, _hitam);
    c.bulat(2.9, 0.8, 0.9, _hitam);
    c.drawArc(
      const Rect.fromLTWH(-2.6, 1.2, 5.2, 4),
      0.3,
      math.pi - 0.6,
      false,
      Paint()
        ..color = _hitam
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.9,
    );
    c.restore();
  }

  void _lapak(Canvas c) {
    c.bulat(30, 27, 6, const Color(0xFFFFE08F));
    c.kotak(24, 50, 3, 48, _krem);
    c.kotak(73, 50, 3, 48, _krem);
    c.kotak(27, 52, 46, 28, Warna.zamrudTua);
    // Barang di rak belakang.
    c.kotak(29, 66, 42, 1.6, _krem);
    for (final (x, w) in [(32.0, Warna.emas), (38.0, _bata), (44.0, _krem)]) {
      c.kotak(x, 59, 4.4, 7, w, 1.2);
      c.kotak(x + 1, 57, 2.4, 2.4, Colors.white, 0.6);
    }
    c.garis(61, 50, 61, 57, _krem, 0.8);
    c.bulat(61, 60, 6, Warna.emas.withValues(alpha: 0.35));
    c.bulat(61, 59.5, 3, const Color(0xFFFFE9A8));
    // Atap bergaris dengan tepi melengkung.
    const n = 6;
    for (var i = 0; i < n; i++) {
      final w = i.isEven ? Warna.emas : Colors.white;
      final a1 = 26 + i * 8.0, a2 = a1 + 8, b1 = 18 + i * 64 / n, b2 = b1 + 64 / n;
      c.segi([(a1, 32), (a2, 32), (b2, 48), (b1, 48)], w);
      c.drawArc(Rect.fromLTRB(b1, 42.5, b2, 53.5), 0, math.pi, true, Paint()..color = Color.lerp(w, Colors.black, 0.07)!);
    }
    c.kotak(25, 30, 50, 3, Warna.zamrudTua, 1);
    // Meja dan buah.
    for (final (x, y, w) in [
      (32.0, 77.0, _bata),
      (38.0, 77.0, Warna.oranye),
      (35.0, 72.5, _bata),
      (47.0, 77.0, Warna.zamrudMuda),
      (53.0, 77.0, const Color(0xFF7BD88F)),
      (50.0, 72.5, Warna.zamrudMuda),
      (62.0, 77.0, Warna.emas),
      (68.0, 77.0, const Color(0xFFFFD66E)),
      (65.0, 72.5, Warna.emas),
    ]) {
      c.bulat(x, y, 3.5, w);
      c.bulat(x - 1.1, y - 1.2, 0.8, Colors.white.withValues(alpha: 0.7));
    }
    c.kotak(20, 79, 60, 5, const Color(0xFFC77B2E), 1.4);
    c.kotak(23, 84, 54, 17, const Color(0xFFA8611F));
    for (var i = 1; i < 6; i++) {
      c.garis(23 + i * 9.0, 85, 23 + i * 9.0, 100, const Color(0xFF8D4F17), 0.8);
    }
    c.kotak(39, 87, 22, 9, _krem, 1.5);
    c.kotak(43, 90.6, 14, 1.8, Warna.zamrud, 0.9);
  }

  @override
  bool shouldRepaint(covariant _PintuPainter lama) => lama.gambar != gambar || lama.tanggal != tanggal;
}

/// Kepala beranda: pemandangan desa yang mengikuti waktu (pagi, siang, sore, malam), tepi bawahnya elips.
class PanoramaDesa extends StatelessWidget {
  const PanoramaDesa({super.key, required this.tinggi, required this.child, this.waktu});

  /// Tinggi pemandangan di bawah bilah status.
  final double tinggi;
  final Widget child;
  final DateTime? waktu;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: tinggi + MediaQuery.paddingOf(context).top,
        child: RepaintBoundary(
          child: ClipPath(
            clipper: _TepiElips(),
            child: CustomPaint(painter: _PanoramaPainter((waktu ?? DateTime.now()).hour)),
          ),
        ),
      ),
      child,
    ],
  );
}

class _TepiElips extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..lineTo(0, s.height - 34)
    ..quadraticBezierTo(s.width / 2, s.height + 34, s.width, s.height - 34)
    ..lineTo(s.width, 0)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> lama) => false;
}

class _PanoramaPainter extends CustomPainter {
  _PanoramaPainter(this.jam);

  final int jam;

  @override
  void paint(Canvas c, Size s) {
    // Batas waktu sama dengan salam().
    final malam = jam >= 18 || jam < 4;
    final pagi = jam >= 4 && jam < 11;
    final sore = jam >= 15 && jam < 18;
    final bidang = Offset.zero & s;
    final w = s.width, h = s.height;
    c.drawRect(
      bidang,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.5, 0.86],
          colors: malam
              ? const [Color(0xFF032B21), Warna.zamrudTua, Warna.zamrud]
              : sore
              ? const [Warna.zamrudTua, Color(0xFF2C7A57), Color(0xFFF6B04E)]
              : pagi
              ? const [Warna.zamrudTua, Color(0xFF1B8C6C), Color(0xFFFFDF9A)]
              : const [Warna.zamrudTua, Warna.zamrud, Color(0xFF6AD3B4)],
        ).createShader(bidang),
    );

    // Matahari atau bulan.
    final langit = Offset(w * 0.8, h * (malam ? 0.46 : 0.5));
    for (final (r, a) in [(46.0, 0.07), (33.0, 0.1), (23.0, 0.14)]) {
      c.drawCircle(langit, r, Paint()..color = Warna.emasMuda.withValues(alpha: a));
    }
    c.drawCircle(langit, 14, Paint()..color = malam ? const Color(0xFFFFEFC2) : const Color(0xFFFFD36B));
    if (malam) {
      c.bulat(langit.dx - 4, langit.dy - 3, 2.6, const Color(0xFFEBD595));
      c.bulat(langit.dx + 4, langit.dy + 4, 1.8, const Color(0xFFEBD595));
      final acak = math.Random(7);
      for (var i = 0; i < 34; i++) {
        final x = acak.nextDouble() * w, y = acak.nextDouble() * h * 0.6;
        final r = 0.5 + acak.nextDouble() * 0.9, terang = 0.3 + acak.nextDouble() * 0.5;
        // Jangan mengganggu nama dan tanggal di kiri.
        if (x < w * 0.6 && y > h * 0.18) continue;
        c.bulat(x, y, r, Warna.emasMuda.withValues(alpha: terang));
      }
    } else {
      _awan(c, w * 0.52, h * 0.5, 0.8);
      _awan(c, w * 0.1, h * 0.55, 1);
    }

    // Bukit berlapis; y diukur dari tepi bawah.
    Path bukit(double kiri, double t1, double tengah, double t2, double kanan) => Path()
      ..moveTo(0, h)
      ..lineTo(0, h - kiri)
      ..quadraticBezierTo(w * 0.25, h - t1, w * 0.5, h - tengah)
      ..quadraticBezierTo(w * 0.75, h - t2, w, h - kanan)
      ..lineTo(w, h)
      ..close();
    final jauh = malam ? const Color(0xFF0C6A52) : const Color(0xFF3FAE8D);
    final tengah = malam ? const Color(0xFF085443) : const Color(0xFF17866A);
    final dekat = malam ? const Color(0xFF053F31) : Warna.zamrudTua;
    c.drawPath(bukit(104, 168, 108, 74, 128), Paint()..color = jauh);

    final lereng = bukit(74, 92, 94, 118, 78);
    c.drawPath(lereng, Paint()..color = tengah);
    // Terasering sawah.
    c.save();
    c.clipPath(lereng);
    final petak = Paint()
      ..color = Colors.white.withValues(alpha: malam ? 0.09 : 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 1; i < 6; i++) {
      c.drawPath(bukit(74, 92, 94, 118, 78).shift(Offset(0, i * 7.0)), petak);
    }
    c.restore();

    // Kampung: rumah, pohon, dan gapura.
    final dasar = h - 74;
    _pohon(c, w * 0.07, dasar + 2, 1.1, dekat);
    _rumah(c, w * 0.17, dasar + 4, 1, malam);
    _rumah(c, w * 0.31, dasar, 0.82, malam);
    _pohon(c, w * 0.4, dasar + 2, 0.85, dekat);
    _gapura(c, w * 0.54, dasar + 4);
    _pohon(c, w * 0.68, dasar + 2, 0.95, dekat);
    _rumah(c, w * 0.78, dasar, 0.95, malam);
    _rumah(c, w * 0.92, dasar + 4, 0.85, malam);
    c.drawPath(bukit(70, 78, 70, 80, 72), Paint()..color = dekat);
  }

  void _awan(Canvas c, double x, double y, double k) {
    final p = Colors.white.withValues(alpha: 0.28);
    c.drawPath(
      Path()
        ..addRRect(RRect.fromLTRBR(x, y, x + 46 * k, y + 11 * k, Radius.circular(6 * k)))
        ..addOval(Rect.fromCircle(center: Offset(x + 17 * k, y + 1 * k), radius: 9 * k))
        ..addOval(Rect.fromCircle(center: Offset(x + 29 * k, y + 3 * k), radius: 7 * k)),
      Paint()..color = p,
    );
  }

  /// Rumah beratap limasan; jendelanya menyala saat malam.
  void _rumah(Canvas c, double x, double y, double k, bool malam) {
    c.save();
    c.translate(x, y);
    c.scale(k);
    c.kotak(-15, -15, 30, 17, malam ? const Color(0xFFCFE3D8) : _krem);
    c.segi([(-20, -14), (-11, -27), (11, -27), (20, -14)], malam ? const Color(0xFFB65A38) : _bata);
    c.kotak(-11, -28, 22, 2, const Color(0xFFA64B2A), 1);
    final kaca = malam ? const Color(0xFFFFCB52) : const Color(0xFF8AD8C0);
    c.kotak(-11, -10, 6, 6, kaca, 1);
    c.kotak(5, -10, 6, 6, kaca, 1);
    c.kotak(-3, -11, 6, 13, Warna.zamrud, 1);
    c.restore();
  }

  void _pohon(Canvas c, double x, double y, double k, Color daun) {
    c.save();
    c.translate(x, y);
    c.scale(k);
    c.kotak(-1.2, -16, 2.4, 18, const Color(0xFF8A5A2B), 1);
    c.drawOval(const Rect.fromLTWH(-9, -36, 18, 26), Paint()..color = Color.lerp(daun, Warna.zamrudMuda, 0.5)!);
    c.drawOval(const Rect.fromLTWH(-6, -34, 8, 14), Paint()..color = Colors.white.withValues(alpha: 0.08));
    c.restore();
  }

  /// Gapura masuk desa: pintu melengkung yang bercahaya.
  void _gapura(Canvas c, double x, double y) {
    c.save();
    c.translate(x, y);
    c.bulat(0, -16, 30, Warna.emas.withValues(alpha: 0.16));
    c.kotak(-19, -35, 38, 37, _krem, 2);
    c.kotak(-22, -39, 44, 5, Warna.emas, 1.5);
    c.segi([(-15, -39), (0, -51), (15, -39)], _bata);
    c.bulat(0, -43.5, 2, _krem);
    final pintu = Path()
      ..moveTo(-10, 2)
      ..lineTo(-10, -15)
      ..arcToPoint(const Offset(10, -15), radius: const Radius.elliptical(10, 13))
      ..lineTo(10, 2)
      ..close();
    c.drawPath(
      pintu,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE9A8), Warna.emas],
        ).createShader(const Rect.fromLTWH(-10, -28, 20, 30)),
    );
    c.save();
    c.clipPath(pintu);
    c.segi([(-10, -30), (-5, -30), (-5, 0), (-10, 2)], Warna.zamrud);
    c.segi([(10, -30), (5, -30), (5, 0), (10, 2)], Warna.zamrud);
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _PanoramaPainter lama) => lama.jam != jam;
}

/// Lambang kunci emas di atas lengkung hijau, untuk kartu akun.
class LambangKunci extends StatelessWidget {
  const LambangKunci({super.key, this.ukuran = 56});

  final double ukuran;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(ukuran), painter: _KunciPainter());
}

class _KunciPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 56);
    final lengkung = Path()
      ..moveTo(5, 51)
      ..lineTo(5, 24)
      ..arcToPoint(const Offset(51, 24), radius: const Radius.elliptical(23, 22))
      ..lineTo(51, 51)
      ..quadraticBezierTo(51, 55, 47, 55)
      ..lineTo(9, 55)
      ..quadraticBezierTo(5, 55, 5, 51)
      ..close();
    c.drawPath(lengkung, Paint()..shader = Warna.gradienUtama.createShader(const Rect.fromLTWH(5, 2, 46, 53)));
    final emas = Paint()..shader = Warna.gradienEmas.createShader(const Rect.fromLTWH(-9, -22, 18, 44));
    c.miring(28, 30, 38, () {
      c.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: const Offset(0, -9), radius: 8.5))
          ..addOval(Rect.fromCircle(center: const Offset(0, -9), radius: 3.6)),
        emas,
      );
      c.drawRRect(RRect.fromLTRBR(-1.9, -1, 1.9, 19, const Radius.circular(1.6)), emas);
      c.drawRRect(RRect.fromLTRBR(0, 8.5, 7, 11.7, const Radius.circular(1)), emas);
      c.drawRRect(RRect.fromLTRBR(0, 14.2, 5.6, 17.4, const Radius.circular(1)), emas);
    });
    c.bulat(41, 16, 1.4, Warna.emasMuda);
    c.bulat(15, 21, 1.1, Warna.emasMuda);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _KunciPainter lama) => false;
}
