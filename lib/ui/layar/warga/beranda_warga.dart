import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/ringkas.dart';
import '../../komponen/komponen.dart';
import '../umum/profil.dart';
import '../info/tab_kabar.dart';
import 'dokumen/daftar_dokumen.dart';
import 'layanan/bantuan.dart';
import 'layanan/kehadiran.dart';
import 'layanan/pengaduan.dart';
import 'layanan/pesan.dart';
import 'surat/tab_surat.dart';

/// Kerangka aplikasi warga: Beranda, Surat, Kabar, Profil.
class BerandaWarga extends StatefulWidget {
  const BerandaWarga({super.key});

  @override
  State<BerandaWarga> createState() => _BerandaWargaState();
}

class _BerandaWargaState extends State<BerandaWarga> {
  int _tab = 0;
  final _kunciBeranda = GlobalKey<_TabBerandaState>();
  final _kunciSurat = GlobalKey<TabSuratState>();
  final _kunciKabar = GlobalKey<TabKabarState>();

  void _keTab(int i) {
    setState(() => _tab = i);
    if (i == 0) _kunciBeranda.currentState?._muat();
    if (i == 1) _kunciSurat.currentState?.muat();
    if (i == 2) _kunciKabar.currentState?.muat();
  }

  void _buka(Widget layar) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => layar));

  Sesi? _sesi;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sesi = context.read<Sesi>();
    if (identical(sesi, _sesi)) return;
    _sesi?.tujuanPush.removeListener(_dariNotifikasi);
    _sesi = sesi..tujuanPush.addListener(_dariNotifikasi);
    WidgetsBinding.instance.addPostFrameCallback((_) => _dariNotifikasi());
  }

  @override
  void dispose() {
    _sesi?.tujuanPush.removeListener(_dariNotifikasi);
    super.dispose();
  }

  /// Notifikasi diketuk: buka layar yang sesuai.
  void _dariNotifikasi() {
    final tujuan = _sesi?.tujuanPush.value;
    if (tujuan == null || !mounted) return;
    _sesi!.tujuanPush.value = null;
    Navigator.of(context).popUntil((r) => r.isFirst);
    switch (tujuan) {
      case 'surat':
        _keTab(1);
      case 'pesan':
        _buka(const LayarPesan());
      case 'pengaduan':
        _buka(const LayarPengaduan());
      default:
        _keTab(0);
    }
  }

  void _aksi(String layanan) {
    switch (layanan) {
      case 'Surat':
        _keTab(1);
      case 'Ajukan':
        _keTab(1);
        WidgetsBinding.instance.addPostFrameCallback((_) => _kunciSurat.currentState?.ajukan());
      case 'Dokumen':
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LayarDokumen()));
      case 'Bantuan':
        _buka(const LayarBantuan());
      case 'Pengaduan':
        _buka(const LayarPengaduan());
      case 'Pesan':
        _buka(const LayarPesan());
      case 'Kehadiran':
        _buka(const LayarKehadiranPerangkat());
      default:
        if (bukaInfo(context, layanan)) return;
        tampilkanSegera(context, layanan, ikon: _ikonLayanan[layanan] ?? Icons.rocket_launch_rounded);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: [
        _TabBeranda(key: _kunciBeranda, keTab: _keTab, aksi: _aksi),
        TabSurat(key: _kunciSurat),
        TabKabar(key: _kunciKabar),
        const LayarProfil(),
      ],
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: BoxDecoration(boxShadow: bayanganLembut()),
      child: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _keTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description_rounded),
            label: 'Surat',
          ),
          NavigationDestination(
            icon: Icon(Icons.newspaper_outlined),
            selectedIcon: Icon(Icons.newspaper_rounded),
            label: 'Kabar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    ),
  );
}

class _TabBeranda extends StatefulWidget {
  const _TabBeranda({super.key, required this.keTab, required this.aksi});

  final ValueChanged<int> keTab;
  final ValueChanged<String> aksi;

  @override
  State<_TabBeranda> createState() => _TabBerandaState();
}

class _TabBerandaState extends State<_TabBeranda> {
  List<PermohonanRingkas>? _permohonan;
  List<ArtikelRingkas>? _artikel;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final api = context.read<Sesi>().api;
    await Future.wait([
      api
          .get('/warga/permohonan')
          .then((d) {
            final l = daftarDari(d).map(PermohonanRingkas.dariJson).toList()
              ..sort((a, b) => (b.diajukan ?? DateTime(0)).compareTo(a.diajukan ?? DateTime(0)));
            if (mounted) setState(() => _permohonan = l);
          })
          .catchError((_) {
            if (mounted) setState(() => _permohonan = const []);
          }),
      api
          .get('/artikel', query: {'per_halaman': 6})
          .then((d) {
            if (mounted) setState(() => _artikel = daftarDari(d).map(ArtikelRingkas.dariJson).toList());
          })
          .catchError((_) {
            if (mounted) setState(() => _artikel = const []);
          }),
    ]);
  }

  void _lainnya() => showModalBottomSheet<void>(
    context: context,
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text('Semua layanan', style: Theme.of(c).textTheme.titleLarge),
          ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.82,
            children: [
              for (final l in [..._layananUtama, ..._layananLain])
                IkonLayanan(
                  ikon: l.$1,
                  label: l.$2,
                  warna: l.$3,
                  onTap: () {
                    Navigator.pop(c);
                    widget.aksi(l.$2);
                  },
                ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    final akun = sesi.akun;
    final info = sesi.info;
    final aktif = _permohonan?.where((p) => p.aktif).toList();

    return RefreshIndicator(
      color: Warna.zamrud,
      onRefresh: _muat,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          LatarAtas(
            tinggi: 196,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AvatarInisial(inisial: akun?.inisial ?? '?'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${salam()},', style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
                              Text(
                                '${akun?.panggilan ?? 'Warga'} 👋',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        _TombolBulat(
                          ikon: Icons.mail_rounded,
                          onTap: () => widget.aksi('Pesan'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LogoDesa(url: info?.logo, ukuran: 26),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              info?.namaLengkap ?? 'Desa',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Muncul(
                      child: _KartuSurat(
                        aktif: aktif,
                        onBuka: () => widget.aksi(aktif?.isEmpty ?? false ? 'Ajukan' : 'Surat'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Muncul(
            tunda: const Duration(milliseconds: 120),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.82,
                children: [
                  for (final l in _layananUtama)
                    IkonLayanan(ikon: l.$1, label: l.$2, warna: l.$3, onTap: () => widget.aksi(l.$2)),
                  IkonLayanan(ikon: Icons.grid_view_rounded, label: 'Lainnya', warna: Warna.teksRedup, onTap: _lainnya),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Muncul(
            tunda: const Duration(milliseconds: 220),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _BannerPerangkat(
                onTap: () => bukaInfo(context, 'Perangkat'),
              ),
            ),
          ),
          const SizedBox(height: 18),
          JudulBagian(judul: 'Kabar desa', aksi: 'Lihat semua', onAksi: () => widget.keTab(2)),
          SizedBox(
            height: 236,
            child: _artikel == null
                ? const Center(child: CircularProgressIndicator(color: Warna.zamrud))
                : _artikel!.isEmpty
                ? const Center(
                    child: Text('Belum ada kabar terbaru.', style: TextStyle(color: Warna.teksRedup)),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    itemCount: _artikel!.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => _KartuArtikel(
                      a: _artikel![i],
                      onTap: () => bukaArtikel(context, _artikel![i].id),
                    ),
                  ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

final _ikonLayanan = {
  for (final l in [..._layananUtama, ..._layananLain]) l.$2: l.$1,
};

const _layananUtama = <(IconData, String, Color)>[
  (Icons.description_rounded, 'Surat', Warna.zamrud),
  (Icons.folder_rounded, 'Dokumen', Warna.langit),
  (Icons.volunteer_activism_rounded, 'Bantuan', Warna.merahMuda),
  (Icons.campaign_rounded, 'Pengaduan', Warna.koral),
  (Icons.storefront_rounded, 'Lapak', Warna.oranye),
  (Icons.event_rounded, 'Agenda', Warna.ungu),
  (Icons.mail_rounded, 'Pesan', Warna.tosca),
];

const _layananLain = <(IconData, String, Color)>[
  (Icons.photo_library_rounded, 'Galeri', Warna.merahMuda),
  (Icons.groups_rounded, 'Perangkat', Warna.zamrud),
  (Icons.construction_rounded, 'Pembangunan', Warna.oranye),
  (Icons.how_to_reg_rounded, 'Kehadiran', Warna.langit),
];

class _TombolBulat extends StatelessWidget {
  const _TombolBulat({required this.ikon, required this.onTap});

  final IconData ikon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: 0.15),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Icon(ikon, color: Colors.white, size: 22),
      ),
    ),
  );
}

/// Kartu melayang: surat yang sedang berjalan, atau ajakan mengajukan surat.
class _KartuSurat extends StatelessWidget {
  const _KartuSurat({required this.aktif, required this.onBuka});

  final List<PermohonanRingkas>? aktif;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    final a = aktif;
    if (a == null) {
      return const Kartu(
        child: SizedBox(
          height: 92,
          child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
        ),
      );
    }
    if (a.isEmpty) {
      return Kartu(
        onTap: onBuka,
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(gradient: Warna.gradienEmas, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.edit_document, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Butuh surat keterangan?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  SizedBox(height: 3),
                  Text(
                    'Ajukan dari rumah, pantau sampai jadi.',
                    style: TextStyle(color: Warna.teksRedup, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Warna.teksRedup),
          ],
        ),
      );
    }
    final p = a.first;
    return Kartu(
      onTap: onBuka,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.route_rounded, color: Warna.zamrud, size: 18),
              const SizedBox(width: 6),
              Text(
                a.length > 1 ? '${a.length} surat sedang diproses' : 'Surat sedang diproses',
                style: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
              const Spacer(),
              const Icon(Icons.chevron_right_rounded, color: Warna.teksRedup, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            p.surat,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 2),
          Text(p.posisiLabel ?? p.statusLabel ?? '-', style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
          const SizedBox(height: 12),
          _Langkah(langkah: p.langkah, tte: p.jalurTte),
        ],
      ),
    );
  }
}

/// Bilah kemajuan 4 langkah: Kadus -> Kantor desa -> TTE -> Selesai.
class _Langkah extends StatelessWidget {
  const _Langkah({required this.langkah, required this.tte});

  final int langkah;
  final bool tte;

  @override
  Widget build(BuildContext context) {
    final label = tte ? ['Kadus', 'Kantor', 'TTE', 'Selesai'] : ['Diajukan', 'Diperiksa', 'Ditandatangani', 'Selesai'];
    return Row(
      children: [
        for (var i = 1; i <= 4; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= langkah ? (i == langkah ? Warna.emas : Warna.zamrud) : Warna.garis,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label[i - 1],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: i == langkah ? FontWeight.w800 : FontWeight.w500,
                    color: i <= langkah ? Warna.teks : Warna.teksRedup,
                  ),
                ),
              ],
            ),
          ),
          if (i < 4) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _BannerPerangkat extends StatelessWidget {
  const _BannerPerangkat({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    borderRadius: BorderRadius.circular(Ukuran.radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Ink(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF6D4AFF), Color(0xFF9F7BFF)])),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              bottom: -26,
              child: Icon(Icons.groups_rounded, size: 120, color: Colors.white.withValues(alpha: 0.16)),
            ),
            const Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kenali perangkat desamu',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Siapa yang bertugas dan siapa yang hadir di kantor hari ini.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 50),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _KartuArtikel extends StatelessWidget {
  const _KartuArtikel({required this.a, required this.onTap});

  final ArtikelRingkas a;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 236,
    child: Kartu(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Ukuran.radius)),
            child: SizedBox(
              height: 118,
              width: double.infinity,
              child: a.gambar == null
                  ? const _GambarKosong()
                  : CachedNetworkImage(
                      imageUrl: a.gambar!,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => const _GambarKosong(),
                      placeholder: (_, _) => Container(color: Warna.mint),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (a.kategori != null)
                  Text(
                    a.kategori!.toUpperCase(),
                    style: const TextStyle(
                      color: Warna.zamrud,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  a.judul,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.3),
                ),
                const SizedBox(height: 4),
                if (a.terbit != null)
                  Text(waktuRelatif(a.terbit!), style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _GambarKosong extends StatelessWidget {
  const _GambarKosong();

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: Warna.gradienUtama),
    child: const Center(child: Icon(Icons.image_rounded, color: Colors.white38, size: 40)),
  );
}
