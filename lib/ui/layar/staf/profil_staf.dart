import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/format.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/info_desa.dart' show teks;
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';
import 'surat/komponen_staf.dart';

/// Data akun & perangkat desa (`GET /staf/profil`).
class LayarDataPerangkat extends StatefulWidget {
  const LayarDataPerangkat({super.key});

  @override
  State<LayarDataPerangkat> createState() => _LayarDataPerangkatState();
}

class _LayarDataPerangkatState extends State<LayarDataPerangkat> {
  Map<String, dynamic>? _d;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/staf/profil');
      if (mounted) setState(() => _d = (d as Map).cast<String, dynamic>());
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final p = (d?['pamong'] as Map?)?.cast<String, dynamic>();
    final perangkat = context.watch<Sesi>().akun?.perangkatDesa ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(perangkat ? 'Data perangkat desa' : 'Data akun')),
      body: d == null
          ? Center(
              child: _galat != null ? GagalMuat(pesan: _galat!, onUlang: _muat) : const CircularProgressIndicator(color: Warna.zamrud),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: bayanganLembut()),
                    child: ClipOval(
                      child: GambarJaringan(url: teks(p?['foto']), ikon: Icons.person_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  teks(p?['nama']) ?? teks(d['nama']) ?? '-',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (teks(p?['jabatan']) != null)
                  Text(
                    p!['jabatan'],
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w700),
                  ),
                const SizedBox(height: 18),
                KartuBagian(
                  judul: 'Akun',
                  ikon: Icons.account_circle_rounded,
                  anak: [
                    BarisData('Nama pengguna', teks(d['username'])),
                    BarisData('Email', teks(d['email'])),
                    BarisData('Telepon', teks(d['telepon'])),
                    BarisData('Grup', teks(d['grup'])),
                    BarisData('Wilayah', (d['dusun'] as List?)?.join(', ')),
                  ],
                ),
                if (p != null)
                  KartuBagian(
                    judul: 'Kepegawaian',
                    ikon: Icons.work_rounded,
                    anak: [
                      BarisData('NIP', teks(p['nip'])),
                      BarisData('NIAP', teks(p['niap'])),
                      BarisData('Pangkat', teks(p['pangkat'])),
                      BarisData('No. SK', teks(p['no_sk'])),
                      BarisData('Tanggal SK', bacaWaktu(p['tanggal_sk']) == null ? null : tanggalPanjang(bacaWaktu(p['tanggal_sk'])!)),
                      BarisData('Absen', p['absen'] == true ? 'Memakai absen' : 'Tidak memakai absen'),
                    ],
                  )
                else
                  const PanelPesan(
                    pesan: 'Akun ini tidak terhubung ke data perangkat desa, jadi tidak memakai absen.',
                    galat: false,
                  ),
              ],
            ),
    );
  }
}

/// Ganti kata sandi akun perangkat desa.
class LayarGantiSandi extends StatefulWidget {
  const LayarGantiSandi({super.key});

  @override
  State<LayarGantiSandi> createState() => _LayarGantiSandiState();
}

class _LayarGantiSandiState extends State<LayarGantiSandi> {
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _kirim = false;
  bool _lihat = false;
  Map<String, String> _galat = const {};
  String? _umum;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  static final _aturan = <(String, bool Function(String))>[
    ('8–20 karakter', (s) => s.length >= 8 && s.length <= 20),
    ('Huruf besar', (s) => s.contains(RegExp('[A-Z]'))),
    ('Huruf kecil', (s) => s.contains(RegExp('[a-z]'))),
    ('Angka', (s) => s.contains(RegExp('[0-9]'))),
    ('Karakter khusus', (s) => s.contains(RegExp(r'[^A-Za-z0-9]'))),
  ];

  Future<void> _simpan() async {
    setState(() {
      _galat = const {};
      _umum = null;
    });
    if (_baru.text != _ulang.text) {
      setState(() => _galat = {'sandi_baru_konfirmasi': 'Konfirmasi tidak sama.'});
      return;
    }
    setState(() => _kirim = true);
    try {
      await context.read<Sesi>().gantiSandi(_lama.text, _baru.text, _ulang.text);
      if (mounted) {
        tampilkanPesan(context, 'Kata sandi diganti. Perangkat lain perlu masuk ulang.');
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = {
            for (final g in e.errors.entries)
              if (g.value.isNotEmpty) g.key: g.value.first,
          };
          _umum = _galat.isEmpty ? e.pesan : null;
        });
      }
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  Widget _isian(TextEditingController c, String label, String kunci) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      obscureText: !_lihat,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        errorText: _galat[kunci],
        suffixIcon: IconButton(
          icon: Icon(_lihat ? Icons.visibility_off_rounded : Icons.visibility_rounded),
          onPressed: () => setState(() => _lihat = !_lihat),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final semua = _aturan.every((a) => a.$2(_baru.text));
    return Scaffold(
      appBar: AppBar(title: const Text('Ganti kata sandi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _isian(_lama, 'Kata sandi lama', 'sandi_lama'),
          _isian(_baru, 'Kata sandi baru', 'sandi_baru'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in _aturan)
                Chip(
                  avatar: Icon(
                    a.$2(_baru.text) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: a.$2(_baru.text) ? Warna.zamrud : Warna.teksRedup,
                  ),
                  label: Text(a.$1, style: const TextStyle(fontSize: 12.5)),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Warna.garis),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _isian(_ulang, 'Ulangi kata sandi baru', 'sandi_baru_konfirmasi'),
          if (_umum != null) PanelPesan(pesan: _umum!),
          const SizedBox(height: 12),
          TombolUtama(
            label: 'Simpan kata sandi',
            ikon: Icons.lock_reset_rounded,
            memuat: _kirim,
            onPressed: _kirim || !semua || _lama.text.isEmpty ? null : _simpan,
          ),
        ],
      ),
    );
  }
}
