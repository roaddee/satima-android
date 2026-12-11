import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'sesi.dart';

/// Saluran notifikasi Android; sama dengan `PushSatima::SALURAN` di server.
const _saluran = AndroidNotificationChannel(
  'satima',
  'Kabar layanan desa',
  description: 'Status surat, balasan pesan, dan antrean tugas perangkat desa',
  importance: Importance.high,
);

/// Pasang notifikasi push Firebase. Tanpa google-services.json saat build, Firebase gagal dimulai dan aplikasi
/// berjalan seperti biasa tanpa push.
Future<void> pasangNotifikasi(Sesi sesi) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    return;
  }

  final fm = FirebaseMessaging.instance;
  final lokal = FlutterLocalNotificationsPlugin();
  try {
    await lokal.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notifikasi')),
      onDidReceiveNotificationResponse: (r) => sesi.tujuanPush.value = r.payload ?? 'beranda',
    );
    await lokal
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_saluran);
  } catch (_) {
    // Tanpa notifikasi lokal, pesan di latar depan saja yang tidak tampil.
  }

  sesi.tokenPush = () async {
    await fm.requestPermission();
    // Token registrasi FCM (dipakai server lewat HTTP v1 `message.token`); FID dari register() belum dipakai server.
    // ignore: deprecated_member_use
    return fm.getToken();
  };
  // ignore: deprecated_member_use
  fm.onTokenRefresh.listen(sesi.daftarkanPush);

  // Aplikasi sedang dibuka: Android tidak menampilkan notifikasi sendiri, jadi tampilkan lewat notifikasi lokal.
  FirebaseMessaging.onMessage.listen((m) {
    final n = m.notification;
    if (n == null) return;
    unawaited(
      lokal.show(
        id: m.hashCode & 0x7fffffff,
        title: n.title,
        body: n.body,
        payload: m.data['tujuan'] as String? ?? 'beranda',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _saluran.id,
            _saluran.name,
            channelDescription: _saluran.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_notifikasi',
            styleInformation: BigTextStyleInformation(n.body ?? ''),
          ),
        ),
      ),
    );
  });

  FirebaseMessaging.onMessageOpenedApp.listen((m) => sesi.tujuanPush.value = m.data['tujuan'] as String? ?? 'beranda');
  final awal = await fm.getInitialMessage();
  if (awal != null) sesi.tujuanPush.value = awal.data['tujuan'] as String? ?? 'beranda';

  await sesi.daftarkanPush();
}
