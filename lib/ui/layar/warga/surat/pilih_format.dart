import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/api.dart';
import '../../../../core/sesi.dart';
import '../../../../core/tema.dart';
import '../../../../models/ringkas.dart';
import '../../../../models/surat.dart';
import '../../../komponen/komponen.dart';
import '../../../komponen/surat_komponen.dart';
import 'form_permohonan.dart';

/// Pilih jenis surat yang akan diajukan.
class LayarPilihFormat extends StatefulWidget {
  const LayarPilihFormat({super.key});

  @override
  State<LayarPilihFormat> createState() => _LayarPilihFormatState();
}

class _LayarPilihFormatState extends State<LayarPilihFormat> {
  List<FormatSurat>? _format;
  String? _galat;
  String _cari = '';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await context.read<Sesi>().api.get('/warga/format');
      if (mounted) setState(() => _format = daftarDari(d).map(FormatSurat.dariJson).toList());
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    }
  }

  Future<void> _pilih(FormatSurat f) async {
    final ok = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => LayarFormPermohonan(format: f)));
    if (ok == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final q = _cari.toLowerCase();
    final l = _format?.where((f) => q.isEmpty || f.nama.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan surat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              onChanged: (v) => setState(() => _cari = v),
              decoration: const InputDecoration(hintText: 'Cari jenis surat…', prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          Expanded(
            child: _galat != null
                ? Center(
                    child: GagalMuat(pesan: _galat!, onUlang: _muat),
                  )
                : l == null
                ? const Center(child: CircularProgressIndicator(color: Warna.zamrud))
                : l.isEmpty
                ? const Kosong(
                    ikon: Icons.search_off_rounded,
                    judul: 'Tidak ditemukan',
                    isi: 'Coba kata lain, atau tanyakan ke kantor desa.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: l.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => Muncul(
                      tunda: Duration(milliseconds: (i * 30).clamp(0, 300)),
                      geser: 14,
                      child: Kartu(
                        padding: const EdgeInsets.all(14),
                        onTap: () => _pilih(l[i]),
                        child: Row(
                          children: [
                            IkonSurat(nama: l[i].nama, tte: l[i].jalurTte, ukuran: 46),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l[i].nama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (l[i].jalurTte)
                                        const CipStatus(
                                          label: 'Tanda tangan elektronik',
                                          warna: Warna.zamrud,
                                          ikon: Icons.verified_rounded,
                                        ),
                                      if (l[i].syarat.isNotEmpty)
                                        CipStatus(label: '${l[i].syarat.length} syarat', warna: Warna.langit),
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
          ),
        ],
      ),
    );
  }
}
