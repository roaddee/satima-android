import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/format.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/layanan.dart';
import '../../../../models/ringkas.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/pilih_foto.dart';
import '../../../komponen/surat_komponen.dart';

/// Lapak saya: daftar sebagai pelapak, kelola produk sendiri.
class LayarLapakSaya extends StatefulWidget {
  const LayarLapakSaya({super.key});

  @override
  State<LayarLapakSaya> createState() => _LayarLapakSayaState();
}

class _LayarLapakSayaState extends State<LayarLapakSaya> {
  LapakSaya? _lapak;
  List<ProdukSaya>? _produk;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    final api = context.read<Sesi>().api;
    try {
      final l = LapakSaya.dariJson((await api.get('/warga/lapak') as Map).cast<String, dynamic>());
      List<ProdukSaya>? p;
      if (l.aktif) p = daftarDari(await api.get('/warga/lapak/produk', query: {'per_halaman': 100})).map(ProdukSaya.dariJson).toList();
      if (mounted) {
        setState(() {
          _lapak = l;
          _produk = p;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _formProduk([ProdukSaya? ubah]) async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LayarFormProduk(lapak: _lapak!, ubah: ubah)));
    if (ok == true) {
      if (mounted) tampilkanPesan(context, 'Produk tersimpan dan menunggu verifikasi desa.');
      _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _lapak;
    final bisaTambah = l != null && l.aktif && l.sisaHariIni > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Lapak saya')),
      floatingActionButton: bisaTambah
          ? FloatingActionButton.extended(
              onPressed: () => _formProduk(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah produk', style: TextStyle(fontWeight: FontWeight.w800)),
            )
          : null,
      body: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          children: [
            if (l == null)
              Padding(
                padding: const EdgeInsets.only(top: 100),
                child: Center(child: _galat != null ? GagalMuat(pesan: _galat!, onUlang: _muat) : const CircularProgressIndicator(color: Warna.zamrud)),
              )
            else if (!l.terdaftar)
              _Daftar(onSelesai: _muat)
            else if (!l.aktif)
              const Kosong(
                ikon: Icons.hourglass_top_rounded,
                judul: 'Menunggu verifikasi',
                isi: 'Pendaftaran lapak Anda sedang diperiksa desa. Setelah disetujui, Anda bisa menambah produk.',
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF9F43), Color(0xFFFFC26B)]),
                  borderRadius: BorderRadius.circular(Ukuran.radius),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.storefront_rounded, color: Colors.white, size: 40),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${l.jumlahProduk} produk', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(
                            'Bisa menambah ${l.sisaHariIni} dari ${l.batasPerHari} produk hari ini · WA ${l.telepon ?? '-'}',
                            style: const TextStyle(color: Colors.white, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if ((_produk ?? const []).isEmpty)
                Kosong(
                  ikon: Icons.add_business_rounded,
                  judul: 'Belum ada produk',
                  isi: 'Tampilkan hasil usaha Anda agar dilihat warga desa.',
                  aksi: bisaTambah ? 'Tambah produk' : null,
                  onAksi: () => _formProduk(),
                )
              else
                for (final p in _produk!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Kartu(
                      padding: const EdgeInsets.all(10),
                      onTap: () => _formProduk(p),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(width: 72, height: 72, child: GambarJaringan(url: p.foto.firstOrNull?.url, ikon: Icons.shopping_bag_rounded)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text(rupiah(p.hargaAkhir ?? p.harga), style: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (p.aktif ? Warna.zamrud : Warna.oranye).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    p.aktif ? 'Tayang' : 'Menunggu verifikasi',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.aktif ? Warna.zamrud : Warna.oranye),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.edit_rounded, color: Warna.teksRedup, size: 20),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Daftar extends StatefulWidget {
  const _Daftar({required this.onSelesai});

  final VoidCallback onSelesai;

  @override
  State<_Daftar> createState() => _DaftarState();
}

class _DaftarState extends State<_Daftar> {
  final _telepon = TextEditingController();
  bool _kirim = false;
  String? _galat;

  @override
  void dispose() {
    _telepon.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_telepon.text.trim().length < 8) {
      setState(() => _galat = 'Masukkan nomor WhatsApp yang aktif.');
      return;
    }
    setState(() {
      _kirim = true;
      _galat = null;
    });
    try {
      await context.read<Sesi>().api.post('/warga/lapak', data: {'telepon': _telepon.text.trim()});
      widget.onSelesai();
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.galatIsian('telepon') ?? e.pesan);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 12),
      Container(
        height: 150,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFF9F43), Color(0xFFFFC26B)]),
          borderRadius: BorderRadius.circular(Ukuran.radius),
        ),
        child: const Center(child: Icon(Icons.storefront_rounded, size: 80, color: Colors.white)),
      ),
      const SizedBox(height: 20),
      Text('Buka lapak di aplikasi desa', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 6),
      const Text(
        'Gratis! Jual hasil usaha, kerajinan, atau hasil kebun Anda ke warga desa. Pembeli menghubungi Anda langsung lewat WhatsApp.',
        style: TextStyle(color: Warna.teksRedup, height: 1.45),
      ),
      const SizedBox(height: 18),
      TextField(
        controller: _telepon,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(labelText: 'Nomor WhatsApp *', prefixIcon: const Icon(Icons.chat_rounded), errorText: _galat),
      ),
      const SizedBox(height: 18),
      TombolUtama(label: 'Daftar sebagai pelapak', ikon: Icons.how_to_reg_rounded, memuat: _kirim, onPressed: _kirim ? null : _simpan),
    ],
  );
}

/// Tambah / ubah produk lapak.
class LayarFormProduk extends StatefulWidget {
  const LayarFormProduk({super.key, required this.lapak, this.ubah});

  final LapakSaya lapak;
  final ProdukSaya? ubah;

  @override
  State<LayarFormProduk> createState() => _LayarFormProdukState();
}

class _LayarFormProdukState extends State<LayarFormProduk> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.ubah?.nama);
  late final _harga = TextEditingController(text: widget.ubah?.harga?.round().toString());
  late final _satuan = TextEditingController(text: widget.ubah?.satuan);
  late final _potongan = TextEditingController(text: widget.ubah?.potongan?.toString());
  late final _deskripsi = TextEditingController(text: widget.ubah?.deskripsi);
  late int? _kategori = widget.ubah?.kategoriId;
  late int _tipe = widget.ubah?.tipePotongan ?? 1;
  late final List<({String nama, String? url})> _fotoLama = [...?widget.ubah?.foto];
  final List<FotoPilihan> _fotoBaru = [];
  bool _kirim = false;
  Map<String, String> _galatIsian = const {};

  @override
  void dispose() {
    for (final c in [_nama, _harga, _satuan, _potongan, _deskripsi]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _sisaFoto => widget.lapak.maksFoto - _fotoLama.length - _fotoBaru.length;

  Future<void> _tambahFoto() async {
    final f = await pilihFoto(context, banyak: true, maks: _sisaFoto);
    if (f.isNotEmpty) setState(() => _fotoBaru.addAll(f.take(_sisaFoto)));
  }

  Future<void> _simpan() async {
    setState(() => _galatIsian = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _kirim = true);
    final potongan = int.tryParse(_potongan.text.trim()) ?? 0;
    final data = FormData.fromMap({
      'nama': _nama.text.trim(),
      'id_produk_kategori': '$_kategori',
      'harga': _harga.text.trim(),
      'satuan': _satuan.text.trim(),
      if (potongan > 0) ...{'tipe_potongan': '$_tipe', 'potongan': '$potongan'},
      'deskripsi': _deskripsi.text.trim(),
      if (widget.ubah != null) 'foto_lama': _fotoLama.isEmpty ? [''] : [for (final f in _fotoLama) f.nama],
      'foto': [for (final f in _fotoBaru) f.keMultipart()],
    }, ListFormat.multiCompatible);
    try {
      await context.read<Sesi>().api.kirimBerkas(widget.ubah == null ? '/warga/lapak/produk' : '/warga/lapak/produk/${widget.ubah!.id}', data);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _galatIsian = {for (final g in e.errors.entries) if (g.value.isNotEmpty) g.key.split('.').first: g.value.first});
      _form.currentState!.validate();
      tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  String? _wajib(String kunci, String? v, String label) => _galatIsian[kunci] ?? ((v ?? '').trim().isEmpty ? '$label wajib diisi.' : null);

  @override
  Widget build(BuildContext context) {
    final l = widget.lapak;
    return Scaffold(
      appBar: AppBar(title: Text(widget.ubah == null ? 'Tambah produk' : 'Ubah produk')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text('Foto produk (maks. ${l.maksFoto})', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final f in _fotoLama) KotakFoto(url: f.url, onHapus: () => setState(() => _fotoLama.remove(f))),
                for (final f in _fotoBaru) KotakFoto(bita: f.bita, onHapus: () => setState(() => _fotoBaru.remove(f))),
                if (_sisaFoto > 0) TambahFoto(onTap: _tambahFoto),
              ],
            ),
            if (_galatIsian['foto'] != null)
              Padding(padding: const EdgeInsets.only(top: 6), child: Text(_galatIsian['foto']!, style: const TextStyle(color: Warna.koral, fontSize: 12.5))),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama produk *'),
              validator: (v) => _wajib('nama', v, 'Nama produk'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: l.kategori.any((k) => k.id == _kategori) ? _kategori : null,
              decoration: const InputDecoration(labelText: 'Kategori *'),
              items: [for (final k in l.kategori) DropdownMenuItem(value: k.id, child: Text(k.nama))],
              onChanged: (v) => setState(() => _kategori = v),
              validator: (v) => _galatIsian['id_produk_kategori'] ?? (v == null ? 'Pilih kategori.' : null),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _harga,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Harga *', prefixText: 'Rp '),
                    validator: (v) => _wajib('harga', v, 'Harga'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Autocomplete<String>(
                    initialValue: TextEditingValue(text: _satuan.text),
                    optionsBuilder: (v) => l.satuan.where((s) => s.toLowerCase().contains(v.text.toLowerCase())),
                    onSelected: (s) => _satuan.text = s,
                    fieldViewBuilder: (c, ctl, fokus, _) => TextFormField(
                      controller: ctl,
                      focusNode: fokus,
                      onChanged: (s) => _satuan.text = s,
                      decoration: const InputDecoration(labelText: 'Satuan *', hintText: 'pcs, kg'),
                      validator: (v) => _wajib('satuan', v, 'Satuan'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<int>(
                  segments: const [ButtonSegment(value: 1, label: Text('%')), ButtonSegment(value: 2, label: Text('Rp'))],
                  selected: {_tipe},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _tipe = s.first),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _potongan,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Potongan (opsional)'),
                    validator: (v) {
                      if (_galatIsian['potongan'] != null) return _galatIsian['potongan'];
                      final n = int.tryParse(v ?? '') ?? 0;
                      return _tipe == 1 && n > 100 ? 'Maksimal 100%.' : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deskripsi,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Deskripsi', alignLabelWithHint: true),
            ),
            const SizedBox(height: 10),
            const Text('Setiap perubahan akan diperiksa desa sebelum tayang.', style: TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
            const SizedBox(height: 20),
            TombolUtama(label: 'Simpan produk', ikon: Icons.check_rounded, memuat: _kirim, onPressed: _kirim ? null : _simpan),
          ],
        ),
      ),
    );
  }
}
