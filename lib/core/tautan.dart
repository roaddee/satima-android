import 'package:url_launcher/url_launcher.dart';

/// Buka tautan di aplikasi luar (browser, WhatsApp, Maps). Mengembalikan false bila gagal.
Future<bool> bukaTautan(String url) async {
  final uri = Uri.tryParse(url.startsWith('http') || url.contains(':') ? url : 'https://$url');
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<bool> bukaPeta(double lat, double lng, {String? label}) =>
    bukaTautan('https://www.google.com/maps/search/?api=1&query=$lat,$lng');

Future<bool> bukaWa(String nomor62, {String? pesan}) =>
    bukaTautan('https://wa.me/$nomor62${pesan == null ? '' : '?text=${Uri.encodeComponent(pesan)}'}');
