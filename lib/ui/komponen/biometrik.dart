import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../models/akun.dart';
import 'komponen.dart';

/// Setelah masuk manual: tawarkan sekali untuk masuk dengan sidik jari / wajah lain kali.
Future<void> tawarkanBiometrik(BuildContext context) async {
  final sesi = context.read<Sesi>();
  final t = sesi.ambilTawaranBiometrik();
  if (t == null) return;
  final ya = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => _LembarTawaran(staf: t.staf),
  );
  if (ya != true || !context.mounted) return;
  final aktif = await sesi.aktifkanBiometrik(t.rahasia, id: t.id);
  if (context.mounted && aktif) tampilkanPesan(context, 'Masuk dengan sidik jari / wajah sudah aktif.');
}

/// Dari Profil: aktifkan (ketik ulang PIN/kata sandi sekali) atau matikan masuk dengan sidik jari / wajah.
Future<void> aturBiometrik(BuildContext context) async {
  final sesi = context.read<Sesi>();
  if (!sesi.biometrikTersedia) {
    tampilkanPesan(context, 'Pasang dulu sidik jari, wajah, atau kunci layar di pengaturan HP.');
    return;
  }
  if (sesi.biometrikAktif) {
    final mati = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Matikan sidik jari / wajah?'),
        content: const Text('Setelah keluar, Anda perlu mengetik data masuk lagi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Warna.koral),
            child: const Text('Matikan'),
          ),
        ],
      ),
    );
    if (mati == true) await sesi.matikanBiometrik();
    return;
  }
  final staf = sesi.akun?.tipe == TipeAkun.staf;
  final rahasia = await showDialog<String>(
    context: context,
    builder: (c) => _DialogRahasia(staf: staf),
  );
  if (rahasia == null || rahasia.isEmpty || !context.mounted) return;
  final aktif = await sesi.aktifkanBiometrik(rahasia);
  if (context.mounted && aktif) tampilkanPesan(context, 'Masuk dengan sidik jari / wajah sudah aktif.');
}

class _LembarTawaran extends StatelessWidget {
  const _LembarTawaran({required this.staf});

  final bool staf;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Warna.zamrud, Color(0xFF10B981)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(color: Warna.zamrud.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
              ],
            ),
            child: const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 52),
          ),
          const SizedBox(height: 18),
          const Text(
            'Masuk lebih cepat lain kali?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.teks),
          ),
          const SizedBox(height: 8),
          Text(
            staf
                ? 'Cukup sentuh sidik jari atau lihat ke kamera, tanpa mengetik nama pengguna dan kata sandi.'
                : 'Cukup sentuh sidik jari atau lihat ke kamera, tanpa mengetik NIK dan PIN.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Warna.teksRedup, height: 1.5),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEFF4F1), borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded, color: Warna.zamrud, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${staf ? 'Kata sandi' : 'PIN'} disimpan terenkripsi hanya di HP ini dan dibuka dengan sidik jari / wajah Anda.',
                    style: const TextStyle(fontSize: 12.5, color: Warna.teks, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: TombolUtama(
              label: 'Aktifkan',
              ikon: Icons.fingerprint_rounded,
              onPressed: () => Navigator.pop(context, true),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Nanti saja')),
        ],
      ),
    ),
  );
}

class _DialogRahasia extends StatefulWidget {
  const _DialogRahasia({required this.staf});

  final bool staf;

  @override
  State<_DialogRahasia> createState() => _DialogRahasiaState();
}

class _DialogRahasiaState extends State<_DialogRahasia> {
  final _isian = TextEditingController();

  @override
  void dispose() {
    _isian.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Aktifkan sidik jari / wajah'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.staf
              ? 'Ketik kata sandi Anda sekali lagi. Setelah itu cukup sidik jari / wajah.'
              : 'Ketik PIN Anda sekali lagi. Setelah itu cukup sidik jari / wajah.',
          style: const TextStyle(color: Warna.teksRedup, height: 1.4),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _isian,
          autofocus: true,
          obscureText: true,
          keyboardType: widget.staf ? TextInputType.visiblePassword : TextInputType.number,
          inputFormatters: widget.staf ? null : [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: widget.staf ? 'Kata sandi' : 'PIN',
            prefixIcon: const Icon(Icons.lock_rounded),
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
      TextButton(onPressed: () => Navigator.pop(context, _isian.text), child: const Text('Lanjut')),
    ],
  );
}
