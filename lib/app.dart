import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/sesi.dart';
import 'core/varian.dart';
import 'core/tema.dart';
import 'ui/layar/staf/beranda_staf.dart';
import 'ui/layar/umum/ganti_pin.dart';
import 'ui/layar/umum/masuk.dart';
import 'ui/layar/umum/sambutan.dart';
import 'ui/layar/umum/server.dart';
import 'ui/layar/warga/beranda_warga.dart';

class SatimaApp extends StatefulWidget {
  const SatimaApp({super.key, required this.sesi});

  final Sesi sesi;

  @override
  State<SatimaApp> createState() => _SatimaAppState();
}

class _SatimaAppState extends State<SatimaApp> {
  late final AppLifecycleListener _siklus;

  @override
  void initState() {
    super.initState();
    _siklus = AppLifecycleListener(onResume: widget.sesi.segarkan);
  }

  @override
  void dispose() {
    _siklus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: widget.sesi,
    child: MaterialApp(
      title: Varian.namaAplikasi,
      debugShowCheckedModeBanner: false,
      theme: buatTema(),
      home: const Akar(),
    ),
  );
}

/// Memilih layar menurut tahap sesi, dengan transisi lembut.
class Akar extends StatelessWidget {
  const Akar({super.key});

  @override
  Widget build(BuildContext context) {
    final tahap = context.select<Sesi, Tahap>((s) => s.tahap);
    final layar = switch (tahap) {
      Tahap.memuat => const _Memuat(),
      Tahap.sambutan => const LayarSambutan(),
      Tahap.server => const LayarServer(),
      Tahap.masuk => const LayarMasuk(),
      Tahap.gantiPin => const LayarGantiPin(wajib: true),
      Tahap.warga => const BerandaWarga(),
      Tahap.staf => const BerandaStaf(),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(a), child: child),
      ),
      child: KeyedSubtree(key: ValueKey(tahap), child: layar),
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: Warna.zamrudTua,
    body: Center(child: CircularProgressIndicator(color: Colors.white)),
  );
}
