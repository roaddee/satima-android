import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/akun.dart';
import '../../komponen/komponen.dart';
import '../umum/profil.dart';

/// Kerangka aplikasi perangkat desa: Beranda, Surat, Kehadiran, Profil.
class BerandaStaf extends StatefulWidget {
  const BerandaStaf({super.key});

  @override
  State<BerandaStaf> createState() => _BerandaStafState();
}

class _BerandaStafState extends State<BerandaStaf> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: [
        const _TabBeranda(),
        _Segera(
          judul: 'Persuratan',
          ikon: Icons.inventory_2_rounded,
          isi: 'Antrean Kepala Dusun, daftar surat e-Surat, unggah PDF ber-TTE, dan arsip akan tampil di sini.',
        ),
        _Segera(
          judul: 'Kehadiran',
          ikon: Icons.fingerprint_rounded,
          isi: 'Absen masuk dan keluar dengan lokasi GPS, riwayat, dan rekap bulanan akan tampil di sini.',
        ),
        const LayarProfil(),
      ],
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: BoxDecoration(boxShadow: bayanganLembut()),
      child: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Surat',
          ),
          NavigationDestination(
            icon: Icon(Icons.fingerprint_outlined),
            selectedIcon: Icon(Icons.fingerprint_rounded),
            label: 'Kehadiran',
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
  const _TabBeranda();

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
    final surat = (_data?['surat'] as Map?)?.cast<String, dynamic>();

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
                      child: _KartuKehadiran(data: _data, kehadiran: kehadiran, galat: _galat),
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
                      ),
                    if (surat.containsKey('antrean_admin'))
                      _Hitungan(Icons.inbox_rounded, 'Antrean kantor desa', surat['antrean_admin'], Warna.langit),
                    if (surat.containsKey('siap_tte'))
                      _Hitungan(
                        Icons.upload_file_rounded,
                        'Siap dikirim ke e\u2011Surat',
                        surat['siap_tte'],
                        Warna.ungu,
                      ),
                    if (surat.containsKey('dikirim_tte'))
                      _Hitungan(Icons.hourglass_top_rounded, 'Menunggu TTE', surat['dikirim_tte'], Warna.zamrud),
                  ],
                ),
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

class _KartuKehadiran extends StatelessWidget {
  const _KartuKehadiran({required this.data, required this.kehadiran, required this.galat});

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
                'Akun ini belum terhubung ke data perangkat desa, jadi tidak memakai absen.',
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
      onTap: () => tampilkanSegera(context, 'Absen GPS', ikon: Icons.fingerprint_rounded),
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
  const _Hitungan(this.ikon, this.label, this.nilai, this.warna);

  final IconData ikon;
  final String label;
  final Object? nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(16),
    onTap: () => tampilkanSegera(context, 'Persuratan', ikon: ikon),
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

class _Segera extends StatelessWidget {
  const _Segera({required this.judul, required this.ikon, required this.isi});

  final String judul, isi;
  final IconData ikon;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(judul)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(color: Warna.mint, shape: BoxShape.circle, boxShadow: bayanganLembut()),
              child: Icon(ikon, color: Warna.zamrud, size: 56),
            ),
            const SizedBox(height: 24),
            Text('Segera hadir', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              isi,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Warna.teksRedup),
            ),
          ],
        ),
      ),
    ),
  );
}
