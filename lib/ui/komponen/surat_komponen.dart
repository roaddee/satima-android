import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/tema.dart';
import '../../models/ringkas.dart';
import 'komponen.dart';

/// Warna penanda status permohonan.
Color warnaPermohonan({required int status, required int langkah, bool bisaDiunduh = false}) {
  if (status == 5) return Warna.teksRedup;
  if (status == 0) return Warna.oranye;
  if (bisaDiunduh || status >= 3) return Warna.zamrud;
  return switch (langkah) {
    1 => Warna.ungu,
    2 => Warna.langit,
    3 => Warna.tosca,
    _ => Warna.langit,
  };
}

class CipStatus extends StatelessWidget {
  const CipStatus({super.key, required this.label, required this.warna, this.ikon});

  final String label;
  final Color warna;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ikon != null) ...[Icon(ikon, size: 13, color: warna), const SizedBox(width: 4)],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Color.lerp(warna, Colors.black, 0.2), fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

/// Ikon bulat berwarna untuk jenis surat (warna stabil menurut nama).
class IkonSurat extends StatelessWidget {
  const IkonSurat({super.key, required this.nama, this.tte = false, this.ukuran = 48});

  final String nama;
  final bool tte;
  final double ukuran;

  static const _warna = [
    Warna.zamrud,
    Warna.langit,
    Warna.ungu,
    Warna.oranye,
    Warna.merahMuda,
    Warna.tosca,
    Warna.koral,
  ];

  @override
  Widget build(BuildContext context) {
    final w = _warna[nama.codeUnits.fold<int>(0, (a, b) => a + b) % _warna.length];
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [w.withValues(alpha: 0.18), w.withValues(alpha: 0.3)]),
        borderRadius: BorderRadius.circular(ukuran * 0.32),
      ),
      child: Icon(
        tte ? Icons.verified_rounded : Icons.description_rounded,
        color: Color.lerp(w, Colors.black, 0.1),
        size: ukuran * 0.5,
      ),
    );
  }
}

class KartuPermohonan extends StatelessWidget {
  const KartuPermohonan({super.key, required this.p, required this.onTap});

  final PermohonanRingkas p;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = warnaPermohonan(status: p.status, langkah: p.langkah, bisaDiunduh: p.bisaDiunduh);
    return Kartu(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IkonSurat(nama: p.surat, tte: p.jalurTte, ukuran: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.surat,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (p.diajukan != null) 'Diajukan ${waktuRelatif(p.diajukan!)}',
                        if (p.jalurTte) 'TTE',
                      ].join(' · '),
                      style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                child: CipStatus(
                  label: p.posisiLabel ?? p.statusLabel ?? '-',
                  warna: w,
                  ikon: p.bisaDiunduh ? Icons.download_done_rounded : (p.status == 0 ? Icons.edit_note_rounded : null),
                ),
              ),
              const SizedBox(width: 12),
              if (!p.dibatalkan)
                Expanded(
                  child: BilahLangkah(langkah: p.langkah, warna: w),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Empat segmen kecil kemajuan.
class BilahLangkah extends StatelessWidget {
  const BilahLangkah({super.key, required this.langkah, required this.warna});

  final int langkah;
  final Color warna;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 1; i <= 4; i++) ...[
        Expanded(
          child: Container(
            height: 5,
            decoration: BoxDecoration(
              color: i <= langkah ? warna : Warna.garis,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        if (i < 4) const SizedBox(width: 4),
      ],
    ],
  );
}

/// Linimasa vertikal posisi surat.
class LinimasaSurat extends StatelessWidget {
  const LinimasaSurat({super.key, required this.langkah, required this.tte, this.dusun, this.selesaiDiunduh = false});

  final int langkah;
  final bool tte;
  final String? dusun;
  final bool selesaiDiunduh;

  @override
  Widget build(BuildContext context) {
    final tahap = tte
        ? [
            (
              'Verifikasi Kepala Dusun',
              dusun == null ? 'Kadus memeriksa permohonan Anda' : 'Kadus $dusun memeriksa permohonan',
            ),
            ('Diproses kantor desa', 'Admin menyiapkan dan memberi nomor surat'),
            ('Tanda tangan elektronik', 'Surat ditandatangani lewat e-Surat kabupaten'),
            ('Surat siap', selesaiDiunduh ? 'Surat sudah diunduh' : 'PDF ber-TTE bisa diunduh'),
          ]
        : [
            ('Diajukan', 'Permohonan masuk ke kantor desa'),
            ('Diperiksa admin', 'Admin desa memeriksa isian dan syarat'),
            ('Ditandatangani', 'Surat menunggu tanda tangan'),
            ('Siap diambil', 'Ambil surat di kantor desa'),
          ];
    return Column(
      children: [
        for (var i = 0; i < tahap.length; i++)
          _Baris(
            judul: tahap[i].$1,
            isi: tahap[i].$2,
            keadaan: i + 1 < langkah ? 2 : (i + 1 == langkah ? 1 : 0),
            akhir: i == tahap.length - 1,
          ),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.judul, required this.isi, required this.keadaan, required this.akhir});

  final String judul, isi;

  /// 0 belum, 1 sekarang, 2 selesai.
  final int keadaan;
  final bool akhir;

  @override
  Widget build(BuildContext context) {
    final warna = keadaan == 0 ? Warna.garis : Warna.zamrud;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: keadaan == 1 ? 30 : 24,
                  height: keadaan == 1 ? 30 : 24,
                  decoration: BoxDecoration(
                    color: keadaan == 1 ? Warna.emas : (keadaan == 2 ? Warna.zamrud : Colors.white),
                    shape: BoxShape.circle,
                    border: Border.all(color: keadaan == 0 ? Warna.garis : Colors.transparent, width: 2),
                    boxShadow: keadaan == 1
                        ? [BoxShadow(color: Warna.emas.withValues(alpha: 0.45), blurRadius: 12)]
                        : null,
                  ),
                  child: keadaan == 0
                      ? null
                      : Icon(
                          keadaan == 2 ? Icons.check_rounded : Icons.more_horiz_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                ),
                if (!akhir) Expanded(child: Container(width: 2.5, color: keadaan == 2 ? warna : Warna.garis)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: akhir ? 0 : 18, top: keadaan == 1 ? 4 : 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: TextStyle(
                      fontWeight: keadaan == 0 ? FontWeight.w600 : FontWeight.w800,
                      color: keadaan == 0 ? Warna.teksRedup : Warna.teks,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(isi, style: const TextStyle(color: Warna.teksRedup, fontSize: 12.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tampilan kosong dengan ilustrasi lingkaran.
class Kosong extends StatelessWidget {
  const Kosong({super.key, required this.ikon, required this.judul, required this.isi, this.aksi, this.onAksi});

  final IconData ikon;
  final String judul, isi;
  final String? aksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(color: Warna.mint, shape: BoxShape.circle, boxShadow: bayanganLembut()),
          child: Icon(ikon, color: Warna.zamrud, size: 52),
        ),
        const SizedBox(height: 20),
        Text(judul, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          isi,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Warna.teksRedup),
        ),
        if (aksi != null) ...[
          const SizedBox(height: 20),
          SizedBox(
            width: 220,
            child: FilledButton(onPressed: onAksi, child: Text(aksi!)),
          ),
        ],
      ],
    ),
  );
}

/// Tampilan galat dengan tombol coba lagi.
class GagalMuat extends StatelessWidget {
  const GagalMuat({super.key, required this.pesan, required this.onUlang});

  final String pesan;
  final VoidCallback onUlang;

  @override
  Widget build(BuildContext context) =>
      Kosong(ikon: Icons.wifi_off_rounded, judul: 'Gagal memuat', isi: pesan, aksi: 'Coba lagi', onAksi: onUlang);
}
