import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/varian.dart';
import '../../../core/selfie.dart';
import '../../../core/tema.dart';

/// Langkah cek keaktifan wajah. "kanan"/"kiri" dinilai dari sudut kepala: langkah menoleh pertama menerima arah
/// mana saja, langkah kedua wajib arah sebaliknya, supaya tidak bergantung pada cermin kamera tiap ponsel.
enum Langkah {
  senyum('senyum', 'Tersenyumlah', Icons.sentiment_very_satisfied_rounded),
  kanan('kanan', 'Menoleh ke kanan', Icons.arrow_forward_rounded),
  kiri('kiri', 'Menoleh ke kiri', Icons.arrow_back_rounded);

  const Langkah(this.kode, this.label, this.ikon);
  final String kode;
  final String label;
  final IconData ikon;
}

/// Ambil selfie absen dengan kamera depan setelah wajah lolos 3 langkah acak (senyum, menoleh kanan & kiri).
class LayarSelfie extends StatefulWidget {
  const LayarSelfie({super.key, required this.judul});

  final String judul;

  @override
  State<LayarSelfie> createState() => _LayarSelfieState();
}

class _LayarSelfieState extends State<LayarSelfie> with WidgetsBindingObserver {
  static const _batasWaktu = Duration(seconds: 60);

  CameraController? _kamera;
  CameraDescription? _deskripsi;
  final _detektor = FaceDetector(
    options: FaceDetectorOptions(enableClassification: true, performanceMode: FaceDetectorMode.fast, minFaceSize: 0.25),
  );
  late final List<Langkah> _urutan = [Langkah.senyum, Langkah.kanan, Langkah.kiri]..shuffle(math.Random());
  final _waktu = Stopwatch();
  int _ke = 0;
  double? _arahPertama; // tanda sudut kepala saat langkah menoleh pertama
  bool _sibuk = false;
  bool _mengambil = false;
  bool _lurus = false;
  String _petunjuk = 'Posisikan wajah di dalam lingkaran';
  String? _galat;
  Timer? _waktuHabis;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mulai();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _waktuHabis?.cancel();
    _kamera?.dispose();
    _detektor.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final k = _kamera;
    if (k == null || !k.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      k.dispose();
      _kamera = null;
    } else if (state == AppLifecycleState.resumed) {
      _mulai();
    }
  }

  Future<void> _mulai() async {
    try {
      final semua = await availableCameras();
      _deskripsi = semua.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => semua.first);
      final k = CameraController(
        _deskripsi!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await k.initialize();
      if (!mounted) {
        await k.dispose();
        return;
      }
      _kamera = k;
      _waktu
        ..reset()
        ..start();
      _waktuHabis?.cancel();
      _waktuHabis = Timer(_batasWaktu, () {
        if (mounted && !_mengambil) setState(() => _galat = 'Waktu habis. Ketuk Ulangi lalu ikuti petunjuk di layar.');
      });
      await k.startImageStream(_olah);
      setState(() {});
    } on CameraException catch (e) {
      setState(
        () => _galat = e.code == 'CameraAccessDenied' || e.code == 'CameraAccessDeniedWithoutPrompt'
            ? 'Izin kamera ditolak. Buka Pengaturan > Aplikasi > ${Varian.namaAplikasi} > Izin, lalu izinkan Kamera.'
            : 'Kamera tidak dapat dibuka (${e.code}).',
      );
    } catch (_) {
      setState(() => _galat = 'Kamera tidak dapat dibuka di perangkat ini.');
    }
  }

  void _ulangi() {
    setState(() {
      _ke = 0;
      _arahPertama = null;
      _galat = null;
      _petunjuk = 'Posisikan wajah di dalam lingkaran';
      _urutan.shuffle(math.Random());
    });
    final k = _kamera;
    if (k == null) {
      _mulai();
    } else {
      _waktu
        ..reset()
        ..start();
      _waktuHabis?.cancel();
      _waktuHabis = Timer(_batasWaktu, () {
        if (mounted && !_mengambil) setState(() => _galat = 'Waktu habis. Ketuk Ulangi lalu ikuti petunjuk di layar.');
      });
      if (!k.value.isStreamingImages) k.startImageStream(_olah);
    }
  }

  Future<void> _olah(CameraImage gambar) async {
    if (_sibuk || _mengambil || _galat != null || !mounted) return;
    _sibuk = true;
    try {
      final masukan = _masukan(gambar);
      if (masukan == null) return;
      final wajah = await _detektor.processImage(masukan);
      if (!mounted) return;
      _nilai(wajah);
    } catch (_) {
      // Bingkai rusak/terlewat: abaikan, bingkai berikutnya dicoba.
    } finally {
      _sibuk = false;
    }
  }

  InputImage? _masukan(CameraImage g) {
    final d = _deskripsi;
    if (d == null || g.planes.isEmpty) return null;
    final rotasi = InputImageRotationValue.fromRawValue(d.sensorOrientation);
    final format = InputImageFormatValue.fromRawValue(g.format.raw as int);
    if (rotasi == null || format == null) return null;
    final bita = g.planes.length == 1
        ? g.planes.first.bytes
        : Uint8List.fromList([for (final p in g.planes) ...p.bytes]);
    return InputImage.fromBytes(
      bytes: bita,
      metadata: InputImageMetadata(
        size: Size(g.width.toDouble(), g.height.toDouble()),
        rotation: rotasi,
        format: format,
        bytesPerRow: g.planes.first.bytesPerRow,
      ),
    );
  }

  void _nilai(List<Face> wajah) {
    if (wajah.isEmpty) {
      setState(() {
        _lurus = false;
        _petunjuk = 'Wajah belum terlihat. Dekatkan dan pastikan cukup terang';
      });
      return;
    }
    if (wajah.length > 1) {
      setState(() {
        _lurus = false;
        _petunjuk = 'Hanya satu wajah yang boleh terlihat';
      });
      return;
    }
    final f = wajah.single;
    final y = f.headEulerAngleY ?? 0;
    final lurus = y.abs() < 12 && (f.headEulerAngleZ ?? 0).abs() < 15;

    if (_ke >= _urutan.length) {
      // Semua langkah lolos: ambil foto saat wajah kembali lurus dan mata terbuka.
      final mataTerbuka = (f.leftEyeOpenProbability ?? 1) > 0.4 && (f.rightEyeOpenProbability ?? 1) > 0.4;
      setState(() {
        _lurus = lurus;
        _petunjuk = lurus ? 'Tahan sebentar…' : 'Hadapkan wajah lurus ke kamera';
      });
      if (lurus && mataTerbuka) _ambil();
      return;
    }

    final langkah = _urutan[_ke];
    var lolos = false;
    switch (langkah) {
      case Langkah.senyum:
        lolos = (f.smilingProbability ?? 0) > 0.75;
      case Langkah.kanan || Langkah.kiri:
        if (y.abs() > 22) {
          if (_arahPertama == null) {
            lolos = true;
            _arahPertama = y.sign;
          } else {
            lolos = y.sign == -_arahPertama!;
          }
        }
    }
    setState(() {
      _lurus = lurus;
      if (lolos) {
        HapticFeedback.lightImpact();
        _ke++;
        _petunjuk = _ke >= _urutan.length ? 'Bagus! Sekarang hadapkan wajah lurus' : _urutan[_ke].label;
      } else {
        _petunjuk = langkah.label;
      }
    });
  }

  Future<void> _ambil() async {
    final k = _kamera;
    if (k == null || _mengambil) return;
    setState(() => _mengambil = true);
    _waktuHabis?.cancel();
    try {
      if (k.value.isStreamingImages) await k.stopImageStream();
      final berkas = await k.takePicture();
      final bita = await berkas.readAsBytes();
      _waktu.stop();
      if (!mounted) return;
      Navigator.of(context).pop(
        HasilSelfie(foto: bita, langkah: [for (final l in _urutan) l.kode], durasiMs: _waktu.elapsedMilliseconds),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _mengambil = false;
          _galat = 'Foto gagal diambil. Ketuk Ulangi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = _kamera;
    final siap = k != null && k.value.isInitialized;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.judul),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (siap)
                  ClipOval(
                    child: SizedBox(
                      width: 280,
                      height: 360,
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: k.value.previewSize?.height ?? 360,
                          height: k.value.previewSize?.width ?? 480,
                          child: CameraPreview(k),
                        ),
                      ),
                    ),
                  )
                else if (_galat == null)
                  const CircularProgressIndicator(color: Colors.white),
                IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 292,
                    height: 372,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.elliptical(146, 186)),
                      border: Border.all(
                        color: _ke >= _urutan.length && _lurus ? Warna.emas : (_lurus ? Colors.white : Colors.white38),
                        width: 5,
                      ),
                    ),
                  ),
                ),
                if (_mengambil) const CircularProgressIndicator(color: Warna.emas),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _urutan.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        _Langkah(langkah: _urutan[i], status: i < _ke ? 1 : (i == _ke ? 0 : -1)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _galat ?? _petunjuk,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _galat != null ? Warna.koral : Warna.teks,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ikuti gerakan acak untuk memastikan Anda benar-benar hadir. Foto diambil otomatis.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Warna.teksRedup),
                  ),
                  if (_galat != null) ...[
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _ulangi,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Ulangi'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Langkah extends StatelessWidget {
  const _Langkah({required this.langkah, required this.status});

  final Langkah langkah;
  final int status; // 1 lolos, 0 sedang, -1 belum

  @override
  Widget build(BuildContext context) {
    final warna = status == 1 ? Warna.zamrud : (status == 0 ? Warna.emas : Warna.garis);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: status == 1 ? Warna.zamrud : warna.withValues(alpha: 0.15),
        border: Border.all(color: warna, width: 2),
      ),
      child: Icon(status == 1 ? Icons.check_rounded : langkah.ikon, color: status == 1 ? Colors.white : warna),
    );
  }
}

