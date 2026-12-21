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

## Varian desa

Satu kode, beberapa aplikasi (Android product flavor):

| Varian | Package id | Nama | Desa |
|---|---|---|---|
| `global` (bawaan) | `id.pintudesa.app` | Pintu Desa | warga memilih desanya |
| `mengwitani` | `id.desa.mengwitani` (sementara) | Desa Mengwitani (sementara) | terkunci ke `ALAMAT_DESA` |

```bash
flutter run --flavor mengwitani --dart-define-from-file=varian/mengwitani.json
flutter build appbundle --flavor mengwitani --dart-define-from-file=varian/mengwitani.json   # untuk Play Store
```

Mengisi branding varian desa (sebelum unggah pertama ke Play Store, karena package id tidak bisa diganti sesudahnya):

1. `android/app/build.gradle.kts` (blok `productFlavors`): `applicationId` dan `app_name`.
2. `varian/<varian>.json`: `NAMA_APLIKASI` dan `ALAMAT_DESA` (alamat situs OpenSID desa, mis. `https://mengwitani.desa.id`).
3. Ikon: letakkan mipmap ikon di `android/app/src/<varian>/res/` (bisa dibuat dengan `flutter_launcher_icons`).
4. Firebase: daftarkan aplikasi Android dengan package id varian, lalu simpan `google-services.json` di `android/app/src/<varian>/`.

Varian baru: tambah blok di `productFlavors`, berkas `varian/<nama>.json`, dan nama varian di langkah build `.github/workflows/apk.yml`.

## Kunci tanda tangan rilis

APK dari GitHub Actions ditandatangani kunci rilis bila 4 *repository secret* berikut diisi
(Settings → Secrets and variables → Actions). Tanpa itu, APK memakai kunci debug yang berbeda
tiap build, sehingga warga harus menghapus aplikasi sebelum memasang versi baru.

1. Buat kunci sekali saja di komputer yang ada Java (mis. bawaan Android Studio):

   ```
   keytool -genkeypair -v -keystore satima-rilis.jks -alias satima -keyalg RSA -keysize 4096 -validity 10950
   ```

   Simpan `satima-rilis.jks` dan sandinya di tempat aman. Bila hilang, aplikasi warga tidak bisa diperbarui.
2. Ubah kunci menjadi teks base64:
   - Windows (PowerShell): `[Convert]::ToBase64String([IO.File]::ReadAllBytes("satima-rilis.jks")) | Set-Clipboard`
   - Linux/macOS: `base64 -w0 satima-rilis.jks`
3. Isi secret:

   | Name | Isi |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | teks base64 dari langkah 2 |
   | `ANDROID_KEYSTORE_PASSWORD` | sandi keystore |
   | `ANDROID_KEY_ALIAS` | `satima` |
   | `ANDROID_KEY_PASSWORD` | sandi kunci (sama bila tidak dibedakan) |

Untuk membangun rilis di komputer sendiri, buat `android/key.properties` (tidak ikut git):

```
storeFile=C:/jalur/ke/satima-rilis.jks
storePassword=...
keyAlias=satima
keyPassword=...
```
