import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'api.dart';

String _aman(String nama) => nama.replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_');

/// Nama berkas dari `Content-Disposition` (bila ada).
String? namaDariHeader(String? cd) {
  if (cd == null) return null;
  final m = RegExp(r'''filename\*?=(?:UTF-8'')?"?([^";]+)"?''', caseSensitive: false).firstMatch(cd);
  final n = m == null ? null : Uri.decodeComponent(m.group(1)!.trim());
  return n == null || n.isEmpty ? null : n.split('/').last;
}

/// Unduh berkas ber-token ke folder aplikasi. Mengembalikan jalur berkas.
/// Bila [namaServer] true, nama berkas dari server dipakai (ekstensi ikut), [namaBerkas] sebagai cadangan.
Future<String> unduhBerkas(
  SatimaApi api,
  String jalur,
  String namaBerkas, {
  void Function(double)? kemajuan,
  bool namaServer = false,
}) async {
  final folder = await getApplicationDocumentsDirectory();
  var tujuan = '${folder.path}/unduhan/${_aman(namaBerkas)}';
  await Directory('${folder.path}/unduhan').create(recursive: true);
  try {
    await api.dio.download(
      jalur,
      (Headers h) {
        final n = namaServer ? namaDariHeader(h.value('content-disposition')) : null;
        if (n != null) tujuan = '${folder.path}/unduhan/${_aman(n)}';
        return tujuan;
      },
      options: Options(headers: {'Accept': '*/*'}),
      onReceiveProgress: (n, total) {
        if (total > 0) kemajuan?.call(n / total);
      },
    );
  } on DioException catch (e) {
    final f = File(tujuan);
    if (await f.exists()) {
      // Jawaban galat JSON ikut tersimpan: baca pesannya.
      try {
        final isi = await f.readAsString();
        await f.delete();
        final m = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(isi);
        if (m != null) throw ApiException(m.group(1)!, status: e.response?.statusCode);
      } on FormatException {
        await f.delete();
      }
    }
    final status = e.response?.statusCode;
    if (status == 404) throw ApiException('Berkas tidak ditemukan atau belum tersedia.', status: 404);
    if (status == 401) {
      api.saatTidakSah?.call();
      throw ApiException('Sesi Anda berakhir. Silakan masuk kembali.', status: 401);
    }
    throw SatimaApi.terjemahkanGalat(e);
  }
  return tujuan;
}

Future<void> bukaBerkas(String jalur) async {
  final r = await OpenFilex.open(jalur);
  if (r.type != ResultType.done) {
    throw ApiException('Tidak ada aplikasi untuk membuka berkas ini. Coba bagikan atau simpan berkas.');
  }
}

Future<void> bagikanBerkas(String jalur, {String? teks}) =>
    SharePlus.instance.share(ShareParams(files: [XFile(jalur)], text: teks));
