import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import 'api.dart';
import 'varian.dart';

typedef Lokasi = ({double lat, double lng, double akurasi});

/// Sumber lokasi; bisa diganti di uji.
Future<Lokasi> Function() ambilLokasi = _gps;

Future<Lokasi> _gps() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw ApiException('GPS ponsel mati. Nyalakan Lokasi lalu coba lagi.');
  }
  var izin = await Geolocator.checkPermission();
  if (izin == LocationPermission.denied) izin = await Geolocator.requestPermission();
  if (izin == LocationPermission.denied) {
    throw ApiException('Izin lokasi ditolak. Absen membutuhkan lokasi untuk memastikan Anda di kantor desa.');
  }
  if (izin == LocationPermission.deniedForever) {
    throw ApiException('Izin lokasi diblokir. Buka Pengaturan > Aplikasi > ${Varian.namaAplikasi} > Izin, lalu izinkan Lokasi.');
  }
  try {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 25)),
    );
    if (p.isMocked) throw ApiException('Lokasi palsu terdeteksi. Matikan aplikasi pengubah lokasi.');
    return (lat: p.latitude, lng: p.longitude, akurasi: p.accuracy);
  } on ApiException {
    rethrow;
  } catch (_) {
    throw ApiException('Lokasi belum didapat. Coba di tempat terbuka lalu ulangi.');
  }
}

/// Jarak dua titik (meter), rumus haversine.
double jarakMeter(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}
