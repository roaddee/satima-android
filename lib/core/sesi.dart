import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/akun.dart';
import '../models/info_desa.dart';
import 'api.dart';
import 'penyimpanan.dart';
import 'varian.dart';

enum Tahap { memuat, sambutan, server, masuk, gantiPin, warga, staf }

/// Status aplikasi: desa yang dipilih, token, dan akun yang sedang masuk.
class Sesi extends ChangeNotifier {
  Sesi({required this.penyimpanan, this.buatDio, this.namaPerangkat});

  final Penyimpanan penyimpanan;

  /// Untuk pengujian: Dio dengan adapter tiruan.
  final Dio Function()? buatDio;

  /// Nama perangkat yang dikirim saat masuk ("Samsung SM-A155F").
  final Future<String> Function()? namaPerangkat;

  /// Notifikasi push: memberi token FCM perangkat ini (null = push tidak tersedia). Dipasang oleh core/notifikasi.dart.
  Future<String?> Function()? tokenPush;

  /// Layar tujuan dari notifikasi yang diketuk (`surat`, `pesan`, `pengaduan`, `beranda`); dibaca lalu dikosongkan beranda.
  final tujuanPush = ValueNotifier<String?>(null);

  Tahap tahap = Tahap.memuat;
  String? alamat;
  InfoDesa? info;
  Akun? akun;
  SatimaApi? _api;

  SatimaApi get api => _api!;

  SatimaApi _buatApi(String alamatSitus, {String? token, void Function(String)? saatPindahAlamat}) => SatimaApi(
    alamatSitus: alamatSitus,
    token: token,
    dio: buatDio?.call(),
    saatTidakSah: _sesiBerakhir,
    saatPindahAlamat: saatPindahAlamat ?? _pindahAlamat,
  );

  /// Alamat hasil pengalihan otomatis http -> https saat memeriksa server (masukan ternormalisasi -> https).
  final _alamatHttps = <String, String>{};

  /// Server desa memaksa HTTPS: simpan alamat https agar permintaan berikutnya langsung ke sana.
  void _pindahAlamat(String baru) {
    alamat = baru;
    if (!Varian.desaTetap) penyimpanan.tulis('alamat', baru);
    notifyListeners();
  }

  Future<void> mulai() async {
    final sudahSambutan = await penyimpanan.baca('sambutan') == '1';
    alamat = Varian.desaTetap ? normalisasiAlamat(Varian.alamatDesa) : await penyimpanan.baca('alamat');
    final infoJson = await penyimpanan.baca('info');
    if (infoJson != null) {
      info = InfoDesa.dariJson((jsonDecode(infoJson) as Map).cast<String, dynamic>());
    }
    final token = await penyimpanan.baca('token');
    final akunJson = await penyimpanan.baca('akun');
    if (akunJson != null) akun = Akun.dariJson((jsonDecode(akunJson) as Map).cast<String, dynamic>());

    if (!sudahSambutan) {
      _ke(Tahap.sambutan);
      return;
    }
    if (alamat == null || (info == null && !Varian.desaTetap)) {
      _ke(Tahap.server);
      return;
    }
    _api = _buatApi(alamat!, token: token);
    if (token == null || akun == null) {
      _ke(Tahap.masuk);
      _segarkanInfo();
      return;
    }
    _ke(_tahapAkun(akun!));
    _segarkanInfo();
    segarkanAkun();
    daftarkanPush();
  }

  /// Daftarkan token FCM perangkat ini ke server desa agar notifikasi sampai ke akun yang sedang masuk.
  Future<void> daftarkanPush([String? token]) async {
    if (akun == null || _api == null || api.token == null || akun!.wajibGantiPin) return;
    try {
      token ??= await tokenPush?.call();
      if (token == null || token.isEmpty) return;
      await api.post('/perangkat/fcm', data: {'fcm_token': token, 'platform': 'android'});
    } catch (_) {
      // Push hanya pelengkap: kegagalan tidak mengganggu pemakaian aplikasi.
    }
  }

  Tahap _tahapAkun(Akun a) => a.wajibGantiPin ? Tahap.gantiPin : (a.tipe == TipeAkun.staf ? Tahap.staf : Tahap.warga);

  void _ke(Tahap t) {
    tahap = t;
    notifyListeners();
  }

  Future<void> selesaiSambutan() async {
    await penyimpanan.tulis('sambutan', '1');
    final siap = alamat != null && (info != null || Varian.desaTetap);
    _ke(siap ? (akun != null ? _tahapAkun(akun!) : Tahap.masuk) : Tahap.server);
  }

  /// Periksa server desa: `GET /info`. Tidak mengubah sesi.
  Future<InfoDesa> periksaServer(String masukan) async {
    final alamatSitus = normalisasiAlamat(masukan);
    if (alamatSitus.isEmpty) throw ApiException('Isi alamat server desa terlebih dahulu.');
    final uji = _buatApi(alamatSitus, saatPindahAlamat: (baru) => _alamatHttps[alamatSitus] = baru);
    final dynamic data;
    try {
      data = await uji.get('/info');
    } on ApiException catch (e) {
      if (e.status == 404 || e.status == 405) {
        throw ApiException(
          'Alamat ini bukan server OpenSID Satima, atau API Satima belum terpasang.',
          status: e.status,
        );
      }
      rethrow;
    }
    if (data is! Map || data['desa'] == null) {
      throw ApiException('Alamat ini bukan server OpenSID Satima, atau API Satima belum terpasang.');
    }
    return InfoDesa.dariJson(data.cast<String, dynamic>());
  }

  Future<void> pakaiServer(String masukan, InfoDesa infoDesa) async {
    final dinormalkan = normalisasiAlamat(masukan);
    alamat = _alamatHttps[dinormalkan] ?? dinormalkan;
    info = infoDesa;
    akun = null;
    await penyimpanan.tulis('alamat', alamat);
    await penyimpanan.tulis('info', jsonEncode(infoDesa.mentah));
    await penyimpanan.tulis('token', null);
    await penyimpanan.tulis('akun', null);
    _api = _buatApi(alamat!);
    _ke(Tahap.masuk);
  }

  Future<void> gantiServer() async {
    if (Varian.desaTetap) return;
    if (akun != null) await keluar(diam: true);
    _ke(Tahap.server);
  }

  Future<void> _segarkanInfo() async {
    final a = alamat;
    if (a == null) return;
    try {
      final data = await _buatApi(a).get('/info');
      if (data is Map && data['desa'] != null) {
        info = InfoDesa.dariJson(data.cast<String, dynamic>());
        await penyimpanan.tulis('info', jsonEncode(info!.mentah));
        notifyListeners();
      }
    } catch (_) {
      // Luring: pakai salinan tersimpan.
    }
  }

  Future<String> _perangkat() async {
    try {
      return (await namaPerangkat?.call()) ?? 'Aplikasi ${Varian.namaAplikasi}';
    } catch (_) {
      return 'Aplikasi ${Varian.namaAplikasi}';
    }
  }

  Future<void> masukWarga(String nik, String pin) async {
    final data = await api.post('/auth/warga', data: {'nik': nik.trim(), 'pin': pin, 'perangkat': await _perangkat()});
    await _terimaToken(data);
  }

  Future<void> masukStaf(String username, String sandi) async {
    final data = await api.post(
      '/auth/staf',
      data: {'username': username.trim(), 'password': sandi, 'perangkat': await _perangkat()},
    );
    await _terimaToken(data);
  }

  Future<void> gantiPin(String lama, String baru, String konfirmasi) async {
    final data = await api.post(
      '/warga/pin',
      data: {'pin_lama': lama, 'pin_baru': baru, 'pin_baru_konfirmasi': konfirmasi},
    );
    await _terimaToken(data);
  }

  /// Ganti kata sandi perangkat desa; semua token lama dicabut, token baru dipakai.
  Future<void> gantiSandi(String lama, String baru, String konfirmasi) async {
    final data = await api.post(
      '/staf/sandi',
      data: {'sandi_lama': lama, 'sandi_baru': baru, 'sandi_baru_konfirmasi': konfirmasi},
    );
    await _terimaToken(data);
  }

  Future<void> _terimaToken(dynamic data) async {
    final token = data is Map ? data['token'] as String? : null;
    if (token == null) throw ApiException('Jawaban server tidak dikenali.');
    api.token = token;
    await penyimpanan.tulis('token', token);
    final saya = await api.get('/auth/saya');
    final a = Akun.dariJson((saya as Map).cast<String, dynamic>());
    akun = a;
    await penyimpanan.tulis('akun', jsonEncode(a.keJson()));
    _ke(_tahapAkun(a));
    daftarkanPush();
  }

  /// Perbarui profil dan peran (peran staf bisa berubah dari web).
  Future<void> segarkanAkun() async {
    try {
      final saya = await api.get('/auth/saya');
      final a = Akun.dariJson((saya as Map).cast<String, dynamic>());
      akun = a;
      await penyimpanan.tulis('akun', jsonEncode(a.keJson()));
      if (tahap != Tahap.masuk) _ke(_tahapAkun(a));
    } catch (_) {
      // 401 ditangani _sesiBerakhir; galat jaringan diabaikan (pakai salinan).
    }
  }

  Future<void> keluar({bool diam = false}) async {
    try {
      await api.post('/auth/keluar');
    } catch (_) {}
    await _hapusAkun();
    if (!diam) _ke(Tahap.masuk);
  }

  Future<void> _hapusAkun() async {
    _api?.token = null;
    akun = null;
    await penyimpanan.tulis('token', null);
    await penyimpanan.tulis('akun', null);
  }

  /// Pesan untuk layar masuk setelah token dicabut/kedaluwarsa.
  String? pesanMasuk;

  void _sesiBerakhir() {
    if (akun == null) return;
    pesanMasuk = 'Sesi Anda berakhir. Silakan masuk kembali.';
    _hapusAkun().then((_) => _ke(Tahap.masuk));
  }
}
