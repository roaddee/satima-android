/// Identitas aplikasi per varian (flavor), diisi saat build lewat `--dart-define-from-file=varian/<nama>.json`.
///
/// Varian `global` (bawaan): nama "Pintu Desa", warga memilih desanya sendiri. Varian desa (mis. `kekeran`): nama merek
/// desa dan alamat server terkunci, jadi langkah "pilih desa" dilewati dan tombol "Ganti desa" disembunyikan.
class Varian {
  const Varian._();

  /// Nama aplikasi yang tampil di layar (judul, sambutan, pesan izin).
  static const namaAplikasi = String.fromEnvironment('NAMA_APLIKASI', defaultValue: 'Pintu Desa');

  /// Alamat situs OpenSID desa (mis. `https://kekeran.desa.id`). Kosong = pengguna memilih desa.
  static const alamatDesa = String.fromEnvironment('ALAMAT_DESA');

  static bool get desaTetap => alamatDesa.trim().isNotEmpty;
}
