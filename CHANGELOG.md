# Changelog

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
