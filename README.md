# MoneyNote – Aplikasi Pencatatan Keuangan Pribadi

MoneyNote adalah aplikasi pencatatan keuangan pribadi berbasis Flutter yang dirancang untuk membantu pengguna mengelola pemasukan, pengeluaran, saldo, dan anggaran bulanan dengan lebih mudah dan teratur.

Aplikasi ini menggunakan tampilan yang sederhana, modern, dan didominasi warna biru agar nyaman digunakan.

## Fitur Aplikasi

- **Registrasi dan Login:** Pengguna dapat membuat akun dan masuk menggunakan email serta password.
- **Lupa Password:** Pengguna dapat melakukan pemulihan password menggunakan PIN pemulihan.
- **Dashboard:** Menampilkan informasi saldo dan ringkasan keuangan.
- **Transaksi:** Menambahkan, melihat, mengubah, dan menghapus transaksi pemasukan maupun pengeluaran.
- **Kategori:** Mengelola kategori transaksi sesuai kebutuhan.
- **Anggaran Bulanan:** Mengatur anggaran berdasarkan kategori dan periode bulanan.
- **Riwayat Transaksi:** Melihat catatan transaksi berdasarkan bulan.
- **Riwayat Anggaran:** Melihat anggaran berdasarkan periode bulanan.
- **Statistik:** Menampilkan ringkasan dan visualisasi kondisi keuangan.
- **Profil:** Mengelola informasi profil dan pilihan avatar.
- **Notifikasi dan Pengingat:** Menyediakan pengaturan pengingat serta notifikasi terkait anggaran.

## Teknologi yang Digunakan

- Flutter
- Dart
- SQLite
- Provider (State Management)
- Git dan GitHub
- GitHub Actions

## Penyimpanan Data

MoneyNote menggunakan database SQLite untuk menyimpan data secara lokal pada perangkat atau platform yang digunakan.

Data akun, profil, transaksi, kategori, dan anggaran disimpan secara lokal. Aplikasi tidak menggunakan sinkronisasi cloud antarperangkat.

## Cara Menjalankan Aplikasi

Pastikan Flutter SDK dan perangkat pendukung telah terpasang.

1. Clone repository:

   git clone https://github.com/rizkywahyusaputri02-svg/uas-pemrogramanmobile-701240079-moneynote.git

2. Masuk ke folder proyek:

   cd uas-pemrogramanmobile-701240079-moneynote

3. Instal dependensi:

   flutter pub get

4. Jalankan aplikasi:

   flutter run

## Pengujian

Pengujian aplikasi dapat dilakukan menggunakan perintah:

flutter analyze
flutter test


## Build APK

MoneyNote menggunakan GitHub Actions untuk membangun aplikasi Android dalam format APK.

Langkah mendapatkan APK:

1. Buka repository GitHub MoneyNote.
2. Pilih menu **Actions**.
3. Pilih workflow **Build MoneyNote APK**.
4. Buka proses build yang berhasil.
5. Unduh file pada bagian **Artifacts**.

## Repository

[GitHub – MoneyNote](https://github.com/rizkywahyusaputri02-svg/uas-pemrogramanmobile-701240079-moneynote)

## Pengembang

**Rizky Wahyu Saputri**

Program Studi Sistem Informasi
Kelas 5C – Sistem Informasi

Proyek ini dibuat untuk memenuhi tugas Ujian Akhir Semester (UAS) mata kuliah Pemrograman Mobile.