import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../core/unduh.dart';
import '../../../../models/akun.dart';
import '../../../../models/layanan.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import '../../umum/profil.dart' show samarkanNik;

/// Buka salinan cetak (HTML Layanan Mandiri) biodata / KK di peramban perangkat.
Future<void> bukaSalinan(BuildContext context, {required bool kk}) async {
  final api = context.read<Sesi>().api;
  tampilkanPesan(context, 'Menyiapkan salinan…');
  try {
    final jalur = await unduhBerkas(api, kk ? '/warga/profil/kk' : '/warga/profil/biodata', kk ? 'salinan-kk.html' : 'salinan-biodata.html');
    await bukaBerkas(jalur);
  } on ApiException catch (e) {
    if (context.mounted) tampilkanPesan(context, e.pesan);
  }
}

/// Biodata penduduk + anggota keluarga.
class LayarBiodata extends StatefulWidget {
  const LayarBiodata({super.key, this.awalKeluarga = false});

  /// Langsung gulir ke bagian Kartu Keluarga.
  final bool awalKeluarga;

  @override
  State<LayarBiodata> createState() => _LayarBiodataState();
}

class _LayarBiodataState extends State<LayarBiodata> {
  Biodata? _b;
  String? _galat;
  final _kunciKk = GlobalKey();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await context.read<Sesi>().api.get('/warga/profil');
      if (!mounted) return;
      setState(() => _b = Biodata((d as Map).cast<String, dynamic>()));
      if (widget.awalKeluarga) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final c = _kunciKk.currentContext;
          if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _b;
    if (b == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Biodata')),
        body: Center(child: _galat != null ? GagalMuat(pesan: _galat!, onUlang: _muat) : const CircularProgressIndicator(color: Warna.zamrud)),
      );
    }
    final lahir = bacaWaktu(b['tanggal_lahir']);
    final alamat = [
      b['alamat'],
      if (b['rt'] != null) 'RT ${b['rt']}',
      if (b['rw'] != null) 'RW ${b['rw']}',
      if (b['dusun'] != null) '${context.read<Sesi>().info?.sebutanDusun ?? 'Dusun'} ${b['dusun']}',
    ].whereType<String>().where((s) => s.isNotEmpty).join(', ');
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 230,
            backgroundColor: Warna.zamrudTua,
            foregroundColor: Colors.white,
            title: const Text('Biodata', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            flexibleSpace: FlexibleSpaceBar(
              background: LatarGradien(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                    child: Column(
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white70, width: 3)),
                          child: ClipOval(
                            child: b['foto'] != null
                                ? GambarJaringan(url: b['foto'], ikon: Icons.person_rounded)
                                : AvatarInisial(inisial: inisialNama(b['nama'] ?? '?'), ukuran: 84),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(b['nama'] ?? '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('NIK ${samarkanNik(b['nik'])}', style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            sliver: SliverList.list(
              children: [
                _Bagian(
                  judul: 'Identitas',
                  ikon: Icons.badge_rounded,
                  baris: [
                    ('NIK', b['nik']),
                    ('Jenis kelamin', b['jenis_kelamin']),
                    ('Tempat, tanggal lahir', [b['tempat_lahir'], if (lahir != null) tanggalPanjang(lahir).split(', ').last].whereType<String>().join(', ')),
                    ('Agama', b['agama']),
                    ('Golongan darah', b['golongan_darah']),
                    ('Kewarganegaraan', b['warganegara']),
                  ],
                ),
                _Bagian(
                  judul: 'Pendidikan & pekerjaan',
                  ikon: Icons.school_rounded,
                  baris: [('Pendidikan', b['pendidikan']), ('Pekerjaan', b['pekerjaan']), ('Status perkawinan', b['status_perkawinan'])],
                ),
                _Bagian(
                  judul: 'Alamat & kontak',
                  ikon: Icons.home_rounded,
                  baris: [('Alamat', alamat), ('Telepon', b['telepon']), ('Email', b['email'])],
                ),
                _Bagian(
                  judul: 'Orang tua',
                  ikon: Icons.diversity_3_rounded,
                  baris: [('Nama ayah', b['nama_ayah']), ('Nama ibu', b['nama_ibu'])],
                ),
                const SizedBox(height: 6),
                Row(
                  key: _kunciKk,
                  children: [
                    const Icon(Icons.family_restroom_rounded, color: Warna.ungu),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Kartu Keluarga', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                    if (b['no_kk'] != null) Text(b['no_kk']!, style: const TextStyle(color: Warna.teksRedup, fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ],
                ),
                const SizedBox(height: 10),
                for (final a in b.anggota)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Kartu(
                      padding: const EdgeInsets.all(12),
                      warna: a['saya'] == true ? const Color(0xFFF0FBF6) : null,
                      child: Row(
                        children: [
                          AvatarInisial(inisial: inisialNama('${a['nama'] ?? '?'}'), ukuran: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${a['nama'] ?? '-'}${a['saya'] == true ? ' (saya)' : ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text(
                                  [a['hubungan'], a['jenis_kelamin'], umurDari(bacaWaktu(a['tanggal_lahir']))].whereType<String>().join(' · '),
                                  style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (b.kelompok.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _Bagian(
                    judul: 'Kelompok',
                    ikon: Icons.groups_2_rounded,
                    baris: [for (final k in b.kelompok) ('${k['nama']}', '${k['jabatan'] ?? 'Anggota'}')],
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => bukaSalinan(context, kk: true),
                  icon: const Icon(Icons.print_rounded),
                  label: const Text('Salinan Kartu Keluarga (cetak)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => bukaSalinan(context, kk: false),
                  icon: const Icon(Icons.description_rounded),
                  label: const Text('Salinan biodata (cetak)'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Data tidak sesuai? Hubungi kantor desa dengan membawa dokumen pendukung.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "12 tahun" dari tanggal lahir.
String? umurDari(DateTime? lahir, [DateTime? kini]) {
  if (lahir == null) return null;
  final k = kini ?? DateTime.now();
  var u = k.year - lahir.year;
  if (k.month < lahir.month || (k.month == lahir.month && k.day < lahir.day)) u--;
  return u < 1 ? 'bayi' : '$u tahun';
}

class _Bagian extends StatelessWidget {
  const _Bagian({required this.judul, required this.ikon, required this.baris});

  final String judul;
  final IconData ikon;
  final List<(String, String?)> baris;

  @override
  Widget build(BuildContext context) {
    final isi = baris.where((b) => (b.$2 ?? '').trim().isNotEmpty).toList();
    if (isi.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Kartu(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, color: Warna.zamrud, size: 20),
                const SizedBox(width: 8),
                Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 8),
            for (final b in isi)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 130, child: Text(b.$1, style: const TextStyle(color: Warna.teksRedup, fontSize: 13))),
                    Expanded(child: Text(b.$2!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
