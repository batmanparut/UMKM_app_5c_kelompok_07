# Arus (Flutter)

Aplikasi pencatatan arus kas, awalnya project web FinTrack (PHP + MySQL/XAMPP).
Semua data sekarang disimpan **lokal di HP** memakai SQLite — tidak perlu XAMPP, server, atau internet.

## Fitur
- Registrasi & login akun lokal (password di-hash SHA-256 + salt, sesi tersimpan sampai logout)
- **Dashboard**: saldo akhir, pemasukan & pengeluaran bulan ini, net profit,
  grafik saldo 6 bulan terakhir (data asli, bukan dummy), grafik donat distribusi pengeluaran, transaksi terbaru
- **Transaksi**: saldo bersih + tambah pemasukan / pengeluaran (kategori sama seperti versi web)
- **Riwayat** (baru): daftar transaksi per bulan, filter masuk/keluar, ketuk untuk ubah, geser ke kiri untuk hapus
- **Unduh data** (ikon unduh di halaman Riwayat): ekspor transaksi ke Excel (.xlsx, dengan lembar Ringkasan) atau CSV,
  untuk bulan yang dipilih atau semua data. Chrome: diunduh browser; Windows: masuk folder Downloads;
  Android/iOS: lewat menu bagikan/simpan.
- Logout benar-benar menghapus sesi

## Menjalankan di PC (untuk merancang fitur)
Sekali saja, di terminal folder ini:
```
flutter create --org com.fintrack --project-name fintrack_mobile --platforms web,windows,android .
flutter pub get
dart run sqflite_common_ffi_web:setup
```
Lalu jalankan di Chrome (tidak perlu install apa-apa lagi):
```
flutter run -d chrome --web-port 8080
```
`--web-port 8080` penting: data tersimpan di browser per alamat, jadi port harus selalu sama agar data tidak "hilang".

Atau sebagai aplikasi Windows (butuh Visual Studio 2022 + workload "Desktop development with C++"):
```
flutter run -d windows
```

Saat aplikasi berjalan, tekan `r` di terminal untuk hot reload setelah mengubah kode.

## Cara menjalankan di HP (nanti)
1. Install Flutter: https://docs.flutter.dev/get-started/install/windows (beserta Android Studio / Android SDK).
2. Buka terminal (CMD/PowerShell) di folder ini, lalu jalankan:

   ```
   flutter create --org com.fintrack --project-name fintrack_mobile --platforms android,ios .
   flutter pub get
   flutter run
   ```

   Perintah `flutter create .` hanya menambahkan folder `android/` dan `ios/` yang belum ada;
   kode di `lib/` tidak akan ditimpa.

3. Untuk membuat file APK yang bisa dipasang di HP:

   ```
   flutter build apk --release
   ```

   Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Struktur
```
lib/
  main.dart                 titik masuk aplikasi
  theme.dart                warna & gaya (mengikuti tampilan web lama)
  db/database_helper.dart   database SQLite (tabel admin, pemasukan, pengeluaran)
  db/transaksi.dart         model transaksi & daftar kategori
  services/auth_service.dart  login / register / logout
  pages/                    login, register, dashboard, transaksi, riwayat
  widgets/                  komponen kartu, daftar, form transaksi
```

## Padanan dengan versi web
| Web (PHP)        | Mobile (Flutter)                  |
|------------------|-----------------------------------|
| config.php       | db/database_helper.dart (SQLite)  |
| auth.php, login.php | pages/login_page.dart          |
| register.php     | pages/register_page.dart          |
| logout.php       | tombol Logout di bar atas         |
| dashboard.php    | pages/dashboard_page.dart         |
| index.php        | pages/transaksi_page.dart         |
| —                | pages/riwayat_page.dart (baru)    |
