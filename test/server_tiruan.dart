import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Adapter Dio tiruan: jawaban per "METODE /jalur".
class ServerTiruan implements HttpClientAdapter {
  final Map<String, (int, Object?) Function(RequestOptions)> rute = {};
  final List<RequestOptions> catatan = [];

  void atur(String kunci, int status, Object? body) => rute[kunci] = (_) => (status, body);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    catatan.add(o);
    final jalur = Uri.parse(o.uri.toString()).path.replaceFirst(RegExp(r'^.*/api/satima/v1'), '');
    final f = rute['${o.method} $jalur'];
    final (status, body) = f == null ? (404, {'message': 'Tidak ada'}) : f(o);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> infoContoh() => {
  'data': {
    'desa': {
      'nama': 'Kekeran',
      'kecamatan': 'Mengwi',
      'kabupaten': 'Badung',
      'provinsi': 'Bali',
      'logo': null,
      'sebutan_desa': 'Desa',
      'sebutan_dusun': 'Banjar',
    },
    'server': {'versi_opensid': '2709.0.0', 'versi_api': '1.4'},
    'fitur': {'surat_tte': true},
    'pilihan_penilaian': [
      {'id': 1, 'nama': 'Sangat Puas'},
    ],
  },
};
