import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/ringkas.dart';
import '../../../../models/surat.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import '../dokumen/unggah_dokumen.dart';
import 'sukses.dart';

String _dd(int n) => n.toString().padLeft(2, '0');

/// "dd-mm-yyyy" seperti isian tanggal Layanan Mandiri web.
String tanggalIsian(DateTime t) => '${_dd(t.day)}-${_dd(t.month)}-${t.year}';

DateTime? bacaTanggalIsian(String s) {
  final m = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})').firstMatch(s.trim());
  if (m == null) return null;
  return DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
}

/// Formulir permohonan surat tiga langkah: Isian, Syarat, Kirim. Dengan [perbaiki] = perbaiki permohonan yang
/// perlu dilengkapi lalu ajukan ulang (PUT).
class LayarFormPermohonan extends StatefulWidget {
  const LayarFormPermohonan({super.key, required this.format, this.perbaiki});

  final FormatSurat format;
  final PermohonanDetail? perbaiki;

  @override
  State<LayarFormPermohonan> createState() => _LayarFormPermohonanState();
}

class _LayarFormPermohonanState extends State<LayarFormPermohonan> {
  final _halaman = PageController();
  final _formIsian = GlobalKey<FormState>();
  final _formKirim = GlobalKey<FormState>();
  final Map<String, TextEditingController> _isian = {};
  final Map<int, int> _syarat = {};
  late final _hp = TextEditingController();
  late final _keterangan = TextEditingController(text: widget.perbaiki?.keterangan ?? '');
  List<Dokumen>? _dokumen;
  int _ke = 0;
  bool _memuat = false;
  String? _galat;
  Map<String, List<String>> _galatIsian = const {};

  FormatSurat get f => widget.format;
  bool get _adaIsian => f.isian.isNotEmpty;
  bool get _adaSyarat => f.syarat.isNotEmpty;

  /// Langkah yang tampil: isian? syarat? kirim.
  List<String> get _langkah => [if (_adaIsian) 'Isian', if (_adaSyarat) 'Syarat', 'Kirim'];

  @override
  void initState() {
    super.initState();
    for (final i in f.isian) {
      _isian[i.kunci] = TextEditingController(text: widget.perbaiki?.isian[i.kunci] ?? '');
    }
    for (final s in widget.perbaiki?.syarat ?? const <SyaratTersimpan>[]) {
      _syarat[s.id] = s.dokumenId ?? -1;
    }
    context.read<Sesi>().penyimpanan.baca('no_hp').then((v) {
      if (v != null && _hp.text.isEmpty && mounted) _hp.text = v;
    });
    if (_adaSyarat) _muatDokumen();
  }

  @override
  void dispose() {
    _halaman.dispose();
    for (final c in _isian.values) {
      c.dispose();
    }
    _hp.dispose();
    _keterangan.dispose();
    super.dispose();
  }

  Future<void> _muatDokumen() async {
    try {
      final d = await context.read<Sesi>().api.get('/warga/dokumen');
      if (mounted) setState(() => _dokumen = daftarDari(d).map(Dokumen.dariJson).toList());
    } on ApiException {
      if (mounted) setState(() => _dokumen = const []);
    }
  }

  void _ke_(int i) {
    FocusScope.of(context).unfocus();
    setState(() => _ke = i);
    _halaman.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  void _lanjut() {
    final nama = _langkah[_ke];
    if (nama == 'Isian' && !_formIsian.currentState!.validate()) return;
    if (nama == 'Kirim') {
      _kirim();
      return;
    }
    _ke_(_ke + 1);
  }

  Future<void> _kirim() async {
    if (!_formKirim.currentState!.validate()) return;
    setState(() {
      _memuat = true;
      _galat = null;
      _galatIsian = const {};
    });
    final sesi = context.read<Sesi>();
    final data = {
      'isian': {for (final e in _isian.entries) e.key: e.value.text.trim()},
      'keterangan': _keterangan.text.trim(),
      'no_hp_aktif': _hp.text.trim(),
      'syarat': {for (final s in f.syarat) '${s.id}': _syarat[s.id] ?? -1},
    };
    try {
      await sesi.penyimpanan.tulis('no_hp', _hp.text.trim());
      final r = widget.perbaiki == null
          ? await sesi.api.post('/warga/permohonan', data: {'format_surat_id': f.id, ...data})
          : await sesi.api.put('/warga/permohonan/${widget.perbaiki!.id}', data: data);
      final p = PermohonanRingkas.dariJson((r as Map).cast<String, dynamic>());
      if (!mounted) return;
      await Navigator.of(context).push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => LayarSukses(permohonan: p, perbaikan: widget.perbaiki != null),
          transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.pesan;
        _galatIsian = e.errors;
        _memuat = false;
      });
      // Bawa warga ke langkah yang bermasalah.
      if (e.errors.keys.any((k) => _isian.containsKey(k)) && _adaIsian) {
        _ke_(_langkah.indexOf('Isian'));
        WidgetsBinding.instance.addPostFrameCallback((_) => _formIsian.currentState?.validate());
      } else if (e.errors.keys.any((k) => k.startsWith('syarat')) && _adaSyarat) {
        _ke_(_langkah.indexOf('Syarat'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final akhir = _ke == _langkah.length - 1;
    return PopScope(
      canPop: _ke == 0,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) _ke_(_ke - 1);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.perbaiki == null ? 'Ajukan surat' : 'Perbaiki permohonan')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  IkonSurat(nama: f.nama, tte: f.jalurTte, ukuran: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(f.nama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  ),
                ],
              ),
            ),
            _Langkah(langkah: _langkah, ke: _ke),
            Expanded(
              child: PageView(
                controller: _halaman,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  if (_adaIsian) _TetapHidup(child: _halamanIsian()),
                  if (_adaSyarat) _TetapHidup(child: _halamanSyarat()),
                  _TetapHidup(child: _halamanKirim()),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: BoxDecoration(color: Colors.white, boxShadow: bayanganLembut()),
                child: Row(
                  children: [
                    if (_ke > 0) ...[
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: OutlinedButton(
                          onPressed: _memuat ? null : () => _ke_(_ke - 1),
                          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                          child: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: TombolUtama(
                        label: akhir ? (widget.perbaiki == null ? 'Kirim permohonan' : 'Ajukan ulang') : 'Lanjut',
                        ikon: akhir ? Icons.send_rounded : Icons.arrow_forward_rounded,
                        memuat: _memuat,
                        onPressed: _lanjut,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ Isian

  Widget _halamanIsian() => Form(
    key: _formIsian,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const _Petunjuk('Isi data berikut sesuai keperluan surat. Tanda * wajib diisi.'),
        const SizedBox(height: 14),
        for (final i in f.isian) Padding(padding: const EdgeInsets.only(bottom: 14), child: _bidang(i)),
      ],
    ),
  );

  Widget _bidang(IsianForm i) {
    final c = _isian[i.kunci]!;
    final label = i.wajib ? '${i.label} *' : i.label;
    String? cek(String? v) {
      final s = (v ?? '').trim();
      final server = _galatIsian[i.kunci]?.first;
      if (server != null && s == (widget.perbaiki?.isian[i.kunci] ?? s)) return server;
      if (i.wajib && s.isEmpty) return '${i.label} wajib diisi.';
      if (s.isNotEmpty && i.tipe == 'email' && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
        return 'Alamat email tidak valid.';
      }
      return null;
    }

    if (i.adaPilihan) {
      final nilai = i.pilihan!.contains(c.text) ? c.text : null;
      return DropdownButtonFormField<String>(
        initialValue: nilai,
        isExpanded: true,
        items: [
          for (final p in i.pilihan!)
            DropdownMenuItem(
              value: p,
              child: Text(p, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => c.text = v ?? '',
        validator: (_) => cek(c.text),
        decoration: InputDecoration(
          labelText: label,
          helperText: i.deskripsi,
          prefixIcon: const Icon(Icons.list_rounded),
        ),
      );
    }

    if (i.tanggal || i.tipe == 'time' || i.tipe == 'datetime') {
      return TextFormField(
        controller: c,
        readOnly: true,
        validator: cek,
        onTap: () => _pilihWaktu(i, c),
        decoration: InputDecoration(
          labelText: label,
          helperText: i.deskripsi,
          prefixIcon: Icon(i.tipe == 'time' ? Icons.schedule_rounded : Icons.calendar_month_rounded),
          suffixIcon: const Icon(Icons.expand_more_rounded),
        ),
      );
    }

    final (keyboard, formatter, ikon) = switch (i.tipe) {
      'number' => (TextInputType.number, [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))], Icons.pin_rounded),
      'email' => (TextInputType.emailAddress, null, Icons.alternate_email_rounded),
      'url' => (TextInputType.url, null, Icons.link_rounded),
      'textarea' => (TextInputType.multiline, null, Icons.notes_rounded),
      _ => (TextInputType.text, null, Icons.edit_rounded),
    };
    return TextFormField(
      controller: c,
      keyboardType: keyboard,
      inputFormatters: formatter,
      minLines: i.tipe == 'textarea' ? 3 : 1,
      maxLines: i.tipe == 'textarea' ? 6 : 1,
      maxLength: 1000,
      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
      textCapitalization: i.tipe == 'text' || i.tipe == 'textarea'
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      validator: cek,
      decoration: InputDecoration(
        labelText: label,
        helperText: i.deskripsi,
        helperMaxLines: 3,
        alignLabelWithHint: i.tipe == 'textarea',
        prefixIcon: i.tipe == 'textarea' ? null : Icon(ikon),
      ),
    );
  }

  Future<void> _pilihWaktu(IsianForm i, TextEditingController c) async {
    FocusScope.of(context).unfocus();
    if (i.tipe == 'time') {
      final awal = RegExp(r'^(\d{1,2})[:.](\d{2})').firstMatch(c.text);
      final t = await showTimePicker(
        context: context,
        initialTime: awal == null ? TimeOfDay.now() : TimeOfDay(hour: int.parse(awal[1]!), minute: int.parse(awal[2]!)),
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
      );
      if (t != null) setState(() => c.text = '${_dd(t.hour)}:${_dd(t.minute)}');
      return;
    }
    final sekarang = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: bacaTanggalIsian(c.text) ?? sekarang,
      firstDate: DateTime(1900),
      lastDate: DateTime(sekarang.year + 10),
      helpText: i.tipe == 'hari' ? 'Pilih hari' : 'Pilih tanggal',
    );
    if (d == null) return;
    var nilai = tanggalIsian(d);
    if (i.tipe == 'datetime' && mounted) {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
      if (t != null) nilai = '$nilai ${_dd(t.hour)}:${_dd(t.minute)}';
    }
    setState(() => c.text = nilai);
  }

  // ------------------------------------------------------------------ Syarat

  Widget _halamanSyarat() {
    final semua = _dokumen;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const _Petunjuk(
          'Pilih dokumen untuk setiap syarat. Belum punya? Unggah fotonya sekarang, '
          'atau pilih "Bawa ke kantor desa".',
        ),
        const SizedBox(height: 14),
        if (semua == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
          )
        else
          for (final s in f.syarat)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _KartuSyarat(
                syarat: s,
                dokumen: semua.where((d) => d.syaratId == s.id).toList(),
                pilihan: _syarat[s.id] ?? -1,
                galat: _galatIsian['syarat.${s.id}']?.first,
                onPilih: (id) => setState(() => _syarat[s.id] = id),
                onUnggah: () async {
                  final baru = await tampilkanUnggahDokumen(context, syarat: s);
                  if (baru != null && mounted) {
                    setState(() {
                      _dokumen = [...?_dokumen, baru];
                      _syarat[s.id] = baru.id;
                    });
                  }
                },
              ),
            ),
      ],
    );
  }

  // ------------------------------------------------------------------ Kirim

  Widget _halamanKirim() {
    final terisi = f.isian.where((i) => _isian[i.kunci]!.text.trim().isNotEmpty).toList();
    return Form(
      key: _formKirim,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          TextFormField(
            controller: _hp,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
              LengthLimitingTextInputFormatter(20),
            ],
            validator: (v) =>
                (v ?? '').trim().length < 8 ? 'Isi nomor HP/WA aktif agar desa bisa menghubungi Anda.' : null,
            decoration: InputDecoration(
              labelText: 'Nomor HP / WhatsApp aktif *',
              prefixIcon: const Icon(Icons.phone_android_rounded),
              errorText: _galatIsian['no_hp_aktif']?.first,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _keterangan,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Catatan untuk desa (opsional)',
              alignLabelWithHint: true,
              hintText: 'Misalnya: mohon dipercepat untuk keperluan bank',
            ),
          ),
          const SizedBox(height: 6),
          Kartu(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RINGKASAN',
                  style: TextStyle(
                    color: Warna.teksRedup,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                for (final i in terisi) _BarisRingkas(i.label, _isian[i.kunci]!.text.trim()),
                for (final s in f.syarat)
                  _BarisRingkas(
                    s.nama,
                    (_syarat[s.id] ?? -1) == -1
                        ? 'Dibawa ke kantor desa'
                        : (_dokumen?.where((d) => d.id == _syarat[s.id]).firstOrNull?.nama ?? 'Dokumen terpilih'),
                  ),
                if (terisi.isEmpty && f.syarat.isEmpty) const Text('Surat ini tidak memerlukan isian tambahan.'),
              ],
            ),
          ),
          if (f.jalurTte) ...[
            const SizedBox(height: 14),
            const _Petunjuk(
              'Surat ini diperiksa Kepala Dusun lebih dulu, lalu diproses kantor desa dan ditandatangani elektronik. '
              'Anda bisa memantau posisinya dan mengunduh PDF-nya dari aplikasi.',
              ikon: Icons.verified_rounded,
            ),
          ],
          if (_galat != null) ...[const SizedBox(height: 14), PanelPesan(pesan: _galat!)],
        ],
      ),
    );
  }
}

class _Langkah extends StatelessWidget {
  const _Langkah({required this.langkah, required this.ke});

  final List<String> langkah;
  final int ke;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
    child: Row(
      children: [
        for (var i = 0; i < langkah.length; i++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: i < ke ? Warna.zamrud : (i == ke ? Warna.emas : Warna.garis),
              shape: BoxShape.circle,
            ),
            child: i < ke
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: i == ke ? Warna.zamrudTua : Warna.teksRedup,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Text(
            langkah[i],
            style: TextStyle(
              fontWeight: i == ke ? FontWeight.w800 : FontWeight.w600,
              color: i <= ke ? Warna.teks : Warna.teksRedup,
              fontSize: 13,
            ),
          ),
          if (i < langkah.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: i < ke ? Warna.zamrud : Warna.garis,
              ),
            ),
        ],
      ],
    ),
  );
}

class _Petunjuk extends StatelessWidget {
  const _Petunjuk(this.teks, {this.ikon = Icons.tips_and_updates_rounded});

  final String teks;
  final IconData ikon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: Warna.zamrud, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(teks, style: const TextStyle(color: Warna.zamrudTua, fontSize: 13, height: 1.45)),
        ),
      ],
    ),
  );
}

class _BarisRingkas extends StatelessWidget {
  const _BarisRingkas(this.label, this.nilai);

  final String label, nilai;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: Text(nilai, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      ],
    ),
  );
}

class _KartuSyarat extends StatelessWidget {
  const _KartuSyarat({
    required this.syarat,
    required this.dokumen,
    required this.pilihan,
    required this.onPilih,
    required this.onUnggah,
    this.galat,
  });

  final SyaratRef syarat;
  final List<Dokumen> dokumen;
  final int pilihan;
  final ValueChanged<int> onPilih;
  final VoidCallback onUnggah;
  final String? galat;

  @override
  Widget build(BuildContext context) => Kartu(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              pilihan == -1 ? Icons.radio_button_unchecked_rounded : Icons.check_circle_rounded,
              color: pilihan == -1 ? Warna.teksRedup : Warna.zamrud,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(syarat.nama, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final d in dokumen)
          _Opsi(
            ikon: d.pdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
            judul: d.nama,
            sub: d.dariKepalaKeluarga ? 'Dari kepala keluarga' : null,
            dipilih: pilihan == d.id,
            onTap: () => onPilih(d.id),
          ),
        _Opsi(
          ikon: Icons.storefront_rounded,
          judul: 'Bawa ke kantor desa',
          sub: 'Tunjukkan dokumen asli saat mengambil surat',
          dipilih: pilihan == -1,
          onTap: () => onPilih(-1),
        ),
        if (galat != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(galat!, style: const TextStyle(color: Warna.koral, fontSize: 12.5)),
          ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: onUnggah,
          icon: const Icon(Icons.add_a_photo_rounded, size: 20),
          label: const Text('Unggah dokumen baru'),
        ),
      ],
    ),
  );
}

class _Opsi extends StatelessWidget {
  const _Opsi({required this.ikon, required this.judul, this.sub, required this.dipilih, required this.onTap});

  final IconData ikon;
  final String judul;
  final String? sub;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: dipilih ? Warna.mint : const Color(0xFFF4F7F5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: dipilih ? Warna.zamrud : Colors.transparent, width: 1.4),
          ),
          child: Row(
            children: [
              Icon(ikon, size: 20, color: dipilih ? Warna.zamrud : Warna.teksRedup),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: dipilih ? Warna.zamrudTua : Warna.teks,
                      ),
                    ),
                    if (sub != null) Text(sub!, style: const TextStyle(color: Warna.teksRedup, fontSize: 12)),
                  ],
                ),
              ),
              if (dipilih) const Icon(Icons.check_rounded, color: Warna.zamrud, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Jaga halaman PageView tetap hidup agar isian & validasi formulir tidak hilang saat berpindah langkah.
class _TetapHidup extends StatefulWidget {
  const _TetapHidup({required this.child});

  final Widget child;

  @override
  State<_TetapHidup> createState() => _TetapHidupState();
}

class _TetapHidupState extends State<_TetapHidup> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
