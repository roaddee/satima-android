import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/tema.dart';
import 'surat_komponen.dart';

/// Hasil satu halaman: item dan apakah masih ada halaman berikutnya.
typedef Halaman<T> = ({List<T> item, bool lanjut});

/// Daftar dengan muat-lanjut saat digulir, tarik-segarkan, dan tampilan kosong/galat.
class DaftarBerhalaman<T> extends StatefulWidget {
  const DaftarBerhalaman({
    super.key,
    required this.muat,
    required this.pembuat,
    required this.kosong,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 32),
    this.jarak = 12,
    this.kepala,
    this.grid,
  });

  final Future<Halaman<T>> Function(int halaman) muat;
  final Widget Function(BuildContext, T, int) pembuat;
  final Widget kosong;
  final EdgeInsets padding;
  final double jarak;

  /// Widget di atas daftar (ikut tergulir).
  final Widget? kepala;

  /// Bila diisi, tampil sebagai grid.
  final SliverGridDelegate? grid;

  @override
  State<DaftarBerhalaman<T>> createState() => DaftarBerhalamanState<T>();
}

class DaftarBerhalamanState<T> extends State<DaftarBerhalaman<T>> {
  final List<T> _item = [];
  int _halaman = 0;
  bool _lanjut = true;
  bool _memuat = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _berikut();
  }

  Future<void> segarkan() async {
    setState(() {
      _item.clear();
      _halaman = 0;
      _lanjut = true;
      _galat = null;
    });
    await _berikut();
  }

  Future<void> _berikut() async {
    if (_memuat || !_lanjut) return;
    setState(() => _memuat = true);
    try {
      final h = await widget.muat(_halaman + 1);
      if (!mounted) return;
      setState(() {
        _item.addAll(h.item);
        _halaman++;
        _lanjut = h.lanjut && h.item.isNotEmpty;
        _galat = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kepala = widget.kepala;
    Widget isi;
    if (_item.isEmpty && _galat != null) {
      isi = SliverToBoxAdapter(child: GagalMuat(pesan: _galat!, onUlang: segarkan));
    } else if (_item.isEmpty && !_memuat) {
      isi = SliverToBoxAdapter(child: widget.kosong);
    } else if (widget.grid != null) {
      isi = SliverPadding(
        padding: widget.padding.copyWith(bottom: 8),
        sliver: SliverGrid(
          gridDelegate: widget.grid!,
          delegate: SliverChildBuilderDelegate((c, i) => widget.pembuat(c, _item[i], i), childCount: _item.length),
        ),
      );
    } else {
      isi = SliverPadding(
        padding: widget.padding.copyWith(bottom: 8),
        sliver: SliverList.separated(
          itemCount: _item.length,
          separatorBuilder: (_, _) => SizedBox(height: widget.jarak),
          itemBuilder: (c, i) => widget.pembuat(c, _item[i], i),
        ),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 400) _berikut();
        return false;
      },
      child: RefreshIndicator(
        color: Warna.zamrud,
        onRefresh: segarkan,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (kepala != null) SliverToBoxAdapter(child: kepala),
            isi,
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: widget.padding.bottom),
                child: _memuat
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator(color: Warna.zamrud)),
                      )
                    : (_galat != null && _item.isNotEmpty)
                    ? TextButton(onPressed: _berikut, child: const Text('Gagal memuat. Coba lagi'))
                    : const SizedBox(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ubah jawaban halaman `{item, halaman, per_halaman, total}` atau larik menjadi [Halaman].
Halaman<T> halamanDari<T>(dynamic data, T Function(Map<String, dynamic>) ubah) {
  final l = data is Map ? data['item'] : data;
  final item = [
    for (final x in (l is List ? l : const [])) if (x is Map) ubah(x.cast<String, dynamic>()),
  ];
  if (data is Map) {
    final h = (data['halaman'] as num?)?.toInt() ?? 1;
    final per = (data['per_halaman'] as num?)?.toInt() ?? item.length;
    final total = (data['total'] as num?)?.toInt() ?? item.length;
    return (item: item, lanjut: h * per < total);
  }
  return (item: item, lanjut: false);
}
