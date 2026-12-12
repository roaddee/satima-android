import 'package:dio/dio.dart' show DioMediaType, FormData, MultipartFile;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/lokasi.dart';
import '../../../core/selfie.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/info_desa.dart' show teks;
import '../../../models/staf.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';

/// Tab Kehadiran perangkat desa: absen GPS, rekap & riwayat bulanan, laporan warga.
class TabKehadiranStaf extends StatefulWidget {
  const TabKehadiranStaf({super.key});

  @override
  State<TabKehadiranStaf> createState() => TabKehadiranStafState();
}

class TabKehadiranStafState extends State<TabKehadiranStaf> {
  StatusKehadiran? _status;
  String? _galat;
  bool _tolak = false; // 403: akun tanpa pamong / fitur nonaktif
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  Map<String, dynamic>? _rekap;
  List<Map<String, dynamic>>? _hari;
  List<Map<String, dynamic>> _laporan = const [];
  String? _proses; // 'masuk' | 'keluar'
  bool _dimuat = false;

  String get _kunciBulan => '${_bulan.year}-${_bulan.month.toString().padLeft(2, '0')}';

  void muat() {
    if (_dimuat) return;
    _dimuat = true;
    segarkan();
  }

  Future<void> segarkan() async {
    final api = context.read<Sesi>().api;
    setState(() => _galat = null);
    try {
      final s = await api.get('/staf/kehadiran/status');
      if (mounted) setState(() => _status = StatusKehadiran((s as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.pesan;
          _tolak = e.status == 403;
        });
      }
      if (e.status == 403) return;
    }
    await _muatBulan();
  }

  Future<void> _muatBulan() async {
    final api = context.read<Sesi>().api;
    final q = {'bulan': _kunciBulan};
    try {
      final hasil = await Future.wait([
        api.get('/staf/kehadiran/rekap', query: q),
        api.get('/staf/kehadiran', query: q),
        api.get('/staf/kehadiran/laporan-warga', query: q),
      ]);
      if (!mounted) return;
      setState(() {
        _rekap = (hasil[0] as Map).cast<String, dynamic>();
        _hari = [
          for (final h in ((hasil[1] as Map)['hari'] as List? ?? const []))
            if (h is Map) h.cast<String, dynamic>(),
        ];
        _laporan = [
          for (final h in ((hasil[2] as Map)['item'] as List? ?? const []))
            if (h is Map) h.cast<String, dynamic>(),
        ];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat ??= e.pesan);
    }
  }

  Future<void> _absen(bool masuk) async {
    final s = _status;
    String? alasan;
    if (!masuk) {
      final pilihan = s?.alasanKeluar ?? const [];
      if (pilihan.isNotEmpty) {
        alasan = await showModalBottomSheet<String>(
          context: context,
          builder: (c) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text('Alasan keluar', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                ),
                for (final a in pilihan)
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Warna.zamrud),
                    title: Text(a[0].toUpperCase() + a.substring(1)),
                    onTap: () => Navigator.pop(c, a),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
        if (alasan == null) return;
      }
    }
    HasilSelfie? selfie;
    if (_status?.wajibSelfie == true) {
      if (!mounted) return;
      selfie = await ambilSelfie(context, masuk ? 'Selfie absen masuk' : 'Selfie absen keluar');
      if (selfie == null || !mounted) return;
    }
    setState(() => _proses = masuk ? 'masuk' : 'keluar');
    try {
      final l = await ambilLokasi();
      if (!mounted) return;
      final api = context.read<Sesi>().api;
      final jalur = masuk ? '/staf/kehadiran/masuk' : '/staf/kehadiran/keluar';
      final isian = <String, dynamic>{'lat': l.lat, 'lng': l.lng, 'akurasi': l.akurasi, 'alasan': ?alasan};
      final d = selfie == null
          ? await api.post(jalur, data: isian)
          : await api.kirimBerkas(
              jalur,
              FormData.fromMap({
                ...isian,
                'foto': MultipartFile.fromBytes(selfie.foto, filename: 'selfie.jpg', contentType: DioMediaType('image', 'jpeg')),
                'keaktifan_lolos': 1,
                'keaktifan_langkah': selfie.langkah.join(','),
                'keaktifan_durasi_ms': selfie.durasiMs,
              }),
            );
      if (!mounted) return;
      final m = (d as Map).cast<String, dynamic>();
      setState(() => _status = StatusKehadiran(m));
      await _sukses(teks(m['pesan']) ?? (masuk ? 'Absen masuk tercatat.' : 'Absen keluar tercatat.'), masuk);
      _muatBulan();
    } on ApiException catch (e) {
      if (mounted) _gagal(e.pesan);
    } finally {
      if (mounted) setState(() => _proses = null);
    }
  }

  Future<void> _sukses(String pesan, bool masuk) => showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(gradient: Warna.gradienUtama, shape: BoxShape.circle),
                child: Icon(masuk ? Icons.how_to_reg_rounded : Icons.waving_hand_rounded, color: Colors.white, size: 44),
              ),
            ),
            const SizedBox(height: 16),
            Text(masuk ? 'Selamat bekerja!' : 'Sampai jumpa!', style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Warna.teksRedup),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.pop(c),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: const Text('Oke'),
            ),
          ],
        ),
      ),
    ),
  );

  void _gagal(String pesan) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.location_off_rounded, color: Warna.koral, size: 40),
      title: const Text('Absen belum berhasil'),
      content: Text(pesan, textAlign: TextAlign.center),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Mengerti'))],
    ),
  );

  void _gantiBulan(int geser) {
    final b = DateTime(_bulan.year, _bulan.month + geser);
    final kini = DateTime.now();
    if (b.isAfter(DateTime(kini.year, kini.month))) return;
    setState(() {
      _bulan = b;
      _rekap = null;
      _hari = null;
    });
    _muatBulan();
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    return Scaffold(
      appBar: AppBar(title: const Text('Kehadiran')),
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: segarkan,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (_tolak)
              Kosong(
                ikon: Icons.fingerprint_rounded,
                judul: 'Absen tidak tersedia',
                isi: _galat ?? 'Akun ini belum terhubung ke data perangkat desa.',
              )
            else if (s == null)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: _galat != null
                      ? GagalMuat(pesan: _galat!, onUlang: segarkan)
                      : const CircularProgressIndicator(color: Warna.zamrud),
                ),
              )
            else ...[
              Muncul(
                child: _KartuAbsen(s: s, proses: _proses, onAbsen: _absen),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  IconButton(onPressed: () => _gantiBulan(-1), icon: const Icon(Icons.chevron_left_rounded)),
                  Expanded(
                    child: Text(
                      '${namaBulan(_bulan)} ${_bulan.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                  IconButton(onPressed: () => _gantiBulan(1), icon: const Icon(Icons.chevron_right_rounded)),
                ],
              ),
              const SizedBox(height: 8),
              if (_rekap != null)
                _Rekap(r: _rekap!)
              else
                const SizedBox(
                  height: 90,
                  child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
                ),
              if (_laporan.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Warna.koral.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.flag_rounded, color: Warna.koral, size: 20),
                          const SizedBox(width: 8),
                          Text('${_laporan.length} laporan warga bulan ini', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final l in _laporan)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            [_waktuSingkat(bacaWaktu(l['waktu'])), teks(l['keterangan'])].whereType<String>().join(' · '),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const Text('Riwayat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              if (_hari != null)
                for (final h in _hari!) _BarisHari(h: h),
            ],
          ],
        ),
      ),
    );
  }
}

String? _waktuSingkat(DateTime? t) =>
    t == null ? null : '${tanggalPendek(t)} ${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

String namaBulan(DateTime t) => const [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
][t.month - 1];

class _KartuAbsen extends StatelessWidget {
  const _KartuAbsen({required this.s, required this.proses, required this.onAbsen});

  final StatusKehadiran s;
  final String? proses;
  final void Function(bool masuk) onAbsen;

  @override
  Widget build(BuildContext context) {
    final hadir = s.sedangHadir;
    final jk = s.jamKerja;
    final masuk = !s.bisaKeluar;
    final bisa = masuk ? s.bisaMasuk : s.bisaKeluar;
    final kini = DateTime.now();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: Warna.gradienUtama, borderRadius: BorderRadius.circular(28), boxShadow: bayanganLembut()),
      child: Column(
        children: [
          Text(tanggalPanjang(kini), style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          StreamBuilder<DateTime>(
            stream: Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
            initialData: kini,
            builder: (_, w) {
              final t = w.data!;
              return Text(
                '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, letterSpacing: 1),
              );
            },
          ),
          if (jk != null)
            Text(
              'Jam kerja ${jam('${jk['masuk']}')} – ${jam('${jk['keluar']}')}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: bisa && proses == null ? () => onAbsen(masuk) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: bisa ? (masuk ? Warna.gradienEmas : const LinearGradient(colors: [Color(0xFFFF7A59), Color(0xFFFFA36C)])) : null,
                color: bisa ? null : Colors.white.withValues(alpha: 0.14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 6),
                boxShadow: bisa
                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 24, offset: const Offset(0, 10))]
                    : null,
              ),
              child: proses != null
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          masuk ? Icons.fingerprint_rounded : Icons.logout_rounded,
                          size: 52,
                          color: bisa ? Warna.zamrudTua : Colors.white54,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          masuk ? 'Absen masuk' : 'Absen keluar',
                          style: TextStyle(fontWeight: FontWeight.w800, color: bisa ? Warna.zamrudTua : Colors.white54),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            proses != null
                ? 'Mengambil lokasi GPS…'
                : hadir != null
                ? 'Hadir sejak ${jam('${hadir['jam_masuk']}')}'
                : (s.pesan ?? (bisa ? 'Pastikan Anda berada di kantor desa' : 'Absen belum dibuka')),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          if (s.radius != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.my_location_rounded, color: Colors.white70, size: 14),
                const SizedBox(width: 4),
                Text('Radius ${s.radius!.round()} m dari kantor desa', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ],
            ),
          ],
          if (s.catatan.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final c in s.catatan)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      '${jam('${c['jam_masuk']}')} – ${c['jam_keluar'] == null ? '…' : jam('${c['jam_keluar']}')}',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Rekap extends StatelessWidget {
  const _Rekap({required this.r});

  final Map<String, dynamic> r;

  @override
  Widget build(BuildContext context) {
    int n(String k) => (r[k] as num?)?.toInt() ?? 0;
    final berjalan = n('hari_kerja_berjalan');
    final persen = berjalan == 0 ? 0.0 : (n('hadir') / berjalan).clamp(0, 1).toDouble();
    return Kartu(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(value: persen, strokeWidth: 8, color: Warna.zamrud, backgroundColor: Warna.mint),
                    ),
                    Text('${(persen * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${n('hadir')} dari $berjalan hari kerja', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text('Total ${n('hari_kerja')} hari kerja bulan ini', style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Angka('Izin', n('izin'), Warna.langit),
              _Angka('Sakit', n('sakit'), Warna.merahMuda),
              _Angka('Cuti', n('cuti'), Warna.ungu),
              _Angka('Dinas', n('dinas_luar'), Warna.tosca),
              _Angka('Alpa', n('tanpa_keterangan'), Warna.koral),
            ],
          ),
        ],
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.label, this.nilai, this.warna);

  final String label;
  final int nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$nilai',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: warna),
        ),
        Text(label, style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
      ],
    ),
  );
}

class _BarisHari extends StatelessWidget {
  const _BarisHari({required this.h});

  final Map<String, dynamic> h;

  @override
  Widget build(BuildContext context) {
    final t = bacaWaktu(h['tanggal']);
    final status = teks(h['status']);
    final libur = teks(h['libur']);
    final kerja = h['hari_kerja'] == true;
    final catatan = [
      for (final c in (h['catatan'] as List? ?? const []))
        if (c is Map) c,
    ];
    final (warna, label) = status == null
        ? (Warna.teksRedup, libur ?? (kerja ? 'Belum ada catatan' : 'Libur'))
        : switch (status.toLowerCase()) {
            'hadir' => (Warna.zamrud, 'Hadir'),
            'tanpa keterangan' => (Warna.koral, 'Tanpa keterangan'),
            _ => (Warna.oranye, status[0].toUpperCase() + status.substring(1)),
          };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Warna.garis),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Column(
                children: [
                  Text('${t?.day ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  Text(teks(h['hari'])?.substring(0, 3) ?? '', style: const TextStyle(color: Warna.teksRedup, fontSize: 11.5)),
                ],
              ),
            ),
            Container(width: 1, height: 34, color: Warna.garis, margin: const EdgeInsets.symmetric(horizontal: 12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: warna, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  if (catatan.isNotEmpty)
                    Text(
                      catatan
                          .map((c) => '${jam('${c['jam_masuk']}')} – ${c['jam_keluar'] == null ? '…' : jam('${c['jam_keluar']}')}')
                          .join(', '),
                      style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                    ),
                ],
              ),
            ),
            for (final (url, jenis) in [
              for (final c in catatan) ...[
                if (teks(c['foto_masuk']) != null) (teks(c['foto_masuk'])!, 'masuk'),
                if (teks(c['foto_keluar']) != null) (teks(c['foto_keluar'])!, 'keluar'),
              ],
            ])
              IconButton(
                tooltip: 'Selfie $jenis',
                visualDensity: VisualDensity.compact,
                icon: Icon(jenis == 'masuk' ? Icons.face_rounded : Icons.face_retouching_natural_rounded, size: 20, color: Warna.zamrud),
                onPressed: () => _lihatSelfie(context, url, 'Selfie absen $jenis'),
              ),
            if (catatan.any((c) => c['lewat_aplikasi'] == true))
              const Tooltip(
                message: 'Lewat aplikasi (GPS)',
                child: Icon(Icons.phone_android_rounded, size: 18, color: Warna.zamrud),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tampilkan selfie absen. Foto dilindungi token, jadi dimuat dengan header Authorization.
Future<void> _lihatSelfie(BuildContext context, String url, String judul) {
  final token = context.read<Sesi>().api.token;
  return showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.network(
            url,
            headers: {if (token != null) 'Authorization': 'Bearer $token'},
            fit: BoxFit.cover,
            height: 360,
            width: double.infinity,
            loadingBuilder: (_, child, p) =>
                p == null ? child : const SizedBox(height: 360, child: Center(child: CircularProgressIndicator())),
            errorBuilder: (_, _, _) => const SizedBox(
              height: 200,
              child: Center(child: Text('Foto tidak dapat dimuat.', style: TextStyle(color: Warna.teksRedup))),
            ),
          ),
          ListTile(
            title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
            trailing: TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup')),
          ),
        ],
      ),
    ),
  );
}
