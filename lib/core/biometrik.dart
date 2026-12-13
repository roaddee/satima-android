import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

/// Kunci bawaan HP (sidik jari, wajah, atau kunci layar) untuk membuka data masuk yang tersimpan.
abstract class Biometrik {
  /// HP punya kunci layar / biometrik yang bisa dipakai.
  Future<bool> tersedia();

  /// Tampilkan dialog sidik jari/wajah bawaan HP. `true` bila pemilik HP berhasil diverifikasi.
  Future<bool> verifikasi(String alasan);
}

class BiometrikPerangkat implements Biometrik {
  BiometrikPerangkat(this.namaAplikasi);

  final String namaAplikasi;
  final _auth = LocalAuthentication();

  @override
  Future<bool> tersedia() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> verifikasi(String alasan) async {
    try {
      return await _auth.authenticate(
        localizedReason: alasan,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: namaAplikasi,
            signInHint: 'Sentuh sensor sidik jari atau lihat ke kamera',
            cancelButton: 'Batal',
          ),
        ],
        persistAcrossBackgrounding: false,
      );
    } catch (_) {
      return false;
    }
  }
}

/// Data masuk yang disimpan terenkripsi (Keystore Android) dan hanya dibuka setelah verifikasi biometrik.
class MasukCepat {
  const MasukCepat({required this.staf, required this.id, required this.rahasia, required this.nama});

  final bool staf;
  final String id;
  final String rahasia;
  final String nama;

  String get kunci => kunciMasukCepat(staf);

  MasukCepat salin({String? rahasia, String? nama}) =>
      MasukCepat(staf: staf, id: id, rahasia: rahasia ?? this.rahasia, nama: nama ?? this.nama);

  Map<String, dynamic> keJson() => {'staf': staf, 'id': id, 'rahasia': rahasia, 'nama': nama};

  static MasukCepat? dariJson(Map<String, dynamic>? j) {
    if (j == null || j['id'] is! String || j['rahasia'] is! String) return null;
    return MasukCepat(
      staf: j['staf'] == true,
      id: j['id'] as String,
      rahasia: j['rahasia'] as String,
      nama: '${j['nama'] ?? ''}',
    );
  }
}

String kunciMasukCepat(bool staf) => staf ? 'masuk_cepat_staf' : 'masuk_cepat_warga';
