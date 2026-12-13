import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan kunci-nilai. Token disimpan terenkripsi (Keystore Android), sisanya di SharedPreferences.
abstract class Penyimpanan {
  Future<String?> baca(String kunci);
  Future<void> tulis(String kunci, String? nilai);
}

class PenyimpananPerangkat implements Penyimpanan {
  static const _rahasia = {'token', 'masuk_cepat_warga', 'masuk_cepat_staf'};
  final _aman = const FlutterSecureStorage();

  @override
  Future<String?> baca(String kunci) async {
    if (_rahasia.contains(kunci)) return _aman.read(key: kunci);
    return (await SharedPreferences.getInstance()).getString(kunci);
  }

  @override
  Future<void> tulis(String kunci, String? nilai) async {
    if (_rahasia.contains(kunci)) {
      nilai == null ? await _aman.delete(key: kunci) : await _aman.write(key: kunci, value: nilai);
      return;
    }
    final p = await SharedPreferences.getInstance();
    nilai == null ? await p.remove(kunci) : await p.setString(kunci, nilai);
  }
}

/// Untuk pengujian.
class PenyimpananMemori implements Penyimpanan {
  PenyimpananMemori([Map<String, String>? awal]) : isi = {...?awal};
  final Map<String, String> isi;

  @override
  Future<String?> baca(String kunci) async => isi[kunci];

  @override
  Future<void> tulis(String kunci, String? nilai) async {
    nilai == null ? isi.remove(kunci) : isi[kunci] = nilai;
  }
}
