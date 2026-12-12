# Changelog

## [0.2.3] - 2026-12-12

### Added

- Tombol **Coba akun demo** di halaman masuk. Aplikasi membuat akun demo baru
  di server, langsung masuk, dan menarik data contoh tanpa perlu username atau
  kata sandi.
- Penanda akun demo di halaman Lainnya dan Pengaturan, termasuk informasi bahwa
  data demo direset otomatis setelah 24 jam.

### Changed

- Versi aplikasi menjadi `0.2.3+5`.

## [0.2.2] - 2026-12-11

### Added

- Pilihan bahasa **Indonesia/English**; label UI, dialog, validasi, tombol, dan
  format tanggal mengikuti bahasa yang dipilih.
- Toggle fitur **Anggaran**; menu Anggaran disembunyikan dari navigasi saat nonaktif.
- Toggle fitur **Kendaraan** di Pengaturan.
- Modul kendaraan: daftar, tambah, edit, hapus, detail kendaraan, ringkasan
  biaya/BBM/odometer, dan penghubung kategori ke kendaraan.
- Kolom kendaraan pada form transaksi: jenis biaya, odometer, liter BBM, dan
  level tangki.
- Sinkronisasi kendaraan, penghubung kategori-kendaraan, serta field kendaraan
  pada transaksi.
- Label kendaraan pada riwayat dan transaksi terbaru.

### Changed

- Sinkronisasi settings sekarang mengirim `budgetEnabled`, `vehicleEnabled`,
  dan `language`.
- Skema database lokal naik ke versi 2 dengan migrasi kolom kendaraan.
- Versi aplikasi menjadi `0.2.2+4`.

## [0.2.1] - 2026-12-11

### Added

- Tema **Catppuccin** Mocha dengan aksen Lavender di halaman Pengaturan.
- Jadwal sinkron **Tiap hari** selain saat dibuka, tiap jam, dan tiap minggu.

### Changed

- Versi aplikasi menjadi `0.2.1+3`.

## [0.2.0] - 2026-12-11

### Added

- Pengaturan input waktu transaksi; kolom waktu disembunyikan pada transaksi
  baru saat fitur nonaktif.
- Pengaturan posisi tombol tambah transaksi: header, kiri, atau kanan.
- Pengaturan fitur dan posisi tombol disinkronkan dengan API UangKu.

### Changed

- Logout hanya tersedia di halaman Pengaturan dengan dialog Ya/Tidak.
- Build APK sekarang memakai `--split-per-abi` untuk arm32 dan arm64 saja.
- Versi aplikasi menjadi `0.2.0+2`.

### Fixed

- Sinkronisasi snapshot membaca `transactionTimeEnabled` dan
  `addButtonPosition` dari server.

## [0.1.0] - 2026-12-09

### Added

- Aplikasi Android offline-first untuk mencatat pemasukan, pengeluaran, anggaran, dan kategori.
- Sinkronisasi otomatis saat aplikasi dibuka, setiap jam, atau setiap minggu.
- Login dan pendaftaran akun melalui API UangKu.
- Grafik 6/12 bulan, proporsi pengeluaran, dan peringatan overspending.
- Ekspor/impor CSV, tema terang/gelap, dan pengaturan periode fiskal 1–31.

### Changed

- Nama paket Android menjadi `app.arifnurrohim.uangku`.
- Ikon aplikasi memakai ikon Material `account_balance_wallet` dengan adaptive icon.

### Fixed

- Build Termux memakai salinan proyek di `$HOME` dan override `aapt2` hanya untuk lingkungan Termux.
- Konfigurasi signing release dibaca dari environment dan tidak disimpan di repositori.
