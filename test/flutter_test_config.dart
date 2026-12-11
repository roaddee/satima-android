import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Muat huruf asli (bukan Ahem) agar uji luapan tata letak mendekati HP sungguhan.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final jakarta = FontLoader('Jakarta');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final b = File('assets/fonts/PlusJakartaSans-$w.ttf').readAsBytesSync();
    jakarta.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(b))));
  }
  await jakarta.load();
  await testMain();
}
