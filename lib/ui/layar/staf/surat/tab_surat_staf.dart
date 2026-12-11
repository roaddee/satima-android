import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/staf.dart';
import '../../../komponen/daftar_berhalaman.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import 'detail_admin.dart';
import 'detail_kadus.dart';
import 'komponen_staf.dart';

/// Tab Surat perangkat desa: bagian sesuai peran (Kadus, e-Surat, Arsip).
class TabSuratStaf extends StatefulWidget {
  const TabSuratStaf({super.key});

  @override
  State<TabSuratStaf> createState() => TabSuratStafState();
}

class TabSuratStafState extends State<TabSuratStaf> {
  final _kunci = <String, GlobalKey<_DaftarSuratState>>{};

  /// Segarkan semua daftar (dipanggil saat tab dibuka).
  void muat() {
    for (final k in _kunci.values) {
      k.currentState?.segarkan();
    }
  }

  @override
  Widget build(BuildContext context) {
    final akun = context.watch<Sesi>().akun;
    final peran = akun?.peran ?? const <String>[];
    final bagian = <(String, String)>[
      if (peran.contains('kadus')) ('kadus', 'Antrean Kadus'),
      if (peran.contains('admin')) ('admin', 'e-Surat'),
      if (peran.contains('kadus')) ('register', 'Register'),
      if (peran.contains('arsip') || peran.contains('kadus')) ('arsip', 'Arsip TTE'),
    ];
    if (bagian.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Persuratan')),
        body: const Kosong(
          ikon: Icons.inventory_2_rounded,
          judul: 'Tidak ada tugas surat',
          isi: 'Akun Anda tidak memegang persuratan. Hubungi admin desa bila seharusnya punya akses.',
        ),
      );
    }
    for (final b in bagian) {
      _kunci.putIfAbsent(b.$1, GlobalKey<_DaftarSuratState>.new);
    }
    return DefaultTabController(
      length: bagian.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Persuratan'),
          bottom: TabBar(
            isScrollable: bagian.length > 2,
            tabAlignment: bagian.length > 2 ? TabAlignment.start : null,
            labelStyle: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w800),
            indicatorColor: Warna.zamrud,
            labelColor: Warna.zamrud,
            unselectedLabelColor: Warna.teksRedup,
            tabs: [for (final b in bagian) Tab(text: b.$2)],
          ),
        ),
        body: TabBarView(
          children: [for (final b in bagian) _DaftarSurat(key: _kunci[b.$1], bagian: b.$1)],
        ),
      ),
    );
  }
}

class _DaftarSurat extends StatefulWidget {
  const _DaftarSurat({super.key, required this.bagian});

  /// kadus | admin | register | arsip
  final String bagian;

  @override
  State<_DaftarSurat> createState() => _DaftarSuratState();
}

class _DaftarSuratState extends State<_DaftarSurat> with AutomaticKeepAliveClientMixin {
  final _daftar = GlobalKey<DaftarBerhalamanState<SuratStaf>>();
  late String? _tahap = switch (widget.bagian) {
    'kadus' => 'menunggu_kadus',
    'admin' => 'siap_tte',
    _ => null,
  };
  String _cari = '';
  Timer? _tunda;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _tunda?.cancel();
    super.dispose();
  }

  void segarkan() => _daftar.currentState?.segarkan();

  List<(String?, String)> get _filter => switch (widget.bagian) {
    'kadus' => const [('menunggu_kadus', 'Menunggu'), ('antrean_admin', 'Disetujui'), ('ditolak_kadus', 'Ditolak')],
    'admin' => const [
      ('siap_tte', 'Siap ke e-Surat'),
      ('dikirim_tte', 'Menunggu TTE'),
      ('antrean_admin', 'Antrean'),
      ('ber_tte', 'Ber-TTE'),
      (null, 'Semua'),
    ],
    _ => const [],
  };

  String get _jalur => switch (widget.bagian) {
    'kadus' => '/kadus/antrean',
    'admin' => '/admin/surat',
    'register' => '/kadus/register',
    _ => '/arsip',
  };

  Future<void> _buka(SuratStaf s) async {
    final Widget layar = widget.bagian == 'admin' ? LayarDetailAdmin(awal: s) : LayarDetailKadus(awal: s);
    if (widget.bagian == 'arsip') {
      await unduhLaluBuka(context, '/arsip/${s.id}/unduh', '${(s.nomor ?? 'surat-${s.id}').replaceAll('/', '-')}.pdf');
      return;
    }
    final r = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => layar));
    if (r == true || widget.bagian == 'admin') segarkan();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final api = context.read<Sesi>().api;
    final cariPengantar = widget.bagian == 'register' || widget.bagian == 'arsip';
    return DaftarBerhalaman<SuratStaf>(
      key: _daftar,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      jarak: 10,
      muat: (h) async => halamanDari(
        await api.get(
          _jalur,
          query: {'halaman': h, 'per_halaman': 20, 'tahap': ?_tahap, if (cariPengantar && _cari.isNotEmpty) 'nomor_pengantar': _cari},
        ),
        SuratStaf.dariJson,
      ),
      kepala: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_filter.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 4),
                children: [
                  for (final f in _filter)
                    PilPilihan(
                      label: f.$2,
                      aktif: _tahap == f.$1,
                      onTap: () {
                        setState(() => _tahap = f.$1);
                        segarkan();
                      },
                    ),
                ],
              ),
            ),
          if (cariPengantar)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Cari nomor pengantar…', prefixIcon: Icon(Icons.search_rounded)),
                onChanged: (s) {
                  _tunda?.cancel();
                  _tunda = Timer(const Duration(milliseconds: 500), () {
                    setState(() => _cari = s.trim());
                    segarkan();
                  });
                },
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
      kosong: Kosong(
        ikon: switch (widget.bagian) {
          'kadus' => Icons.how_to_reg_rounded,
          'arsip' => Icons.archive_rounded,
          'register' => Icons.receipt_long_rounded,
          _ => Icons.inbox_rounded,
        },
        judul: widget.bagian == 'kadus' && _tahap == 'menunggu_kadus' ? 'Antrean kosong 🎉' : 'Belum ada surat',
        isi: switch (widget.bagian) {
          'kadus' => 'Permohonan warga dusun Anda akan muncul di sini.',
          'arsip' => 'Surat ber-TTE warga dusun Anda akan tersimpan di sini.',
          'register' => 'Pengantar yang Anda setujui tercatat di sini.',
          _ => 'Tidak ada surat pada tahap ini.',
        },
      ),
      pembuat: (c, s, i) => Muncul(
        tunda: Duration(milliseconds: (i % 10) * 35),
        geser: 10,
        child: KartuSuratStaf(
          s: s,
          onTap: () => _buka(s),
          ekor: widget.bagian == 'arsip'
              ? const Icon(Icons.download_rounded, color: Warna.zamrud)
              : widget.bagian == 'register'
              ? Text(
                  s.tanggalPengantar == null ? '' : tanggalPendek(s.tanggalPengantar!),
                  style: const TextStyle(fontSize: 12, color: Warna.teksRedup),
                )
              : null,
        ),
      ),
    );
  }
}
