import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/tema.dart';
import '../../../../models/ringkas.dart';

/// Layar perayaan setelah permohonan terkirim.
class LayarSukses extends StatefulWidget {
  const LayarSukses({super.key, required this.permohonan, this.perbaikan = false});

  final PermohonanRingkas permohonan;
  final bool perbaikan;

  @override
  State<LayarSukses> createState() => _LayarSuksesState();
}

class _LayarSuksesState extends State<LayarSukses> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.permohonan;
    return Scaffold(
      backgroundColor: Warna.zamrudTua,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Warna.gradienUtama),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => CustomPaint(
                        painter: _Konfeti(_c.value),
                        child: SizedBox(
                          width: 260,
                          height: 260,
                          child: Center(
                            child: Transform.scale(
                              scale: Curves.elasticOut.transform((_c.value * 1.6).clamp(0, 1)),
                              child: Container(
                                width: 124,
                                height: 124,
                                decoration: BoxDecoration(
                                  gradient: Warna.gradienEmas,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Warna.emas.withValues(alpha: 0.5),
                                      blurRadius: 40,
                                      spreadRadius: 6,
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.check_rounded, color: Colors.white, size: 72),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  widget.perbaikan ? 'Permohonan diajukan ulang!' : 'Permohonan terkirim!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  p.jalurTte
                      ? '${p.surat} sedang menunggu pemeriksaan Kepala Dusun. Kami tampilkan setiap langkahnya di aplikasi.'
                      : '${p.surat} sudah masuk ke kantor desa dan akan segera diperiksa.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(backgroundColor: Warna.emas, foregroundColor: Warna.zamrudTua),
                  child: const Text('Lihat surat saya'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Konfeti extends CustomPainter {
  _Konfeti(this.t);

  final double t;

  static const _warna = [Warna.emas, Colors.white, Warna.zamrudMuda, Warna.koral, Color(0xFF9F7BFF)];

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = size.center(Offset.zero);
    final acak = math.Random(7);
    for (var i = 0; i < 28; i++) {
      final sudut = acak.nextDouble() * math.pi * 2;
      final jarak = (70 + acak.nextDouble() * 70) * Curves.easeOutCubic.transform(t);
      final p = pusat + Offset(math.cos(sudut), math.sin(sudut)) * jarak + Offset(0, 30 * t * t);
      final cat = Paint()..color = _warna[i % _warna.length].withValues(alpha: (1 - t * 0.6).clamp(0, 1));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(sudut + t * 4);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2, 8, 4), const Radius.circular(2)), cat);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _Konfeti old) => old.t != t;
}
