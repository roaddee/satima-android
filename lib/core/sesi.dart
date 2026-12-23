import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/akun.dart';
import '../models/info_desa.dart';
import 'api.dart';
import 'biometrik.dart';
import 'penyimpanan.dart';
import 'varian.dart';

enum Tahap { memuat, sambutan, server, masuk, gantiPin, warga, staf }

/// Status aplikasi: desa yang dipilih, token, dan akun yang sedang masuk.
class Sesi extends ChangeNotifier {
  Sesi({required this.penyimpanan, this.buatDio, this.namaPerangkat, this.biometrik});

  final Penyimpanan penyimpanan;

  /// Untuk pengujian: Dio dengan adapter tiruan.
  final Dio Function()? buatDio;

  /// Nama perangkat yang dikirim saat masuk ("Samsung SM-A155F").
  final Future<String> Function()? namaPerangkat;

  /// Sidik jari / wajah bawaan HP (null = tidak tersedia, mis. dalam pengujian).
  final Biometrik? biometrik;

  /// Data masuk tersimpan per jenis akun (warga / perangkat desa) untuk masuk dengan biometrik.
  final Map<bool, MasukCepat> masukCepat = {};

  /// Masuk manual terakhir yang belum diaktifkan untuk biometrik: ditawarkan sekali di beranda.
  MasukCepat? _tawaran;

  /// Layar masuk boleh langsung memunculkan dialog sidik jari / wajah sekali (saat aplikasi dibuka atau sesi
  /// berakhir), tidak setelah pengguna sengaja keluar.
  bool mintaBiometrikOtomatis = true;

  bool _biometrikTersedia = false;
  bool get biometrikTersedia => _biometrikTersedia;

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
    await _muatMasukCepat();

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
    await _hapusMasukCepat();
    _api = _buatApi(alamat!);
    _ke(Tahap.masuk);
  }

  Future<void> gantiServer() async {
    if (Varian.desaTetap) return;
    if (akun != null) await keluar(diam: true);
    _ke(Tahap.server);
  }

  DateTime? _segarTerakhir;

  /// Aplikasi kembali dibuka: ambil lagi info desa (mis. alur surat) dan peran akun, paling sering semenit sekali.
  Future<void> segarkan() async {
    final kini = DateTime.now();
    final baru = _segarTerakhir != null && kini.difference(_segarTerakhir!) < const Duration(minutes: 1);
    if (_api == null || baru) return;
    _segarTerakhir = kini;
    await _segarkanInfo();
    if (akun != null) await segarkanAkun();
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

  Future<void> masukWarga(String nik, String pin) => _masuk(false, nik.trim(), pin);

  Future<void> masukStaf(String username, String sandi) => _masuk(true, username.trim(), sandi);

  Future<void> _masuk(bool staf, String id, String rahasia, {bool dariBiometrik = false}) async {
    final data = staf
        ? await api.post('/auth/staf', data: {'username': id, 'password': rahasia, 'perangkat': await _perangkat()})
        : await api.post('/auth/warga', data: {'nik': id, 'pin': rahasia, 'perangkat': await _perangkat()});
    final lama = masukCepat[staf];
    if (!dariBiometrik) {
      // Akun lain di HP ini: data masuk cepat akun lama tidak berlaku lagi.
      if (lama != null && lama.id != id) await _hapusMasukCepat(staf);
      _tawaran = MasukCepat(staf: staf, id: id, rahasia: rahasia, nama: '');
      if (lama != null && lama.id == id && lama.rahasia != rahasia) {
        await _simpanMasukCepat(lama.salin(rahasia: rahasia));
      }
    }
    await _terimaToken(data);
  }

  // ---------------------------------------------------------------------------------------------------------------
  // Masuk dengan sidik jari / wajah

  Future<void> _muatMasukCepat() async {
    masukCepat.clear();
    for (final staf in [false, true]) {
      try {
        final teks = await penyimpanan.baca(kunciMasukCepat(staf));
        final m = teks == null ? null : MasukCepat.dariJson((jsonDecode(teks) as Map).cast<String, dynamic>());
        if (m != null) masukCepat[staf] = m;
      } catch (_) {}
    }
    try {
      _biometrikTersedia = await biometrik?.tersedia() ?? false;
    } catch (_) {
      _biometrikTersedia = false;
    }
  }

  Future<void> _simpanMasukCepat(MasukCepat m) async {
    masukCepat[m.staf] = m;
    await penyimpanan.tulis(m.kunci, jsonEncode(m.keJson()));
    notifyListeners();
  }

  Future<void> _hapusMasukCepat([bool? staf]) async {
    for (final s in staf == null ? [false, true] : [staf]) {
      masukCepat.remove(s);
      await penyimpanan.tulis(kunciMasukCepat(s), null);
    }
  }

  /// Masuk biometrik aktif untuk akun yang sedang masuk.
  bool get biometrikAktif {
    final a = akun;
    if (a == null) return false;
    final staf = a.tipe == TipeAkun.staf;
    return masukCepat[staf]?.id.toLowerCase() == (staf ? a.username : a.nik)?.toLowerCase();
  }

  /// Diambil beranda sekali setelah masuk manual: tawarkan masuk dengan sidik jari/wajah.
  MasukCepat? ambilTawaranBiometrik() {
    final t = _tawaran;
    _tawaran = null;
    if (t == null || !_biometrikTersedia || akun == null || akun!.wajibGantiPin) return null;
    if (masukCepat[t.staf]?.id == t.id) return null;
    return t;
  }

  /// Aktifkan masuk biometrik. [rahasia] = PIN/kata sandi akun yang sedang masuk (dari tawaran atau diketik ulang).
  Future<bool> aktifkanBiometrik(String rahasia, {String? id}) async {
    final a = akun;
    final b = biometrik;
    if (a == null || b == null) return false;
    if (!await b.verifikasi('Pastikan ini Anda untuk mengaktifkan masuk dengan sidik jari / wajah')) return false;
    final staf = a.tipe == TipeAkun.staf;
    final idMasuk = id ?? (staf ? a.username : a.nik) ?? '';
    if (idMasuk.isEmpty) return false;
    await _simpanMasukCepat(MasukCepat(staf: staf, id: idMasuk, rahasia: rahasia, nama: a.nama));
    return true;
  }

  Future<void> matikanBiometrik() async {
    final a = akun;
    if (a == null) return;
    await _hapusMasukCepat(a.tipe == TipeAkun.staf);
    notifyListeners();
  }

  /// Masuk memakai data tersimpan setelah sidik jari/wajah cocok. `false` bila dibatalkan pengguna.
  Future<bool> masukBiometrik(bool staf) async {
    final m = masukCepat[staf];
    final b = biometrik;
    if (m == null || b == null) return false;
    if (!await b.verifikasi('Masuk sebagai ${m.nama.isEmpty ? m.id : m.nama}')) return false;
    try {
      await _masuk(staf, m.id, m.rahasia, dariBiometrik: true);
      return true;
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 422) {
        await _hapusMasukCepat(staf);
        notifyListeners();
        throw ApiException(
          staf
              ? 'Kata sandi Anda sudah berubah. Masuk dengan kata sandi baru sekali, lalu aktifkan lagi sidik jari / wajah.'
              : 'PIN Anda sudah berubah. Masuk dengan PIN baru sekali, lalu aktifkan lagi sidik jari / wajah.',
          status: e.status,
        );
      }
      rethrow;
    }
  }

  Future<void> gantiPin(String lama, String baru, String konfirmasi) async {
    final data = await api.post(
      '/warga/pin',
      data: {'pin_lama': lama, 'pin_baru': baru, 'pin_baru_konfirmasi': konfirmasi},
    );
    await _rahasiaBerubah(false, baru);
    await _terimaToken(data);
  }

  /// PIN/kata sandi diganti di aplikasi: perbarui data masuk cepat dan tawaran agar tetap berlaku.
  Future<void> _rahasiaBerubah(bool staf, String baru) async {
    final m = masukCepat[staf];
    if (m != null) await _simpanMasukCepat(m.salin(rahasia: baru));
    if (_tawaran?.staf == staf) _tawaran = _tawaran!.salin(rahasia: baru);
  }

  /// Ganti kata sandi perangkat desa; semua token lama dicabut, token baru dipakai.
  Future<void> gantiSandi(String lama, String baru, String konfirmasi) async {
    final data = await api.post(
      '/staf/sandi',
      data: {'sandi_lama': lama, 'sandi_baru': baru, 'sandi_baru_konfirmasi': konfirmasi},
    );
    await _rahasiaBerubah(true, baru);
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
    final m = masukCepat[a.tipe == TipeAkun.staf];
    if (m != null && m.nama != a.nama && biometrikAktif) await _simpanMasukCepat(m.salin(nama: a.nama));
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
    mintaBiometrikOtomatis = false;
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
