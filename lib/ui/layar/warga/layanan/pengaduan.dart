import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/layanan.dart';
import '../../../komponen/daftar_berhalaman.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/pilih_foto.dart';
import '../../../komponen/surat_komponen.dart';
import '../../info/galeri.dart';

Color warnaPengaduan(int status) => switch (status) {
  2 => Warna.langit,
  3 => Warna.zamrud,
  _ => Warna.oranye,
};

/// Riwayat pengaduan warga + tombol buat pengaduan.
class LayarPengaduan extends StatefulWidget {
  const LayarPengaduan({super.key});

  @override
  State<LayarPengaduan> createState() => _LayarPengaduanState();
}

class _LayarPengaduanState extends State<LayarPengaduan> {
  final _kunci = GlobalKey<DaftarBerhalamanState<Pengaduan>>();

  Future<void> _buat() async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LayarFormPengaduan()));
    if (ok == true) {
      _kunci.currentState?.segarkan();
      if (mounted) tampilkanPesan(context, 'Pengaduan terkirim. Desa akan menanggapi secepatnya.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaduan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _buat,
        backgroundColor: Warna.koral,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Buat pengaduan', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: DaftarBerhalaman<Pengaduan>(
        key: _kunci,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        muat: (h) async => halamanDari(await api.get('/warga/pengaduan', query: {'halaman': h, 'per_halaman': 20}), Pengaduan.dariJson),
        kepala: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFF7A59), Color(0xFFFFA36C)]),
              borderRadius: BorderRadius.circular(Ukuran.radius),
            ),
            child: const Row(
              children: [
                Icon(Icons.record_voice_over_rounded, color: Colors.white, size: 36),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Sampaikan keluhan atau usulan untuk desa. Setiap pengaduan dibaca dan ditanggapi perangkat desa.',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
        kosong: Kosong(
          ikon: Icons.campaign_rounded,
          judul: 'Belum ada pengaduan',
          isi: 'Ada jalan rusak, lampu mati, atau usulan kegiatan? Sampaikan di sini.',
          aksi: 'Buat pengaduan',
          onAksi: _buat,
        ),
        pembuat: (c, p, i) => Muncul(
          tunda: Duration(milliseconds: (i % 10) * 40),
          geser: 12,
          child: Kartu(
            padding: const EdgeInsets.all(14),
            onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => LayarDetailPengaduan(awal: p))),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: warnaPengaduan(p.status).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.campaign_rounded, color: warnaPengaduan(p.status)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _Cip(label: p.label, warna: warnaPengaduan(p.status)),
                          const SizedBox(width: 8),
                          if (p.jumlahTanggapan > 0) ...[
                            const Icon(Icons.forum_rounded, size: 14, color: Warna.zamrud),
                            const SizedBox(width: 3),
                            Text('${p.jumlahTanggapan}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Warna.zamrud)),
                            const SizedBox(width: 8),
                          ],
                          if (p.dibuat != null)
                            Flexible(
                              child: Text(waktuRelatif(p.dibuat!), overflow: TextOverflow.ellipsis, style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Warna.teksRedup),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cip extends StatelessWidget {
  const _Cip({required this.label, required this.warna});

  final String label;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: warna.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
    child: Text(label, style: TextStyle(color: warna, fontWeight: FontWeight.w800, fontSize: 11.5)),
  );
}

/// Formulir pengaduan: judul, isi, foto opsional, kontak.
class LayarFormPengaduan extends StatefulWidget {
  const LayarFormPengaduan({super.key});

  @override
  State<LayarFormPengaduan> createState() => _LayarFormPengaduanState();
}

class _LayarFormPengaduanState extends State<LayarFormPengaduan> {
  final _form = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  final _telepon = TextEditingController();
  FotoPilihan? _foto;
  bool _kirim = false;
  Map<String, String> _galatIsian = const {};

  @override
  void initState() {
    super.initState();
    context.read<Sesi>().penyimpanan.baca('no_hp').then((v) {
      if (mounted && v != null && _telepon.text.isEmpty) _telepon.text = v;
    });
  }

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    _telepon.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    final f = await pilihFoto(context);
    if (f.isEmpty) return;
    if (f.first.bita.length > 1024 * 1024 * 4) {
      if (mounted) tampilkanPesan(context, 'Foto terlalu besar. Pilih foto lain.');
      return;
    }
    setState(() => _foto = f.first);
  }

  Future<void> _simpan() async {
    setState(() => _galatIsian = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _kirim = true);
    try {
      await context.read<Sesi>().api.kirimBerkas(
        '/warga/pengaduan',
        FormData.fromMap({
          'judul': _judul.text.trim(),
          'isi': _isi.text.trim(),
          if (_telepon.text.trim().isNotEmpty) 'telepon': _telepon.text.trim(),
          if (_foto != null) 'foto': _foto!.keMultipart(),
        }),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _galatIsian = {for (final e in e.errors.entries) if (e.value.isNotEmpty) e.key: e.value.first});
      _form.currentState!.validate();
      tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat pengaduan')),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          TextFormField(
            controller: _judul,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Judul *', hintText: 'Contoh: Lampu jalan mati di Banjar Kaja'),
            validator: (v) => _galatIsian['judul'] ?? ((v ?? '').trim().length < 5 ? 'Judul minimal 5 huruf.' : null),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _isi,
            minLines: 5,
            maxLines: 10,
            maxLength: 5000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Isi pengaduan *', hintText: 'Ceritakan apa, di mana, dan sejak kapan.', alignLabelWithHint: true),
            validator: (v) => _galatIsian['isi'] ?? ((v ?? '').trim().length < 10 ? 'Isi minimal 10 huruf.' : null),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _telepon,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Nomor HP (untuk dihubungi)', prefixIcon: Icon(Icons.phone_rounded)),
            validator: (_) => _galatIsian['telepon'],
          ),
          const SizedBox(height: 18),
          const Text('Foto pendukung (opsional)', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              if (_foto != null)
                KotakFoto(bita: _foto!.bita, ukuran: 110, onHapus: () => setState(() => _foto = null))
              else
                TambahFoto(onTap: _ambilFoto, ukuran: 110, label: 'Tambah foto'),
            ],
          ),
          if (_galatIsian['foto'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_galatIsian['foto']!, style: const TextStyle(color: Warna.koral, fontSize: 12.5)),
            ),
          const SizedBox(height: 28),
          TombolUtama(label: 'Kirim pengaduan', ikon: Icons.send_rounded, memuat: _kirim, onPressed: _kirim ? null : _simpan),
        ],
      ),
    ),
  );
}

/// Rincian pengaduan dan tanggapan desa (gaya percakapan).
class LayarDetailPengaduan extends StatefulWidget {
  const LayarDetailPengaduan({super.key, required this.awal});

  final Pengaduan awal;

  @override
  State<LayarDetailPengaduan> createState() => _LayarDetailPengaduanState();
}

class _LayarDetailPengaduanState extends State<LayarDetailPengaduan> {
  late Pengaduan _p = widget.awal;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await context.read<Sesi>().api.get('/warga/pengaduan/${widget.awal.id}');
      if (mounted) setState(() => _p = Pengaduan.dariJson((d as Map).cast<String, dynamic>()));
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      appBar: AppBar(title: const Text('Rincian pengaduan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(
            children: [
              _Cip(label: p.label, warna: warnaPengaduan(p.status)),
              const SizedBox(width: 8),
              if (p.dibuat != null) Text(tanggalPanjang(p.dibuat!), style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 10),
          Text(p.judul, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _Gelembung(nama: 'Anda', isi: p.isi ?? '…', waktu: p.dibuat, saya: true),
          if (p.foto != null)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GestureDetector(
                  onTap: () => bukaPenampil(context, [p.foto!], 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(width: 200, height: 150, child: GambarJaringan(url: p.foto)),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          if (_memuat) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: Warna.zamrud))),
          if (_galat != null) GagalMuat(pesan: _galat!, onUlang: _muat),
          for (final t in p.tanggapan)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _Gelembung(nama: t.nama ?? 'Perangkat desa', isi: t.isi ?? '', waktu: t.waktu, saya: false),
            ),
          if (!_memuat && _galat == null && p.tanggapan.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, color: Warna.oranye, size: 18),
                  SizedBox(width: 8),
                  Expanded(child: Text('Belum ada tanggapan. Desa akan membalas di sini.', style: TextStyle(color: Warna.teksRedup))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Gelembung extends StatelessWidget {
  const _Gelembung({required this.nama, required this.isi, this.waktu, required this.saya});

  final String nama, isi;
  final DateTime? waktu;
  final bool saya;

  @override
  Widget build(BuildContext context) => Align(
    alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: saya ? Warna.zamrud : Colors.white,
          boxShadow: saya ? null : bayanganLembut(),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(saya ? 18 : 4),
            bottomRight: Radius.circular(saya ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nama, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: saya ? Warna.emasMuda : Warna.zamrud)),
            const SizedBox(height: 3),
            Text(isi, style: TextStyle(color: saya ? Colors.white : Warna.teks, height: 1.45)),
            if (waktu != null) ...[
              const SizedBox(height: 4),
              Text(waktuRelatif(waktu!), style: TextStyle(fontSize: 11, color: saya ? Colors.white70 : Warna.teksRedup)),
            ],
          ],
        ),
      ),
    ),
  );
}
