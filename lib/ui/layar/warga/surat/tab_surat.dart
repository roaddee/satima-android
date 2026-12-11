import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/ringkas.dart';
import '../../../../models/surat.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import 'aksi_unduh.dart';
import 'detail_permohonan.dart';
import 'pilih_format.dart';

/// Tab Surat warga: daftar permohonan dan surat ber-TTE.
class TabSurat extends StatefulWidget {
  const TabSurat({super.key});

  @override
  State<TabSurat> createState() => TabSuratState();
}

class TabSuratState extends State<TabSurat> with SingleTickerProviderStateMixin {
  late final _tab = TabController(length: 2, vsync: this);
  List<PermohonanRingkas>? _permohonan;
  List<SuratTte>? _surat;
  String? _galat;

  @override
  void initState() {
    super.initState();
    muat();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> muat() async {
    final sesi = context.read<Sesi>();
    try {
      final d = await sesi.api.get('/warga/permohonan');
      final l = daftarDari(d).map(PermohonanRingkas.dariJson).toList()
        ..sort((a, b) => (b.diajukan ?? DateTime(0)).compareTo(a.diajukan ?? DateTime(0)));
      if (mounted) {
        setState(() {
          _permohonan = l;
          _galat = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
    if (sesi.info?.suratTte ?? false) {
      try {
        final d = await sesi.api.get('/warga/surat');
        if (mounted) setState(() => _surat = daftarDari(d).map(SuratTte.dariJson).toList());
      } on ApiException {
        if (mounted) setState(() => _surat = const []);
      }
    } else {
      _surat = const [];
    }
  }

  Future<void> ajukan() async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LayarPilihFormat()));
    if (ok == true) {
      _tab.animateTo(0);
      await muat();
    }
  }

  Future<void> _buka(PermohonanRingkas p) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LayarDetailPermohonan(id: p.id)));
    await muat();
  }

  @override
  Widget build(BuildContext context) {
    final adaTte = context.select<Sesi, bool>((s) => s.info?.suratTte ?? false);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: ajukan,
        backgroundColor: Warna.emas,
        foregroundColor: Warna.zamrudTua,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan surat', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (_, _) => [
          SliverToBoxAdapter(
            child: LatarGradien(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Surat Saya',
                        style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      const Text('Ajukan, lacak, dan unduh surat dari desa.', style: TextStyle(color: Colors.white70)),
                      if (adaTte) ...[
                        const SizedBox(height: 16),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TabBar(
                            controller: _tab,
                            dividerColor: Colors.transparent,
                            indicatorSize: TabBarIndicatorSize.tab,
                            indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                            labelColor: Warna.zamrud,
                            unselectedLabelColor: Colors.white,
                            labelStyle: const TextStyle(
                              fontFamily: 'Jakarta',
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                            tabs: const [
                              Tab(text: 'Permohonan'),
                              Tab(text: 'Surat ber-TTE'),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        body: adaTte
            ? TabBarView(controller: _tab, children: [_daftarPermohonan(), _daftarSurat()])
            : _daftarPermohonan(),
      ),
    );
  }

  Widget _daftarPermohonan() {
    if (_galat != null && _permohonan == null) {
      return Center(
        child: GagalMuat(pesan: _galat!, onUlang: muat),
      );
    }
    final l = _permohonan;
    if (l == null) return const Center(child: CircularProgressIndicator(color: Warna.zamrud));
    final aktif = l.where((p) => p.aktif).toList();
    final selesai = l.where((p) => !p.aktif).toList();
    return RefreshIndicator(
      color: Warna.zamrud,
      onRefresh: muat,
      child: l.isEmpty
          ? ListView(
              children: [
                Kosong(
                  ikon: Icons.edit_document,
                  judul: 'Belum ada permohonan',
                  isi: 'Ajukan surat keterangan dari rumah. Kami kabari setiap langkahnya.',
                  aksi: 'Ajukan surat pertama',
                  onAksi: ajukan,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              children: [
                if (aktif.isNotEmpty) ...[
                  _Subjudul('Sedang diproses', aktif.length),
                  for (final (i, p) in aktif.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Muncul(
                        tunda: Duration(milliseconds: 40 * i),
                        child: KartuPermohonan(p: p, onTap: () => _buka(p)),
                      ),
                    ),
                ],
                if (selesai.isNotEmpty) ...[
                  _Subjudul('Riwayat', selesai.length),
                  for (final p in selesai)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: KartuPermohonan(p: p, onTap: () => _buka(p)),
                    ),
                ],
              ],
            ),
    );
  }

  Widget _daftarSurat() {
    final l = _surat;
    if (l == null) return const Center(child: CircularProgressIndicator(color: Warna.zamrud));
    return RefreshIndicator(
      color: Warna.zamrud,
      onRefresh: muat,
      child: l.isEmpty
          ? ListView(
              children: const [
                Kosong(
                  ikon: Icons.verified_rounded,
                  judul: 'Belum ada surat ber-TTE',
                  isi: 'Surat yang sudah ditandatangani elektronik akan muncul di sini, siap diunduh kapan saja.',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: l.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _KartuSuratTte(s: l[i], onBerubah: muat),
            ),
    );
  }
}

class _Subjudul extends StatelessWidget {
  const _Subjudul(this.teks, this.jumlah);

  final String teks;
  final int jumlah;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Row(
      children: [
        Text(teks, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(10)),
          child: Text(
            '$jumlah',
            style: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

class _KartuSuratTte extends StatelessWidget {
  const _KartuSuratTte({required this.s, required this.onBerubah});

  final SuratTte s;
  final VoidCallback onBerubah;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IkonSurat(nama: s.surat, tte: true, ukuran: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.surat, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  if (s.nomor != null)
                    Text('No. ${s.nomor}', style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
                  if (s.tanggalTte != null)
                    Text(
                      'Ditandatangani ${tanggalPendek(s.tanggalTte!)}',
                      style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TombolUnduhSurat(
          suratTteId: s.id,
          nama: s.surat,
          nomor: s.nomor,
          sudahDiunduh: s.diunduh,
          onSelesai: onBerubah,
        ),
      ],
    ),
  );
}
