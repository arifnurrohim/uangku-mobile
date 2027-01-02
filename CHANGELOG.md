# Changelog

## [0.2.9] - 2027-01-02

### Fixed

- Kolom pencarian di Riwayat tidak lagi kehilangan fokus atau menutup keyboard
  saat mengetik karakter pertama.

### Changed

- Versi aplikasi menjadi `0.2.9+11`.

## [0.2.8] - 2027-01-02

### Added

- Menu **Tentang UangKu** kini memeriksa rilis terbaru di GitHub, menampilkan
  catatan rilis, dan membuka APK yang sesuai dengan arsitektur perangkat.

### Changed

- Saat modul Kendaraan diaktifkan di Pengaturan, menu Kendaraan dipindah ke
  tab bawah. Label tab **Lainnya** diganti menjadi **Pengaturan**.
- Pencarian di Riwayat kini mencakup semua periode, bukan hanya bulan yang
  sedang dipilih. Pemilih periode disembunyikan saat pencarian aktif.
- Label jenis kendaraan, bahan bakar, dan jenis biaya kendaraan kini ikut
  diterjemahkan saat bahasa Inggris dipilih.
- Versi aplikasi menjadi `0.2.8+10`.

## [0.2.7] - 2027-01-01

### Added

- Level tangki setelah isi pada form transaksi bahan bakar kini memakai
  satuan liter sesuai kapasitas tangki kendaraan, dengan slider dan input
  angka manual yang tersinkron. Nilai liter dikonversi ke persen untuk
  disimpan dan tetap kompatibel dengan API.
- Riwayat biaya kendaraan menampilkan level tangki dalam liter bila kapasitas
  tangki tersedia, atau persen bila belum diatur.

### Changed

- Kapasitas tangki kendaraan perlu diatur sebelum mencatat level tangki bahan
  bakar dalam liter; form menampilkan petunjuk jika kapasitas belum diisi.
- Transaksi baru disimpan lokal tanpa memicu sinkron otomatis. Perubahan
  dikirim saat sinkron berikutnya, misalnya lewat tombol sinkron, pull to
  refresh, atau jadwal sinkron.
- Sinkronisasi mengikuti perubahan web UangKu 0.8.1–0.8.2.
- Versi aplikasi menjadi `0.2.7+9`.

## [0.2.6] - 2026-12-15

### Added

- Nominal cepat transaksi kini dapat dikelola per akun, maksimal 12 nominal.
  Bawaan akun baru: `25.000`, `50.000`, `100.000`, dan `250.000`.
- Tombol kalkulator pada input nominal transaksi dan anggaran. Kalkulator
  mendukung `+`, `−`, `×`, `÷`, desimal, dan tanda negatif.
- Nominal cepat tampil sebagai tombol di formulir transaksi baru dan edit.

### Changed

- Sinkronisasi pengaturan mobile mengikuti `quickAmounts` dari web UangKu
  0.7.x. Perubahan nominal cepat dari web ikut masuk ke perangkat.
- Versi aplikasi menjadi `0.2.6+8`.

### Fixed

- Kartu **Anggaran bulan ini** dan progres anggaran kategori di Ringkasan
  ikut disembunyikan saat modul Anggaran dinonaktifkan.

## [0.2.5] - 2026-12-12

### Changed

- Menu **Logout** dipindahkan dari halaman Pengaturan ke tab **Lainnya**, tepat
  di bawah **Tentang UangKu**. Dialog konfirmasi keluar tetap dipertahankan.
- Versi aplikasi menjadi `0.2.5+7`.

## [0.2.4] - 2026-12-12

### Added

- Pilihan **emoji kategori** di samping ikon dasar, termasuk emoji kustom yang
  sudah tersimpan. Emoji dirender lokal tanpa layanan eksternal.
- Ringkasan **rata-rata konsumsi** dan **konsumsi terakhir** kendaraan dalam
  L/100km, memakai level tangki bila tersedia dan fallback full-to-full.
- **Pengingat perawatan oli** berdasarkan interval kilometer dan bulan.

### Changed

- Default akun baru mengikuti web 0.6.1: tombol tambah transaksi floating
  kanan, modul anggaran nonaktif, waktu transaksi nonaktif, kendaraan
  nonaktif, periode fiskal tanggal 1, dan bahasa Indonesia.
- Tema bawaan perangkat baru menjadi **Catppuccin Mocha**; tema yang sudah
  tersimpan tetap dipertahankan.
- Versi aplikasi menjadi `0.2.4+6`.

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
