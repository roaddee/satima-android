import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/akun.dart';
import '../../komponen/biometrik.dart';
import '../../komponen/komponen.dart';
import '../staf/profil_staf.dart';
import '../warga/profil/biodata.dart';
import '../warga/profil/penilaian.dart';
import 'ganti_pin.dart';
import 'tentang.dart';

/// Tab Profil untuk warga dan perangkat desa.
class LayarProfil extends StatelessWidget {
  const LayarProfil({super.key});

  Future<void> _keluar(BuildContext context) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu masuk lagi untuk memakai layanan desa di perangkat ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Warna.koral),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true && context.mounted) await context.read<Sesi>().keluar();
  }

  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    final akun = sesi.akun;
    final staf = akun?.tipe == TipeAkun.staf;
    final identitas = staf ? '@${akun?.username ?? '-'}' : 'NIK ${samarkanNik(akun?.nik)}';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        LatarGradien(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
              child: Column(
                children: [
                  AvatarInisial(inisial: akun?.inisial ?? '?', ukuran: 84),
                  const SizedBox(height: 14),
                  Text(
                    akun?.nama ?? '-',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(identitas, style: const TextStyle(color: Colors.white70)),
                  if (staf && (akun?.peran.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [for (final p in akun!.peran) _Cip(labelPeran(p))],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!staf)
          _Grup(
            judul: 'Data saya',
            item: [
              _Item(Icons.badge_rounded, 'Biodata', Warna.langit, () => _buka(context, const LayarBiodata())),
              _Item(
                Icons.family_restroom_rounded,
                'Kartu Keluarga',
                Warna.ungu,
                () => _buka(context, const LayarBiodata(awalKeluarga: true)),
              ),
              _Item(Icons.pin_rounded, 'Ganti PIN', Warna.oranye, () {
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LayarGantiPin()));
              }),
              _Item(
                Icons.fingerprint_rounded,
                'Masuk dengan sidik jari / wajah',
                Warna.zamrud,
                () => aturBiometrik(context),
                keterangan: sesi.biometrikAktif ? 'Aktif' : 'Mati',
              ),
              _Item(Icons.star_rounded, 'Beri penilaian layanan', Warna.emas, () => tampilkanPenilaian(context)),
            ],
          ),
        if (staf)
          _Grup(
            judul: 'Akun',
            item: [
              _Item(
                Icons.badge_rounded,
                akun!.perangkatDesa ? 'Data perangkat desa' : 'Data akun',
                Warna.langit,
                () => _buka(context, const LayarDataPerangkat()),
              ),
              _Item(Icons.key_rounded, 'Ganti kata sandi', Warna.oranye, () => _buka(context, const LayarGantiSandi())),
              _Item(
                Icons.fingerprint_rounded,
                'Masuk dengan sidik jari / wajah',
                Warna.zamrud,
                () => aturBiometrik(context),
                keterangan: sesi.biometrikAktif ? 'Aktif' : 'Mati',
              ),
            ],
          ),
        _Grup(
          judul: 'Lainnya',
          item: [
            _Item(Icons.info_rounded, 'Tentang aplikasi', Warna.zamrud, () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LayarTentang()));
            }),
            _Item(Icons.logout_rounded, 'Keluar', Warna.koral, () => _keluar(context), merah: true),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

void _buka(BuildContext context, Widget layar) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => layar));

/// "5103020000000003" -> "5103 •••• •••• 0003"
String samarkanNik(String? nik) {
  if (nik == null || nik.length < 8) return nik ?? '-';
  return '${nik.substring(0, 4)} •••• •••• ${nik.substring(nik.length - 4)}';
}

class _Cip extends StatelessWidget {
  const _Cip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
    child: Text(
      label,
      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

class _Item {
  const _Item(this.ikon, this.label, this.warna, this.onTap, {this.merah = false, this.keterangan});
  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback onTap;
  final bool merah;
  final String? keterangan;
}

class _Grup extends StatelessWidget {
  const _Grup({required this.judul, required this.item});

  final String judul;
  final List<_Item> item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            judul.toUpperCase(),
            style: const TextStyle(
              color: Warna.teksRedup,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Kartu(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < item.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 64, color: Warna.garis),
                ListTile(
                  onTap: item[i].onTap,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: item[i].warna.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item[i].ikon, color: item[i].warna, size: 21),
                  ),
                  title: Text(
                    item[i].label,
                    style: TextStyle(fontWeight: FontWeight.w700, color: item[i].merah ? Warna.koral : Warna.teks),
                  ),
                  trailing: item[i].merah
                      ? null
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item[i].keterangan != null)
                              Text(
                                item[i].keterangan!,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: item[i].keterangan == 'Aktif' ? Warna.zamrud : Warna.teksRedup,
                                ),
                              ),
                            const Icon(Icons.chevron_right_rounded, color: Warna.teksRedup),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
