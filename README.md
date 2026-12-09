# UangKu Mobile

Aplikasi Android offline-first untuk UangKu. Data disimpan di SQLite lokal,
lalu disinkronkan ke server PHP/SQLite lewat token API.

- Package Android: `app.arifnurrohim.uangku`
- Versi saat ini: `0.1.0`
- Unduhan APK: [GitHub Releases](https://github.com/arifnurrohim/uangku-mobile/releases)

## Fitur

- Login, daftar akun baru, dan pengaturan URL server.
- Ringkasan, pemasukan, pengeluaran, dan saldo per periode fiskal 1–31.
- Riwayat dengan pencarian, filter jenis, dan filter kategori.
- Grafik 6/12 bulan dan proporsi pengeluaran per kategori.
- Anggaran per kategori dan peringatan overspending.
- Kelola kategori, ikon, dan warna.
- Ekspor CSV lewat share sheet, impor CSV dengan tempel teks.
- Sinkron otomatis saat aplikasi dibuka, tiap jam, atau tiap minggu.
- Tema terang/gelap/sistem.

## Build APK

Di Termux:

```sh
bash build-apk.sh
```

Script menyalin proyek ke `$HOME` karena `/storage` tidak mendukung `exec`,
memakai environment signing dari `env_uangku`, lalu menyalin hasil ke
`uangku-release.apk`.

Prasyarat:

- Flutter SDK dan Android SDK sudah dikonfigurasi.
- `env_uangku` berisi `KEY_ALIAS`, `KEYSTORE`, `STORE_PASS`, `KEY_PASS`.
- `release.keystore` ada di root proyek.
- Untuk Termux: `llvm-strip`/`llvm-objcopy` tersedia dari paket LLVM.

`env_uangku` dan `release.keystore` tidak boleh di-commit.

## API

Default server: `https://uangku.arifnurrohim.my.id/api/index.php`.

Mobile memakai `POST auth/token` untuk mendapatkan Bearer token, lalu
`GET sync` untuk snapshot. Perubahan offline dikirim sebagai operasi transaksi,
kategori, anggaran, dan settings sebelum snapshot ditarik.

## Instalasi

1. Unduh APK terbaru dari halaman Releases.
2. Izinkan instalasi aplikasi dari sumber tidak dikenal jika diminta.
3. Pasang APK. Karena package berubah dari versi lama, aplikasi dapat terpasang
   berdampingan; uninstall versi lama jika ingin menggantinya sepenuhnya.

APK ditandatangani dengan release key dan disertai file `.sha256`.

## Rilis

Tag dengan format `v0.1.0` akan memicu workflow Release untuk membangun APK
signed, membuat checksum SHA-256, lalu menerbitkan GitHub Release. Workflow
membutuhkan secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, dan
`KEY_PASSWORD`.
