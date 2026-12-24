import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/akun.dart';
import '../../komponen/biometrik.dart';
import '../../komponen/komponen.dart';
import '../info/tab_kabar.dart';
import '../umum/profil.dart';
import 'kehadiran_staf.dart';
import 'surat/tab_surat_staf.dart';

/// Kerangka aplikasi akun OpenSID: Beranda, Surat, Kehadiran (hanya perangkat desa), Profil.
class BerandaStaf extends StatefulWidget {
  const BerandaStaf({super.key});

  @override
  State<BerandaStaf> createState() => _BerandaStafState();
}

class _BerandaStafState extends State<BerandaStaf> {
  int _tab = 0;
  final _kunciBeranda = GlobalKey<_TabBerandaState>();
  final _kunciSurat = GlobalKey<TabSuratStafState>();
  final _kunciKehadiran = GlobalKey<TabKehadiranStafState>();

  /// Desa beralur standar OpenSID memproses surat lewat web: tab Surat tidak ditampilkan.
  bool _adaSurat = true;

  /// Absen hanya untuk akun yang terhubung ke data perangkat desa.
  bool _adaAbsen = true;

  void _keTab(int i) {
    if ((i == 1 && !_adaSurat) || (i == 2 && !_adaAbsen)) i = 0;
    setState(() => _tab = i);
    if (i == 0) _kunciBeranda.currentState?._muat();
    if (i == 1) _kunciSurat.currentState?.muat();
    if (i == 2) _kunciKehadiran.currentState?.muat();
  }

  Sesi? _sesi;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sesi = context.read<Sesi>();
    if (identical(sesi, _sesi)) return;
    _sesi?.tujuanPush.removeListener(_dariNotifikasi);
    _sesi = sesi..tujuanPush.addListener(_dariNotifikasi);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dariNotifikasi();
      if (mounted) tawarkanBiometrik(context);
    });
  }

  @override
  void dispose() {
    _sesi?.tujuanPush.removeListener(_dariNotifikasi);
    super.dispose();
  }

  /// Notifikasi diketuk: surat (antrean kadus/admin) atau beranda.
  void _dariNotifikasi() {
    final tujuan = _sesi?.tujuanPush.value;
    if (tujuan == null || !mounted) return;
    _sesi!.tujuanPush.value = null;
    Navigator.of(context).popUntil((r) => r.isFirst);
    _keTab(tujuan == 'surat' ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    _adaSurat = context.select<Sesi, bool>((s) => s.info?.suratTte ?? false);
    _adaAbsen = context.select<Sesi, bool>((s) => s.akun?.perangkatDesa ?? false);
    final tab = [0, if (_adaSurat) 1, if (_adaAbsen) 2, 3];
    final kini = tab.contains(_tab) ? _tab : 0;
    return Scaffold(
      body: IndexedStack(
        index: kini,
        children: [
          _TabBeranda(key: _kunciBeranda, keTab: _keTab),
          if (_adaSurat) TabSuratStaf(key: _kunciSurat) else const SizedBox.shrink(),
          if (_adaAbsen) TabKehadiranStaf(key: _kunciKehadiran) else const SizedBox.shrink(),
          const LayarProfil(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(boxShadow: bayanganLembut()),
        child: NavigationBar(
          selectedIndex: tab.indexOf(kini),
          onDestinationSelected: (i) => _keTab(tab[i]),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            if (_adaSurat)
              const NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2_rounded),
                label: 'Surat',
              ),
            if (_adaAbsen)
              const NavigationDestination(
                icon: Icon(Icons.fingerprint_outlined),
                selectedIcon: Icon(Icons.fingerprint_rounded),
                label: 'Kehadiran',
              ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _TabBeranda extends StatefulWidget {
  const _TabBeranda({super.key, required this.keTab});

  final void Function(int) keTab;

  @override
  State<_TabBeranda> createState() => _TabBerandaState();
}

class _TabBerandaState extends State<_TabBeranda> {
  Map<String, dynamic>? _data;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/staf/beranda');
      if (mounted) {
        setState(() {
          _data = (d as Map).cast<String, dynamic>();
          _galat = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    final akun = sesi.akun;
    final kehadiran = (_data?['kehadiran'] as Map?)?.cast<String, dynamic>();
    // Server lama mengirim [] untuk akun tanpa akses surat.
    final mentah = _data?['surat'];
    final surat = mentah is Map ? mentah.cast<String, dynamic>() : null;

    return RefreshIndicator(
      color: Warna.zamrud,
      onRefresh: _muat,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          LatarAtas(
            tinggi: 176,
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
                                akun?.nama ?? '-',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        LogoDesa(url: sesi.info?.logo, ukuran: 40),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          _CipPutih(Icons.calendar_today_rounded, tanggalPanjang(DateTime.now())),
                          for (final p in akun?.peran ?? const <String>[]) _CipPutih(_ikonPeran(p), labelPeran(p)),
                          if (akun?.dusun.isNotEmpty ?? false) _CipPutih(Icons.place_rounded, akun!.dusun.join(', ')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Muncul(
                      child: akun?.perangkatDesa ?? false
                          ? _KartuKehadiran(
                              data: _data,
                              kehadiran: kehadiran,
                              galat: _galat,
                              onTap: () => widget.keTab(2),
                            )
                          : _KartuAkun(akun: akun),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_galat != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: PanelPesan(pesan: _galat!),
            ),
          if (surat != null && surat.isNotEmpty) ...[
            const SizedBox(height: 14),
            const JudulBagian(judul: 'Persuratan hari ini'),
            Muncul(
              tunda: const Duration(milliseconds: 120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.35,
                  children: [
                    if (surat.containsKey('antrean_kadus'))
                      _Hitungan(
                        Icons.how_to_reg_rounded,
                        'Menunggu persetujuan Kadus',
                        surat['antrean_kadus'],
                        Warna.oranye,
                        () => widget.keTab(1),
                      ),
                    if (surat.containsKey('antrean_admin'))
                      _Hitungan(
                        Icons.inbox_rounded,
                        'Antrean kantor desa',
                        surat['antrean_admin'],
                        Warna.langit,
                        () => widget.keTab(1),
                      ),
                    if (surat.containsKey('siap_tte'))
                      _Hitungan(
                        Icons.upload_file_rounded,
                        'Siap dikirim ke e\u2011Surat',
                        surat['siap_tte'],
                        Warna.ungu,
                        () => widget.keTab(1),
                      ),
                    if (surat.containsKey('dikirim_tte'))
                      _Hitungan(
                        Icons.hourglass_top_rounded,
                        'Menunggu TTE',
                        surat['dikirim_tte'],
                        Warna.zamrud,
                        () => widget.keTab(1),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (!(akun?.perangkatDesa ?? false)) ...[
            const SizedBox(height: 14),
            const JudulBagian(judul: 'Informasi desa'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (ikon, label, warna) in pintasanInfo)
                    ActionChip(
                      avatar: Icon(ikon, color: warna, size: 18),
                      label: Text(label),
                      onPressed: () => bukaInfo(context, label),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  IconData _ikonPeran(String p) => switch (p) {
    'kadus' => Icons.holiday_village_rounded,
    'admin' => Icons.inventory_2_rounded,
    'arsip' => Icons.archive_rounded,
    _ => Icons.work_rounded,
  };
}

class _CipPutih extends StatelessWidget {
  const _CipPutih(this.ikon, this.label);

  final IconData ikon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(right: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, color: Colors.white, size: 13),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// Pengganti kartu kehadiran untuk akun yang bukan perangkat desa.
class _KartuAkun extends StatelessWidget {
  const _KartuAkun({required this.akun});

  final Akun? akun;

  @override
  Widget build(BuildContext context) => Kartu(
    child: Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Warna.zamrud.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.verified_user_rounded, color: Warna.zamrud, size: 30),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                akun?.grup ?? 'Pengguna OpenSID',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 2),
              Text(
                'Masuk sebagai @${akun?.username ?? '-'}',
                style: const TextStyle(color: Warna.teksRedup, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _KartuKehadiran extends StatelessWidget {
  const _KartuKehadiran({required this.data, required this.kehadiran, required this.galat, required this.onTap});

  final VoidCallback onTap;

  final Map<String, dynamic>? data;
  final Map<String, dynamic>? kehadiran;
  final String? galat;

  @override
  Widget build(BuildContext context) {
    if (data == null && galat == null) {
      return const Kartu(
        child: SizedBox(
          height: 96,
          child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
        ),
      );
    }
    final k = kehadiran;
    if (k == null) {
      return const Kartu(
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Warna.teksRedup),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Data kehadiran belum tersedia di desa ini.',
                style: TextStyle(color: Warna.teksRedup),
              ),
            ),
          ],
        ),
      );
    }
    final hadir = (k['sedang_hadir'] as Map?)?.cast<String, dynamic>();
    final jamKerja = (k['jam_kerja'] as Map?)?.cast<String, dynamic>();
    final pesan = teksAtauNull(k['pesan']);
    final (warna, ikon, judul) = hadir != null
        ? (Warna.zamrud, Icons.check_circle_rounded, 'Hadir sejak ${jam('${hadir['jam_masuk']}')}')
        : k['bisa_masuk'] == true
        ? (Warna.oranye, Icons.schedule_rounded, 'Belum absen masuk')
        : (Warna.teksRedup, Icons.event_busy_rounded, 'Absen belum dibuka');

    return Kartu(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: warna.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(16)),
            child: Icon(ikon, color: warna, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'KEHADIRAN HARI INI',
                  style: TextStyle(
                    color: Warna.teksRedup,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(judul, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 2),
                Text(
                  pesan ??
                      (jamKerja == null
                          ? 'Hari ini bukan hari kerja.'
                          : 'Jam kerja ${jam('${jamKerja['masuk']}')} – ${jam('${jamKerja['keluar']}')}'),
                  style: const TextStyle(color: Warna.teksRedup, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Warna.teksRedup),
        ],
      ),
    );
  }
}

String? teksAtauNull(Object? v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class _Hitungan extends StatelessWidget {
  const _Hitungan(this.ikon, this.label, this.nilai, this.warna, this.onTap);

  final VoidCallback onTap;

  final IconData ikon;
  final String label;
  final Object? nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(16),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: warna.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
              child: Icon(ikon, color: warna, size: 20),
            ),
            const Spacer(),
            Text(
              '${nilai ?? 0}',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color.lerp(warna, Colors.black, 0.15)),
            ),
          ],
        ),
        const Spacer(),
        Text(label, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.3)),
      ],
    ),
  );
}
