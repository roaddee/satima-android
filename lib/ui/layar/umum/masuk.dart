import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/varian.dart';
import '../../../core/api.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../komponen/komponen.dart';

/// Masuk sebagai warga (NIK + PIN) atau perangkat desa (nama pengguna + kata sandi).
class LayarMasuk extends StatefulWidget {
  const LayarMasuk({super.key});

  @override
  State<LayarMasuk> createState() => _LayarMasukState();
}

class _LayarMasukState extends State<LayarMasuk> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _rahasia = TextEditingController();
  bool _staf = false;
  bool _tampak = false;
  bool _memuat = false;
  String? _galat;
  Map<String, List<String>> _galatIsian = const {};

  @override
  void initState() {
    super.initState();
    final sesi = context.read<Sesi>();
    _galat = sesi.pesanMasuk;
    sesi.pesanMasuk = null;
  }

  @override
  void dispose() {
    _id.dispose();
    _rahasia.dispose();
    super.dispose();
  }

  void _ganti(bool staf) {
    if (staf == _staf) return;
    setState(() {
      _staf = staf;
      _galat = null;
      _galatIsian = const {};
      _id.clear();
      _rahasia.clear();
    });
  }

  Future<void> _masuk() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _galat = null;
      _galatIsian = const {};
    });
    if (!_form.currentState!.validate()) return;
    setState(() => _memuat = true);
    final sesi = context.read<Sesi>();
    try {
      if (_staf) {
        await sesi.masukStaf(_id.text, _rahasia.text);
      } else {
        await sesi.masukWarga(_id.text, _rahasia.text);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.retryAfter != null ? '${e.pesan} Coba lagi dalam ${e.retryAfter} detik.' : e.pesan;
          _galatIsian = e.errors;
        });
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = context.watch<Sesi>().info;
    final kunciId = _staf ? 'username' : 'nik';
    final kunciRahasia = _staf ? 'password' : 'pin';

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          LatarAtas(
            tinggi: 236,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        LogoDesa(url: info?.logo, ukuran: 52),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                info?.namaLengkap ?? 'Desa',
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              if ((info?.wilayah ?? '').isNotEmpty)
                                Text(info!.wilayah, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Selamat datang 👋',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _staf ? 'Masuk dengan akun OpenSID Anda.' : 'Masuk dengan NIK dan PIN Layanan Mandiri.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 26),
                    Kartu(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Pilihan(staf: _staf, onGanti: _ganti),
                            const SizedBox(height: 20),
                            TextFormField(
                              key: ValueKey('id-$_staf'),
                              controller: _id,
                              keyboardType: _staf ? TextInputType.text : TextInputType.number,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              inputFormatters: _staf
                                  ? null
                                  : [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
                              decoration: InputDecoration(
                                labelText: _staf ? 'Nama pengguna' : 'NIK',
                                hintText: _staf ? null : '16 digit sesuai KTP',
                                prefixIcon: Icon(_staf ? Icons.person_rounded : Icons.badge_rounded),
                                errorText: _galatIsian[kunciId]?.first,
                              ),
                              validator: (v) {
                                final s = (v ?? '').trim();
                                if (s.isEmpty) return _staf ? 'Isi nama pengguna.' : 'Isi NIK Anda.';
                                if (!_staf && s.length != 16) return 'NIK harus 16 digit.';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              key: ValueKey('rahasia-$_staf'),
                              controller: _rahasia,
                              obscureText: !_tampak,
                              keyboardType: _staf ? TextInputType.visiblePassword : TextInputType.number,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _masuk(),
                              inputFormatters: _staf ? null : [FilteringTextInputFormatter.digitsOnly],
                              decoration: InputDecoration(
                                labelText: _staf ? 'Kata sandi' : 'PIN',
                                prefixIcon: const Icon(Icons.lock_rounded),
                                errorText: _galatIsian[kunciRahasia]?.first,
                                suffixIcon: IconButton(
                                  tooltip: _tampak ? 'Sembunyikan' : 'Tampilkan',
                                  onPressed: () => setState(() => _tampak = !_tampak),
                                  icon: Icon(_tampak ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                                ),
                              ),
                              validator: (v) =>
                                  (v ?? '').isEmpty ? (_staf ? 'Isi kata sandi.' : 'Isi PIN Anda.') : null,
                            ),
                            if (_galat != null) ...[const SizedBox(height: 16), PanelPesan(pesan: _galat!)],
                            const SizedBox(height: 22),
                            TombolUtama(label: 'Masuk', ikon: Icons.login_rounded, memuat: _memuat, onPressed: _masuk),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
            child: Text(
              _staf
                  ? 'Akun perangkat desa dibuat oleh operator di menu Pengguna OpenSID.'
                  : 'Belum punya PIN? Datang ke kantor desa membawa KTP untuk mengaktifkan Layanan Mandiri.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Warna.teksRedup, fontSize: 13, height: 1.5),
            ),
          ),
          if (!Varian.desaTetap)
            Center(
              child: TextButton.icon(
                onPressed: () => context.read<Sesi>().gantiServer(),
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Ganti desa'),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Saklar dua pilihan berbentuk pil dengan indikator meluncur.
class _Pilihan extends StatelessWidget {
  const _Pilihan({required this.staf, required this.onGanti});

  final bool staf;
  final ValueChanged<bool> onGanti;

  @override
  Widget build(BuildContext context) => Container(
    height: 52,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(color: const Color(0xFFEFF4F1), borderRadius: BorderRadius.circular(16)),
    child: Stack(
      children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: staf ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: bayanganLembut(),
              ),
            ),
          ),
        ),
        Row(
          children: [
            _opsi('Warga', Icons.family_restroom_rounded, !staf, () => onGanti(false)),
            _opsi('Perangkat Desa', Icons.work_rounded, staf, () => onGanti(true)),
          ],
        ),
      ],
    ),
  );

  Widget _opsi(String label, IconData ikon, bool aktif, VoidCallback onTap) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 18, color: aktif ? Warna.zamrud : Warna.teksRedup),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                  color: aktif ? Warna.zamrud : Warna.teksRedup,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
