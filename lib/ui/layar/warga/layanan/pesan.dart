import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/layanan.dart';
import '../../../komponen/daftar_berhalaman.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';

/// Kotak pesan Layanan Mandiri: masuk & terkirim, tulis pesan ke desa.
class LayarPesan extends StatefulWidget {
  const LayarPesan({super.key});

  @override
  State<LayarPesan> createState() => _LayarPesanState();
}

class _LayarPesanState extends State<LayarPesan> {
  final _kunciMasuk = GlobalKey<DaftarBerhalamanState<Pesan>>();
  final _kunciKeluar = GlobalKey<DaftarBerhalamanState<Pesan>>();

  Future<void> _tulis() async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LayarTulisPesan()));
    if (ok == true) {
      _kunciKeluar.currentState?.segarkan();
      if (mounted) tampilkanPesan(context, 'Pesan terkirim ke kantor desa.');
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Pesan'),
        bottom: const TabBar(
          labelStyle: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w800),
          indicatorColor: Warna.zamrud,
          labelColor: Warna.zamrud,
          unselectedLabelColor: Warna.teksRedup,
          tabs: [Tab(text: 'Kotak masuk'), Tab(text: 'Terkirim')],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tulis,
        icon: const Icon(Icons.edit_rounded),
        label: const Text('Tulis pesan', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: TabBarView(
        children: [
          _Daftar(kunci: _kunciMasuk, kotak: 'masuk'),
          _Daftar(kunci: _kunciKeluar, kotak: 'keluar'),
        ],
      ),
    ),
  );
}

class _Daftar extends StatelessWidget {
  const _Daftar({required this.kunci, required this.kotak});

  final GlobalKey<DaftarBerhalamanState<Pesan>> kunci;
  final String kotak;

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    final masuk = kotak == 'masuk';
    return DaftarBerhalaman<Pesan>(
      key: kunci,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      jarak: 10,
      muat: (h) async => halamanDari(await api.get('/warga/pesan', query: {'kotak': kotak, 'halaman': h, 'per_halaman': 20}), Pesan.dariJson),
      kosong: Kosong(
        ikon: masuk ? Icons.mark_email_unread_rounded : Icons.outbox_rounded,
        judul: masuk ? 'Belum ada pesan' : 'Belum ada pesan terkirim',
        isi: masuk ? 'Pesan dari kantor desa akan tampil di sini.' : 'Tanyakan apa saja ke kantor desa lewat tombol Tulis pesan.',
      ),
      pembuat: (c, m, i) => Muncul(
        tunda: Duration(milliseconds: (i % 10) * 35),
        geser: 10,
        child: _KartuPesan(m: m),
      ),
    );
  }
}

class _KartuPesan extends StatefulWidget {
  const _KartuPesan({required this.m});

  final Pesan m;

  @override
  State<_KartuPesan> createState() => _KartuPesanState();
}

class _KartuPesanState extends State<_KartuPesan> {
  late bool _dibaca = widget.m.dibaca;

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    final baru = !_dibaca && m.kotak == 'masuk';
    return Kartu(
      padding: const EdgeInsets.all(14),
      warna: baru ? const Color(0xFFF0FBF6) : null,
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LayarBacaPesan(awal: m)));
        if (mounted) setState(() => _dibaca = true);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarInisial(inisial: m.kotak == 'masuk' ? 'DS' : 'SY', ukuran: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        m.kotak == 'masuk' ? (m.pengirim ?? 'Kantor desa') : 'Untuk kantor desa',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: baru ? FontWeight.w800 : FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    if (m.waktu != null) Text(waktuRelatif(m.waktu!), style: const TextStyle(color: Warna.teksRedup, fontSize: 11.5)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(m.subjek, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: baru ? FontWeight.w800 : FontWeight.w700, fontSize: 14.5)),
                if (m.cuplikan != null)
                  Text(m.cuplikan!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
              ],
            ),
          ),
          if (baru)
            Container(
              margin: const EdgeInsets.only(left: 8, top: 4),
              width: 10,
              height: 10,
              decoration: const BoxDecoration(color: Warna.koral, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}

class LayarBacaPesan extends StatefulWidget {
  const LayarBacaPesan({super.key, required this.awal});

  final Pesan awal;

  @override
  State<LayarBacaPesan> createState() => _LayarBacaPesanState();
}

class _LayarBacaPesanState extends State<LayarBacaPesan> {
  late Pesan _m = widget.awal;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/warga/pesan/${widget.awal.id}');
      if (mounted) setState(() => _m = Pesan.dariJson((d as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _m;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesan'),
        actions: [
          if (m.kotak == 'masuk')
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(builder: (_) => LayarTulisPesan(subjek: m.subjek.startsWith('Balas:') ? m.subjek : 'Balas: ${m.subjek}')),
              ),
              icon: const Icon(Icons.reply_rounded),
              label: const Text('Balas'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(m.subjek, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(
            children: [
              AvatarInisial(inisial: m.kotak == 'masuk' ? 'DS' : 'SY', ukuran: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.kotak == 'masuk' ? (m.pengirim ?? 'Kantor desa') : 'Anda → kantor desa', style: const TextStyle(fontWeight: FontWeight.w800)),
                    if (m.waktu != null) Text(tanggalPanjang(m.waktu!), style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 32, color: Warna.garis),
          if (m.isi != null)
            SelectableText(m.isi!, style: const TextStyle(height: 1.6, fontSize: 15))
          else if (_galat != null)
            GagalMuat(pesan: _galat!, onUlang: _muat)
          else
            const Center(child: CircularProgressIndicator(color: Warna.zamrud)),
        ],
      ),
    );
  }
}

class LayarTulisPesan extends StatefulWidget {
  const LayarTulisPesan({super.key, this.subjek});

  final String? subjek;

  @override
  State<LayarTulisPesan> createState() => _LayarTulisPesanState();
}

class _LayarTulisPesanState extends State<LayarTulisPesan> {
  late final _subjek = TextEditingController(text: widget.subjek);
  final _isi = TextEditingController();
  bool _kirim = false;
  String? _galat;

  @override
  void dispose() {
    _subjek.dispose();
    _isi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_subjek.text.trim().isEmpty || _isi.text.trim().isEmpty) {
      setState(() => _galat = 'Isi subjek dan pesan terlebih dahulu.');
      return;
    }
    setState(() {
      _kirim = true;
      _galat = null;
    });
    try {
      await context.read<Sesi>().api.post('/warga/pesan', data: {'subjek': _subjek.text.trim(), 'pesan': _isi.text.trim()});
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tulis pesan')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(16)),
          child: const Row(
            children: [
              Icon(Icons.support_agent_rounded, color: Warna.zamrud),
              SizedBox(width: 10),
              Expanded(child: Text('Pesan diterima operator kantor desa. Balasan akan masuk ke Kotak masuk.', style: TextStyle(fontSize: 13))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _subjek,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Subjek'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _isi,
          minLines: 6,
          maxLines: 12,
          maxLength: 5000,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Pesan', alignLabelWithHint: true),
        ),
        if (_galat != null) PanelPesan(pesan: _galat!),
        const SizedBox(height: 20),
        TombolUtama(label: 'Kirim', ikon: Icons.send_rounded, memuat: _kirim, onPressed: _kirim ? null : _simpan),
      ],
    ),
  );
}
