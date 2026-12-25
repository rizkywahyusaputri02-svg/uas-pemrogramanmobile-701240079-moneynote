# MoneyNote

**MoneyNote** adalah aplikasi pencatatan keuangan pribadi berbasis Flutter yang membantu pengguna mengelola pemasukan, pengeluaran, dan anggaran bulanan dengan lebih mudah dan teratur.

Aplikasi ini dikembangkan sebagai proyek Ujian Akhir Semester (UAS) mata kuliah Pemrograman Mobile.

## Fitur Aplikasi

- **Registrasi dan Login:** Membuat akun dan masuk ke aplikasi.
- **Pemulihan Kata Sandi:** Mengatur ulang kata sandi menggunakan PIN pemulihan.
- **Dashboard:** Menampilkan ringkasan kondisi keuangan pengguna.
- **Manajemen Transaksi:** Menambahkan, mengubah, menghapus, dan melihat transaksi pemasukan maupun pengeluaran.
- **Manajemen Kategori:** Mengelola kategori transaksi sesuai kebutuhan.
- **Anggaran Bulanan:** Membuat dan memantau batas anggaran berdasarkan kategori.
- **Riwayat Bulanan:** Melihat riwayat transaksi dan anggaran berdasarkan bulan.
- **Statistik Keuangan:** Menampilkan ringkasan dan informasi statistik keuangan.
- **Profil Pengguna:** Mengelola informasi profil dan pilihan avatar.
- **Pengingat dan Notifikasi:** Mendukung pengingat serta pemberitahuan terkait pengelolaan keuangan.

## Teknologi yang Digunakan

| Teknologi | Kegunaan |
|---|---|
| Flutter | Framework pengembangan aplikasi |
| Dart | Bahasa pemrograman |
| SQLite (`sqflite`) | Penyimpanan data lokal |
| Provider | Pengelolaan state aplikasi |
| Intl | Format tanggal dan mata uang |
| BCrypt | Pengamanan kata sandi |
| UUID | Pembuatan ID unik |
| Flutter Local Notifications | Notifikasi lokal |
| Timezone | Pengaturan zona waktu notifikasi |
| Image Picker | Pemilihan gambar |
| Git dan GitHub | Pengelolaan versi kode |
| GitHub Actions | Otomatisasi build APK |

## Penyimpanan Data

MoneyNote menggunakan database SQLite untuk menyimpan data secara lokal. Data akun, transaksi, kategori, dan anggaran tersimpan pada perangkat atau platform tempat aplikasi digunakan.

Aplikasi ini tidak menggunakan sinkronisasi cloud, sehingga data pada satu perangkat tidak otomatis tersinkronisasi dengan perangkat lainnya.

## Screenshot Aplikasi

### 1. Halaman Beranda

![Halaman Beranda](screenshots/beranda.jpeg)

### 2. Halaman Transaksi

![Halaman Transaksi](screenshots/transaksi.jpeg)

### 3. Halaman Anggaran

![Halaman Anggaran](screenshots/anggaran.jpeg)

### 4. Halaman Statistik

![Halaman Statistik](screenshots/statistik.jpeg)

### 5. Halaman Profil

![Halaman Profil](screenshots/profil.jpeg)

## Cara Menjalankan Aplikasi

Pastikan Flutter dan Git sudah terpasang pada komputer.

1. Clone repository:

   ```bash
   git clone https://github.com/rizkywahyusaputri02-svg/uas-pemrogramanmobile-701240079-moneynote.git
   ```

2. Masuk ke folder proyek:

   ```bash
   cd uas-pemrogramanmobile-701240079-moneynote
   ```

3. Unduh dependency:

   ```bash
   flutter pub get
   ```

4. Jalankan aplikasi:

   ```bash
   flutter run
   ```

## Pengujian

Pengujian dan pemeriksaan kode dilakukan menggunakan perintah Flutter berikut:

```bash
flutter analyze
flutter test
```

Hasil pemeriksaan terakhir:

- `flutter analyze`: Tidak ditemukan masalah analisis kode.
- `flutter test`: Satu pengujian otomatis berhasil dijalankan.

Aplikasi juga telah dipasang dan proses login telah dicoba pada perangkat Android.

## Build APK

Aplikasi MoneyNote telah dibuat dalam versi APK release. Proses build juga didukung oleh GitHub Actions untuk membantu otomatisasi pembuatan APK.

File APK versi 1.0.0 dapat diunduh melalui halaman GitHub Releases berikut:

[**Download APK MoneyNote v1.0.0**](https://github.com/rizkywahyusaputri02-svg/uas-pemrogramanmobile-701240079-moneynote/releases/latest)

## Video Demonstrasi

Tautan video demonstrasi aplikasi akan ditambahkan setelah video selesai dibuat dan diunggah.

## Informasi Pengembang

| Keterangan | Identitas |
|---|---|
| Nama | Rizky Wahyu Saputri |
| NIM | 701240079 |
| Kelas | 5C - Sistem Informasi |
| Mata Kuliah | Pemrograman Mobile |
| Proyek | Ujian Akhir Semester (UAS) |
| Nama Aplikasi | MoneyNote |

## Repository

Source code aplikasi MoneyNote dapat dilihat melalui GitHub:

[**GitHub Repository - MoneyNote**](https://github.com/rizkywahyusaputri02-svg/uas-pemrogramanmobile-701240079-moneynote)

## Video Demonstrasi

Video penjelasan dan demonstrasi aplikasi MoneyNote dapat ditonton melalui tautan berikut:

[Video Penjelasan Aplikasi MoneyNote](https://youtu.be/U87iawibmlc?is=hNP0Vxfec25jc_TZ)