import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/sesi.dart';
import '../../../core/tautan.dart';
import '../../../core/tema.dart';
import '../../../models/info.dart';
import '../../../models/ringkas.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';

/// Perangkat desa beserta status kehadiran hari ini.
class LayarPerangkatDesa extends StatefulWidget {
  const LayarPerangkatDesa({super.key});

  @override
  State<LayarPerangkatDesa> createState() => _LayarPerangkatDesaState();
}

class _LayarPerangkatDesaState extends State<LayarPerangkatDesa> {
  List<PerangkatDesa>? _l;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/perangkat');
      if (mounted) setState(() => _l = daftarDari(d).map(PerangkatDesa.dariJson).toList());
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final hadir = l?.where((p) => p.hadir).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Perangkat desa')),
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: _muat,
        child: l == null
            ? ListView(
                children: [
                  if (_galat != null)
                    GagalMuat(pesan: _galat!, onUlang: _muat)
                  else
                    const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(color: Warna.zamrud))),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  if (l.isNotEmpty && !l.first.hariLibur)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(gradient: Warna.gradienUtama, borderRadius: BorderRadius.circular(Ukuran.radius)),
                      child: Row(
                        children: [
                          Text('$hadir', style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'dari ${l.length} perangkat desa tercatat hadir hari ini',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Icon(Icons.how_to_reg_rounded, color: Warna.emas, size: 32),
                        ],
                      ),
                    ),
                  if (l.isEmpty) const Kosong(ikon: Icons.groups_rounded, judul: 'Belum ada data', isi: 'Data perangkat desa belum diisi.'),
                  for (final (i, p) in l.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Muncul(tunda: Duration(milliseconds: (i % 12) * 35), geser: 10, child: _Kartu(p: p)),
                    ),
                ],
              ),
      ),
    );
  }
}

Color _warnaStatus(PerangkatDesa p) {
  final s = (p.statusKehadiran ?? '').toLowerCase();
  if (s == 'hadir') return Warna.zamrud;
  if (s.contains('libur')) return Warna.ungu;
  if (s.contains('belum')) return Warna.teksRedup;
  return Warna.oranye;
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.p});

  final PerangkatDesa p;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(14),
    onTap: () => _rincian(context, p),
    child: Row(
      children: [
        Stack(
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(width: 60, height: 60, child: GambarJaringan(url: p.foto, ikon: Icons.person_rounded))),
            if (p.hadir)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(color: Warna.zamrudMuda, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                ),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              if (p.jabatan != null) Text(p.jabatan!, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
              if (p.statusKehadiran != null) ...[
                const SizedBox(height: 6),
                CipStatus(label: p.statusKehadiran!, warna: _warnaStatus(p)),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

const _ikonSosmed = {
  'facebook': Icons.facebook_rounded,
  'instagram': Icons.camera_alt_rounded,
  'twitter': Icons.alternate_email_rounded,
  'youtube': Icons.smart_display_rounded,
  'whatsapp': Icons.chat_rounded,
  'telegram': Icons.send_rounded,
};

void _rincian(BuildContext context, PerangkatDesa p) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (c) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.6,
    maxChildSize: 0.92,
    builder: (_, sc) => ListView(
      controller: sc,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(width: 110, height: 110, child: GambarJaringan(url: p.foto, ikon: Icons.person_rounded)),
          ),
        ),
        const SizedBox(height: 14),
        Text(p.nama, textAlign: TextAlign.center, style: Theme.of(c).textTheme.titleLarge),
        if (p.jabatan != null) Text(p.jabatan!, textAlign: TextAlign.center, style: const TextStyle(color: Warna.teksRedup)),
        if (p.statusKehadiran != null) ...[
          const SizedBox(height: 10),
          Center(child: CipStatus(label: p.jamMasuk == null ? p.statusKehadiran! : '${p.statusKehadiran} sejak ${p.jamMasuk!.substring(0, 5)}', warna: _warnaStatus(p))),
        ],
        if (p.mediaSosial.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              for (final e in p.mediaSosial.entries)
                IconButton.filledTonal(
                  tooltip: e.key,
                  onPressed: () => bukaTautan(e.key == 'whatsapp' && !e.value.startsWith('http') ? 'https://wa.me/${nomorWa(e.value)}' : e.value),
                  icon: Icon(_ikonSosmed[e.key.toLowerCase()] ?? Icons.link_rounded),
                ),
            ],
          ),
        ],
        if (p.tupoksi != null) ...[
          const SizedBox(height: 20),
          const Text('TUGAS POKOK & FUNGSI', style: TextStyle(color: Warna.teksRedup, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 6),
          Text(p.tupoksi!.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim(), style: const TextStyle(height: 1.55)),
        ],
      ],
    ),
  ),
);
