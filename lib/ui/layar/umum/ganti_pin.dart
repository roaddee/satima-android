import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/api.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../komponen/komponen.dart';

/// Ganti PIN Layanan Mandiri. [wajib] = setelah masuk dengan PIN awal dari desa (token terbatas).
class LayarGantiPin extends StatefulWidget {
  const LayarGantiPin({super.key, this.wajib = false});

  final bool wajib;

  @override
  State<LayarGantiPin> createState() => _LayarGantiPinState();
}

class _LayarGantiPinState extends State<LayarGantiPin> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _memuat = false;
  String? _galat;
  Map<String, List<String>> _galatIsian = const {};

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _galat = null;
      _galatIsian = const {};
    });
    if (!_form.currentState!.validate()) return;
    setState(() => _memuat = true);
    try {
      await context.read<Sesi>().gantiPin(_lama.text, _baru.text, _ulang.text);
      if (!mounted) return;
      if (!widget.wajib) {
        Navigator.of(context).pop();
      }
      tampilkanPesan(context, 'PIN berhasil diganti. Ingat baik-baik PIN baru Anda.');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _galat = e.errors.isEmpty ? e.pesan : null;
          _galatIsian = e.errors;
        });
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Widget _pin(TextEditingController c, String label, String kunci, {String? Function(String)? cek}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: c,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.pin_rounded),
        errorText: _galatIsian[kunci]?.first,
      ),
      validator: (v) {
        final s = v ?? '';
        if (s.isEmpty) return 'Wajib diisi.';
        return cek?.call(s);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final nama = context.watch<Sesi>().akun?.panggilan;
    return Scaffold(
      appBar: widget.wajib ? null : AppBar(title: const Text('Ganti PIN')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (widget.wajib) ...[
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(gradient: Warna.gradienEmas, shape: BoxShape.circle),
                    child: const Icon(Icons.shield_rounded, color: Colors.white, size: 42),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  nama == null ? 'Amankan akun Anda' : 'Halo $nama, amankan akunmu',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Anda masuk dengan PIN dari kantor desa. Buat PIN baru 6 angka yang hanya Anda ketahui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Warna.teksRedup),
                ),
                const SizedBox(height: 28),
              ],
              _pin(_lama, widget.wajib ? 'PIN dari kantor desa' : 'PIN lama', 'pin_lama'),
              _pin(
                _baru,
                'PIN baru (6 angka)',
                'pin_baru',
                cek: (s) {
                  if (!RegExp(r'^\d{6}$').hasMatch(s)) return 'PIN baru harus 6 angka.';
                  if (s == _lama.text) return 'PIN baru harus berbeda dari PIN lama.';
                  return null;
                },
              ),
              _pin(
                _ulang,
                'Ulangi PIN baru',
                'pin_baru_konfirmasi',
                cek: (s) => s != _baru.text ? 'PIN tidak sama.' : null,
              ),
              if (_galat != null) ...[PanelPesan(pesan: _galat!), const SizedBox(height: 14)],
              const SizedBox(height: 8),
              TombolUtama(label: 'Simpan PIN baru', memuat: _memuat, onPressed: _simpan),
              if (widget.wajib) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: () => context.read<Sesi>().keluar(), child: const Text('Keluar')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
