import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/sesi.dart';
import '../../../core/tema.dart';
import '../../../models/info.dart';
import '../../komponen/daftar_berhalaman.dart';
import '../../komponen/komponen.dart';
import '../../komponen/surat_komponen.dart';
import 'detail_artikel.dart';

/// Agenda desa: mendatang & yang sudah lewat.
class LayarAgenda extends StatelessWidget {
  const LayarAgenda({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Agenda desa'),
        bottom: const TabBar(
          labelStyle: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w800),
          indicatorColor: Warna.zamrud,
          labelColor: Warna.zamrud,
          unselectedLabelColor: Warna.teksRedup,
          tabs: [Tab(text: 'Mendatang'), Tab(text: 'Sudah lewat')],
        ),
      ),
      body: const TabBarView(children: [_Daftar(lalu: false), _Daftar(lalu: true)]),
    ),
  );
}

class _Daftar extends StatelessWidget {
  const _Daftar({required this.lalu});

  final bool lalu;

  @override
  Widget build(BuildContext context) {
    final api = context.read<Sesi>().api;
    return DaftarBerhalaman<Artikel>(
      muat: (h) async => halamanDari(
        await api.get('/agenda', query: {'waktu': lalu ? 'lalu' : 'mendatang', 'halaman': h, 'per_halaman': 20}),
        Artikel.dariJson,
      ),
      kosong: Kosong(
        ikon: Icons.event_available_rounded,
        judul: lalu ? 'Belum ada agenda' : 'Belum ada agenda mendatang',
        isi: 'Kegiatan desa yang dijadwalkan akan tampil di sini.',
      ),
      pembuat: (c, a, i) => Muncul(
        tunda: Duration(milliseconds: (i % 10) * 40),
        geser: 12,
        child: Kartu(
          padding: const EdgeInsets.all(14),
          onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => LayarDetailArtikel(id: a.id, awal: a))),
          child: Row(
            children: [
              if (a.agenda?.waktu != null) KotakTanggal(t: a.agenda!.waktu!, lalu: lalu),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 4),
                    if (a.agenda?.lokasi != null)
                      Row(
                        children: [
                          const Icon(Icons.place_rounded, size: 15, color: Warna.koral),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(a.agenda!.lokasi!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Warna.teksRedup, fontSize: 13)),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
