import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/info_desa.dart';
import '../../komponen/komponen.dart';
import '../../komponen/sumber_informasi.dart';

/// Memilih server desa (alamat situs OpenSID) lalu memastikan API Satima ada.
class LayarServer extends StatefulWidget {
  const LayarServer({super.key});

  @override
  State<LayarServer> createState() => _LayarServerState();
}

class _LayarServerState extends State<LayarServer> {
  late final _alamat = TextEditingController(text: context.read<Sesi>().alamat ?? '');
  bool _memuat = false;
  String? _galat;
  InfoDesa? _hasil;

  @override
  void dispose() {
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _periksa() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _memuat = true;
      _galat = null;
      _hasil = null;
    });
    try {
      final info = await context.read<Sesi>().periksaServer(_alamat.text);
      if (mounted) setState(() => _hasil = info);
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          LatarGradien(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.location_city_rounded, color: Colors.white, size: 30),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Hubungkan\nke desamu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Masukkan alamat situs desa Anda. Alamat ini biasanya diberikan oleh operator desa.',
                      style: TextStyle(color: Colors.white70, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _alamat,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _periksa(),
                  onChanged: (_) {
                    if (_hasil != null || _galat != null) {
                      setState(() {
                        _hasil = null;
                        _galat = null;
                      });
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Alamat situs desa',
                    hintText: 'contoh: kekeran.desa.id',
                    prefixIcon: Icon(Icons.language_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                if (_galat != null) ...[PanelPesan(pesan: _galat!), const SizedBox(height: 16)],
                AnimatedSize(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  child: hasil == null
                      ? TombolUtama(label: 'Periksa', ikon: Icons.search_rounded, memuat: _memuat, onPressed: _periksa)
                      : _KartuDesa(info: hasil, onPakai: () => context.read<Sesi>().pakaiServer(_alamat.text, hasil)),
                ),
                const SizedBox(height: 28),
                const _Petunjuk(),
                const SizedBox(height: 16),
                const KartuSumberInformasi(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuDesa extends StatelessWidget {
  const _KartuDesa({required this.info, required this.onPakai});

  final InfoDesa info;
  final VoidCallback onPakai;

  @override
  Widget build(BuildContext context) => Muncul(
    child: Kartu(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LogoDesa(url: info.logo, ukuran: 60),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(8)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, size: 14, color: Warna.zamrud),
                          SizedBox(width: 4),
                          Text(
                            'Terhubung',
                            style: TextStyle(color: Warna.zamrud, fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(info.namaLengkap, style: Theme.of(context).textTheme.titleLarge),
                    if (info.wilayah.isNotEmpty)
                      Text(info.wilayah, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TombolUtama(label: 'Ya, ini desa saya', ikon: Icons.arrow_forward_rounded, onPressed: onPakai),
        ],
      ),
    ),
  );
}

class _Petunjuk extends StatelessWidget {
  const _Petunjuk();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Warna.emasMuda, borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lightbulb_rounded, color: Color(0xFFB7791F)),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Uji coba di laptop (Laragon)? Sambungkan HP ke Wi-Fi yang sama, lalu ketik alamat IP laptop, '
            'misalnya 192.168.1.10 atau 192.168.1.10/opensid.',
            style: TextStyle(color: Color(0xFF7A5512), fontSize: 13, height: 1.45),
          ),
        ),
      ],
    ),
  );
}
