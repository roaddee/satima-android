import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../../core/varian.dart';
import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../komponen/komponen.dart';
import '../../komponen/sumber_informasi.dart';

/// Tentang aplikasi: identitas desa, versi aplikasi, server, dan API.
class LayarTentang extends StatelessWidget {
  const LayarTentang({super.key});

  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    final info = sesi.info;
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang aplikasi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Kartu(
            child: Column(
              children: [
                LogoDesa(url: info?.logo, ukuran: 76),
                const SizedBox(height: 12),
                Text(info?.namaLengkap ?? 'Desa', style: Theme.of(context).textTheme.titleLarge),
                if ((info?.wilayah ?? '').isNotEmpty)
                  Text(info!.wilayah, style: const TextStyle(color: Warna.teksRedup)),
                const SizedBox(height: 14),
                _Baris('Alamat kantor', info?.alamatKantor),
                _Baris('Kepala desa', info?.kepalaDesa),
                _Baris('Telepon', info?.telepon),
                _Baris('Email', info?.email),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Kartu(
            child: FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (_, s) => Column(
                children: [
                  _Baris('Versi aplikasi', s.data == null ? null : '${s.data!.version} (${s.data!.buildNumber})'),
                  _Baris('Server', sesi.alamat),
                  _Baris('Versi OpenSID', info?.versiOpensid),
                  _Baris('Versi API Satima', info?.versiApi),
                  _Baris('Alur Surat TTE', info == null ? null : (info.suratTte ? 'Aktif' : 'Tidak aktif')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          KartuSumberInformasi(situsDesa: sesi.alamat, namaDesa: info?.namaLengkap),
          const SizedBox(height: 24),
          const Text(
            '${Varian.namaAplikasi}: layanan desa digital berbasis OpenSID.\nHuruf: Plus Jakarta Sans (SIL Open Font License).',
            textAlign: TextAlign.center,
            style: TextStyle(color: Warna.teksRedup, fontSize: 12.5, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai);

  final String label;
  final String? nilai;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 128,
          child: Text(label, style: const TextStyle(color: Warna.teksRedup)),
        ),
        Expanded(
          child: Text(nilai ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );
}
