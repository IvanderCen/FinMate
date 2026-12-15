# FinMate – Personal Finance Tracker

Aplikasi pengelolaan keuangan pribadi untuk mahasiswa, dibangun dengan Flutter dan Firebase, untuk mencatat uang masuk dan keluar, mengatur budget, dan menabung dengan target yang jelas.

## Daftar Isi

- [Deskripsi Proyek](#deskripsi-proyek)
- [Fitur](#fitur)
- [Teknologi](#teknologi)
- [Cara Instal dan Menjalankan](#cara-instal-dan-menjalankan)
- [Cara Menggunakan](#cara-menggunakan)
- [Struktur Folder](#struktur-folder)
- [Kualitas Kode](#kualitas-kode)
- [Keamanan](#keamanan)
- [Build Rilis](#build-rilis)
- [Kontributor](#kontributor)

## Deskripsi Proyek

Banyak mahasiswa kesulitan melacak ke mana uang sakunya pergi sampai uang habis sebelum akhir bulan. FinMate dibuat untuk menjawab masalah itu. Aplikasi ini membantu pengguna:

- mencatat pemasukan dan pengeluaran dengan cepat, termasuk memilah pengeluaran sebagai **Kebutuhan** atau **Keinginan**,
- memantau saldo dan batas budget per kategori setiap bulan,
- membuat target tabungan dan melihat progresnya,
- membaca ringkasan keuangan lewat grafik bulanan.

**Mengapa Flutter dan Firebase?**

- **Flutter** menghasilkan satu basis kode dengan tampilan konsisten dan cukup ringan untuk perangkat Android mahasiswa.
- **Firebase Authentication** menangani login dengan aman tanpa membangun server sendiri.
- **Cloud Firestore** menyimpan data per pengguna dan menyinkronkannya secara langsung. Aturan keamanannya bisa dibatasi per akun.
- **Firebase Realtime Database** dipakai untuk status online pengguna karena mendukung deteksi koneksi terputus (`onDisconnect`).
- **Pengujian tanpa Firebase asli:** repository dan service dirancang agar dependensinya bisa diganti fake, sehingga ratusan test berjalan cepat tanpa internet.

## Fitur

- **Akun**: registrasi, login, lupa password, ubah password, dan edit profil beserta foto.
- **Saldo awal**: diisi saat pertama kali masuk (onboarding) dan bisa diubah di Pengaturan.
- **Beranda**: ringkasan saldo, pemasukan, pengeluaran, dan transaksi terbaru.
- **Catat transaksi**: pemasukan dan pengeluaran dengan kategori, catatan, dan penanda Kebutuhan atau Keinginan. Nominal diisi lewat keypad khusus dengan format rupiah Indonesia, tombol "000", dan terbilang langsung.
- **Riwayat**: daftar transaksi dan catatan tabungan, dengan filter kategori, pencarian, ubah, dan hapus.
- **Analisis keuangan**: tab Rangkuman, Budget, dan Need vs Wants, dengan grafik donat dan batang per bulan.
- **Budget bulanan**: batas pengeluaran per kategori beserta pemantauan pemakaiannya.
- **Target tabungan**: membuat target, menambah tabungan, dan memantau progresnya.
- **Notifikasi**: pengingat dan pemberitahuan di dalam aplikasi dengan pengaturan yang bisa disesuaikan.
- **Pengaturan dan bantuan**: reset data keuangan, hapus akun, bantuan, kontak, dan tentang aplikasi.
- **Aksesibilitas**: label pembaca layar (TalkBack), area sentuh minimal 48 dp, dan tampilan tetap utuh pada ukuran font terbesar.

## Teknologi

| Bagian | Yang dipakai |
| --- | --- |
| Framework | Flutter 3.47.7 dan Dart ^3.13.5 |
| Autentikasi | `firebase_auth` |
| Basis data | `cloud_firestore` (transaksi, budget, target tabungan, pengaduan, pengguna) |
| Status online | Firebase Realtime Database (`status/{uid}`) |
| Inisialisasi | `firebase_core` |
| Penyimpanan lokal | `shared_preferences` |
| Tipografi | `google_fonts` |
| Pengujian | `flutter_test` dan `fake_cloud_firestore` |

## Cara Instal dan Menjalankan

### Prasyarat

- Flutter SDK 3.47.7 atau yang kompatibel (Dart ^3.13.5).
- Android Studio atau VS Code dengan plugin Flutter.
- Perangkat Android atau emulator.
- Proyek Firebase dengan **Authentication (Email/Password)**, **Cloud Firestore**, dan **Realtime Database** aktif.
- Koneksi internet saat pertama kali membangun (Gradle mengunduh komponen Flutter).

### Langkah

1. Ambil kode dan masuk ke folder proyek.

   ```
   git clone <url-repositori>
   cd FinMate
   ```

2. Pasang dependensi.

   ```
   flutter pub get
   ```

3. Jalankan aplikasi.

   ```
   flutter run
   ```

   Aplikasi langsung terhubung ke proyek Firebase yang konfigurasinya sudah ada di repositori. Data yang dibuat saat mencoba aplikasi tersimpan di proyek tersebut, jadi gunakan akun dan data uji.

### Memakai proyek Firebase sendiri (opsional)

Untuk memakai proyek Firebase sendiri, aktifkan **Authentication (Email/Password)**, **Cloud Firestore**, dan **Realtime Database**, lalu jalankan:

```
dart pub global activate flutterfire_cli
flutterfire configure
```

Perintah ini menimpa `lib/firebase_options.dart`. Pastikan `android/app/google-services.json` juga diganti. Setelah itu publikasikan aturan keamanan `firestore.rules` lewat Firebase Console (Firestore Database, tab Rules, lalu Publish) atau lewat terminal:

```
firebase deploy --only firestore:rules
```

## Cara Menggunakan

Alur singkat penggunaan aplikasi:

1. **Daftar dan masuk.** Buat akun lewat halaman Registrasi, lalu login. Aplikasi ini tidak menyediakan akun demo bawaan, jadi buat akun sendiri.
2. **Isi saldo awal.** Pada onboarding, ketuk kolom nominal untuk membuka keypad, ketik saldo, lalu simpan.
3. **Catat transaksi.** Ketuk tombol **+** di tengah navbar, pilih Pemasukan atau Pengeluaran, ketuk nominal untuk membuka keypad, pilih kategori, lalu simpan.
4. **Lihat riwayat.** Buka tab Riwayat untuk memfilter, mencari, mengubah, atau menghapus transaksi.
5. **Atur budget.** Di tab Analisis, buka Budget, lalu pilih **Atur Budget** untuk menentukan batas per kategori.
6. **Buat target tabungan.** Di tab Target, buat target baru dan tambahkan tabungan secara berkala.


## Struktur Folder

```
FinMate/
├── lib/
│   ├── main.dart               titik masuk aplikasi
│   ├── firebase_options.dart   konfigurasi Firebase
│   ├── models/                 model data (transaksi, kategori, budget, target, notifikasi, dll.)
│   ├── repositories/           akses ke Firestore dan Firebase Auth
│   ├── services/               logika bisnis (saldo, analisis, budget, notifikasi, pengingat)
│   ├── screens/                halaman aplikasi (beranda, riwayat, analisis, target, profil, dll.)
│   ├── widgets/                komponen bersama (keypad nominal, tab pil, grafik, navbar, popup)
│   └── utils/                  format rupiah, terbilang, dan pengolah foto
├── test/                       unit test, widget test, dan helper
├── security/                   skrip pengujian keamanan MASVS-lite (PowerShell)
├── firestore.rules             aturan keamanan Cloud Firestore
├── android/                    proyek Android
└── pubspec.yaml                dependensi dan aset
```

Alur data: `screens` memanggil `services`, `services` memanggil `repositories`, dan `repositories` berhubungan dengan Firebase. Pemisahan ini membuat sebagian besar logika dapat diuji tanpa Firebase asli.

## Kualitas Kode

Perintah yang dijalankan dari root proyek:

```
dart format lib test
flutter analyze
flutter test
flutter test --coverage
```

- `flutter analyze` ditargetkan menampilkan "No issues found!".
- Terdapat lebih dari 440 test (model, repository, service, widget, dan halaman) dengan cakupan sekitar 79% baris pada pengukuran terakhir. Angka terbaru ada di `coverage/lcov.info` setelah `flutter test --coverage`.
- Dependensi Firebase diganti fake buatan sendiri (`test/helpers/`), sehingga test tidak membutuhkan internet.
- Menjalankan satu berkas saja, contohnya: `flutter test test/services/saving_goal_service_test.dart`.

Isi folder `test/`:

| Folder | Yang diuji |
| --- | --- |
| `models/` | konversi data, getter, dan nilai bawaan |
| `repositories/` | operasi Firestore dengan `fake_cloud_firestore` |
| `services/` | rumus saldo, validasi, budget, analisis bulanan, notifikasi, autentikasi |
| `screens/` | alur halaman: login, registrasi, onboarding, transaksi, riwayat, analisis, target, pengaturan |
| `widgets/` | keypad nominal, kolom uang, tab pil, navbar, grafik, popup, serta aksesibilitas dan font terbesar |
| `helpers/` | fake, pembangun data uji, dan fungsi bantu bersama |


## Keamanan

Backend diuji dengan pendekatan MASVS-lite lewat skrip `security/test_masvs_security.ps1`. Skrip bertindak sebagai penyerang melalui REST API Firebase dan memeriksa apakah aturan keamanan menolak permintaan yang seharusnya ditolak.

Cakupan pengujian:

- Autentikasi: password salah dan token palsu.
- Akses tanpa login ke Firestore dan Realtime Database.
- IDOR: pengguna A membaca, mengubah, dan menghapus data pengguna B.
- Spoofing: pengguna A membuat data atas nama pengguna B.
- Pengambilalihan data dengan mengubah `user_id`.
- Validasi nominal transaksi (negatif, nol, dan bertipe string).

Skrip memakai kontrol positif (permintaan sah yang harus berhasil), sehingga penolakan benar-benar berarti aturan bekerja dan bukan karena format permintaan salah. Skrip membuat satu akun uji sementara dan menghapusnya di akhir.

Cara menjalankan dari PowerShell, dengan kredensial diisi lewat variabel lingkungan:

```
$env:FINMATE_API_KEY  = "<API key Firebase>"
$env:FINMATE_EMAIL    = "<email akun uji>"
$env:FINMATE_PASSWORD = "<password akun uji>"
.\security\test_masvs_security.ps1
```

## Build Rilis

APK untuk diuji atau dikumpulkan:

```
flutter build apk --release
```

Android App Bundle untuk Play Store:

```
flutter build appbundle --release
```

Berkas hasil build ada di `build/app/outputs/`.


## Kontributor

**FINMATE – PERSONAL FINANCE TRACKER**
Aplikasi Pengelolaan Keuangan Pribadi untuk Mahasiswa

**KELOMPOK 5**

| Nama | NIM |
| --- | --- |
| Ivander Cen | 2501020052 |
| M. Farizqi Fahmi | 2501020083 |
| Ria Ayunani | 2401020093 |
| Ivone Purba | 2401020102 |
| Nur Indah Sari | 2401020080 |
| Muhammad Januar Akbar | 2501020051 |

**Referensi**

- [Dokumentasi Flutter](https://docs.flutter.dev)
- [Dokumentasi Firebase](https://firebase.google.com/docs)
- [Pengujian Flutter](https://docs.flutter.dev/testing/overview)
- [OWASP MASVS](https://mas.owasp.org/MASVS/)
