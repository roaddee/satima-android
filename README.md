# Satima Android

Aplikasi Android (Flutter) untuk layanan desa berbasis OpenSID edisi Satima: warga mengurus surat (termasuk surat
ber-TTE lewat e-Surat kabupaten), membaca kabar desa, dan memakai layanan mandiri; perangkat desa memproses surat
dan absen dengan GPS.

Server: OpenSID branch `satima-umum-kekeran` dengan API `/api/satima/v1` (versi 1.4). Dokumentasi API ada di
`Modules/SuratTte/Docs/openapi.yaml` pada repo OpenSID.

## Mengunduh APK

Setiap perubahan di `main` membangun APK otomatis. Buka tab **Releases** di repo ini, pilih rilis terbaru, lalu
unduh berkas `satima-….apk` dari HP. APK untuk pull request ada di tab **Actions** (bagian *Artifacts*).

## Uji dengan Laragon

1. Sambungkan HP dan laptop ke Wi-Fi yang sama.
2. Cari IP laptop (`ipconfig` di Windows), misalnya `192.168.1.10`.
3. Pastikan situs OpenSID bisa dibuka dari browser HP di alamat itu.
4. Di aplikasi, ketik alamat tersebut (misalnya `192.168.1.10` atau `192.168.1.10/opensid`) lalu ketuk **Periksa**.

Aplikasi mengizinkan `http://` biasa agar bisa dipakai dengan Laragon; untuk server desa sungguhan pakai `https://`.

## Pengembangan

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # HP/emulator Android
```

Struktur:

- `lib/core/` – tema, klien API (Dio), sesi & penyimpanan token (terenkripsi).
- `lib/models/` – model jawaban API.
- `lib/ui/komponen/` – komponen tampilan bersama.
- `lib/ui/layar/` – layar per peran (`umum`, `warga`, `staf`).
- `test/` – uji unit & alur (dengan server tiruan).

Huruf Plus Jakarta Sans dirilis dengan SIL Open Font License (`assets/lisensi/`).
