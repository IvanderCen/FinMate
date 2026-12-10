# Test FinMate

Jalankan dari root proyek:

    flutter pub get
    flutter test

Satu file saja:

    flutter test test/services/saving_goal_service_test.dart

Tidak ada paket baru: hanya `flutter_test` (sudah ada di pubspec).
Dependensi Firebase diganti fake buatan sendiri di `test/helpers/fakes.dart`.

## Isi
- models/    : toMap/fromDoc, getter, nilai bawaan
- services/  : rumus saldo, validasi & aturan saldo (tabungan, transaksi,
               saldo awal), auth + pesan error, budget, kategori bawaan,
               analisis bulanan, pengaturan notifikasi
- widgets/   : form, navbar, grafik, AppImage, StatusPopup, SplashScreen

## Perubahan kecil di lib yang dibutuhkan test
Parameter opsional (nilai bawaan tidak berubah, perilaku aplikasi sama):
- TransactionService(reminder:)
- LoginPage / RegisterPage / LupaPasswordPage(auth:)
- OnboardingPage(userService:)
- TargetPage(service:)
- RiwayatTransaksi(transactionService:, categoryService:, goalService:)
- AnalisisPage(transactionService:, categoryService:, budgetService:)
- TambahTransaksi(categoryService:, transactionService:)
- UbahPasswordPage(auth:)
- KontakPage(auth:, support:)
- PengaturanPage(authService:, userService:)

## Belum tercakup
- Beranda (HomePage) dan Profil (ProfileScreen): memakai FirebaseAuth /
  FirebaseFirestore.instance langsung di dalam halaman.
- Di PengaturanPage: Reset Data Keuangan dan Hapus Akun (langsung ke Firestore
  dan FirebaseAuth).
- SupportService jalur berhasil, UserRepository.touchLastActive, dan
  PresenceService.mulai/online/offline (butuh Firebase / Realtime Database).
- Dialog pilih kategori/tanggal pada TambahTransaksi, sheet budget pada
  AnalisisPage.

## Tambahan: dialog Target, HomePage, ProfileScreen, repositories

- `screens/target_page_test.dart` – dialog tambah/edit target, tambah tabungan, detail, hapus.
- `screens/home_page_test.dart`, `screens/profile_screen_test.dart` – memakai injeksi
  opsional (`photoStream`, `profileStream`, service) sehingga tanpa Firebase.
- `repositories/firestore_repositories_test.dart` – butuh `fake_cloud_firestore`:

      flutter pub add --dev fake_cloud_firestore

  Jika `pub` menolak karena bentrok versi dengan `cloud_firestore`, hapus folder
  `test/repositories/` (test lain tidak terpengaruh).
