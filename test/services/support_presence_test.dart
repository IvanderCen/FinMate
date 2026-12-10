import 'package:finmate/services/presence_service.dart';
import 'package:finmate/services/support_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/env.dart';

void main() {
  group('SupportService.kirimPengaduan - validasi', () {
    // Validasi dijalankan sebelum menyentuh Firebase, jadi aman diuji.
    const msg = 'Nama, email, dan deskripsi harus diisi';

    test('nama kosong', () async {
      await expectLater(
        SupportService().kirimPengaduan(
          nama: '  ',
          email: 'a@b.c',
          kategori: 'Lainnya',
          deskripsi: 'tolong',
        ),
        throwsAppException(msg),
      );
    });

    test('email kosong', () async {
      await expectLater(
        SupportService().kirimPengaduan(
          nama: 'Budi',
          email: '',
          kategori: 'Lainnya',
          deskripsi: 'tolong',
        ),
        throwsAppException(msg),
      );
    });

    test('deskripsi kosong', () async {
      await expectLater(
        SupportService().kirimPengaduan(
          nama: 'Budi',
          email: 'a@b.c',
          kategori: 'Lainnya',
          deskripsi: '   ',
        ),
        throwsAppException(msg),
      );
    });
  });

  test('PresenceService.berhenti aman dipanggil sebelum mulai()', () async {
    // Tidak ada uid aktif -> keluar lebih awal, tanpa menyentuh Firebase.
    await PresenceService.instance.berhenti();
  });
}
