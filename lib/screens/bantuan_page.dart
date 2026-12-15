import 'package:flutter/material.dart';

import '../widgets/form_widgets.dart';
import 'kontak_page.dart';

class _Faq {
  final String tanya;
  final String jawab;
  const _Faq(this.tanya, this.jawab);
}

class _Kategori {
  final String judul;
  final String deskripsi;
  final List<_Faq> faq;
  const _Kategori(this.judul, this.deskripsi, this.faq);
}

const _data = <_Kategori>[
  _Kategori(
    'Pengelolaan Keuangan',
    'Pertanyaan seputar pencatatan keuangan di FinMate.',
    [
      _Faq(
        'Bagaimana cara menambahkan pemasukan?',
        '1. Buka menu Tambah Transaksi.\n2. Pilih Pemasukan.\n3. Masukkan nominal dan kategori.\n4. Tambahkan keterangan.\n5. Tekan Simpan.\n\nPemasukan akan tercatat di Riwayat Transaksi.',
      ),
      _Faq(
        'Bagaimana cara mencatat pengeluaran?',
        '1. Buka menu Tambah Transaksi.\n2. Pilih Pengeluaran.\n3. Masukkan nominal pengeluaran.\n4. Pilih kategori, misalnya makanan, transportasi, atau belanja.\n5. Tambahkan catatan jika diperlukan.\n6. Tekan Simpan.',
      ),
      _Faq(
        'Bagaimana cara mengedit transaksi?',
        '1. Buka Riwayat Transaksi.\n2. Pilih transaksi yang ingin diubah.\n3. Tekan tombol Edit.\n4. Ubah nominal, kategori, atau keterangan.\n5. Tekan Simpan Perubahan.',
      ),
      _Faq(
        'Bagaimana cara menghapus transaksi?',
        '1. Buka Riwayat Transaksi.\n2. Pilih transaksi yang ingin dihapus.\n3. Tekan Hapus.\n4. Konfirmasi penghapusan.',
      ),
      _Faq(
        'Di mana saya bisa melihat riwayat transaksi?',
        'Buka menu Riwayat Transaksi untuk melihat daftar pemasukan dan pengeluaran yang telah dicatat berdasarkan tanggal transaksi.',
      ),
    ],
  ),
  _Kategori(
    'Budget dan Target Tabungan',
    'Atur batas pengeluaran dan capai target tabunganmu.',
    [
      _Faq(
        'Bagaimana cara membuat budget bulanan?',
        '1. Buka menu Analisis, lalu pilih tab Budget.\n2. Tekan Atur Budget.\n3. Isi batas budget untuk tiap kategori pengeluaran.\n4. Tekan Simpan.',
      ),
      _Faq(
        'Bagaimana cara membuat target tabungan?',
        '1. Buka menu Target.\n2. Tekan tombol tambah target.\n3. Masukkan nama target, misalnya Laptop Baru.\n4. Masukkan nominal yang ingin dicapai.\n5. Pilih tanggal tenggat.\n6. Tekan Simpan.',
      ),
      _Faq(
        'Bagaimana cara melihat progres tabungan?',
        'Buka menu Target. Kamu bisa melihat jumlah tabungan yang sudah terkumpul dan persentase pencapaian dari tiap target.',
      ),
      _Faq(
        'Bagaimana cara mengubah atau menghapus target?',
        'Di menu Target, pilih target yang dimaksud lalu tekan Edit atau Hapus.',
      ),
      _Faq(
        'Apa yang terjadi jika budget terlampaui?',
        'Pengeluaranmu akan ditandai melewati batas budget. Jika notifikasi Peringatan Anggaran aktif, kamu juga akan diingatkan. Gunakan ini untuk mengevaluasi pengeluaran.',
      ),
    ],
  ),
  _Kategori('Analisis Keuangan', 'Memahami ringkasan dan grafik keuanganmu.', [
    _Faq(
      'Bagaimana cara melihat analisis keuangan?',
      'Buka menu Analisis. Tersedia tiga tab: Rangkuman (perbandingan bulan ini vs bulan lalu), Budget, dan Need vs Wants.',
    ),
    _Faq(
      'Bagaimana cara melihat total pemasukan dan pengeluaran?',
      'Total pemasukan dan pengeluaran bulan ini tampil di halaman Home, dan rinciannya bisa dilihat di menu Analisis.',
    ),
  ]),
  _Kategori('Masalah Akun', 'Bantuan seputar akun dan login.', [
    _Faq(
      'Bagaimana cara mengganti password?',
      '1. Buka menu Profil.\n2. Pilih Ubah Password.\n3. Masukkan password lama.\n4. Masukkan password baru.\n5. Konfirmasi password baru.\n6. Tekan Simpan.',
    ),
    _Faq(
      'Bagaimana jika lupa password?',
      '1. Buka halaman Login.\n2. Pilih Lupa Password.\n3. Masukkan email yang terdaftar.\n4. Buka link reset yang dikirim ke emailmu (cek folder spam).',
    ),
    _Faq(
      'Bagaimana cara keluar dari akun?',
      'Buka menu Profil, lalu tekan Logout.',
    ),
    _Faq(
      'Bagaimana jika tidak bisa masuk ke aplikasi?',
      '- Pastikan email dan password sudah benar.\n- Periksa koneksi internet.\n- Pastikan akun sudah terdaftar.\n- Jika masih bermasalah, hubungi kami lewat menu Hubungi Kami.',
    ),
  ]),
];

class BantuanPage extends StatelessWidget {
  const BantuanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: appBarKembali(context, 'Bantuan'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                for (final k in _data) _kartuKategori(k),
                _kartuKontak(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kartu({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E8EF)),
      ),
      // Material (bukan DecoratedBox berwarna) supaya efek sentuh ListTile /
      // ExpansionTile di dalamnya tetap terlihat.
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _kartuKategori(_Kategori k) {
    return _kartu(
      child: Theme(
        data: ThemeData(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          iconColor: warnaUtama,
          collapsedIconColor: warnaUtama,
          title: Text(
            k.judul,
            style: authStyle(size: 14, weight: FontWeight.w600),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              k.deskripsi,
              style: authStyle(size: 11, color: Colors.grey.shade600),
            ),
          ),
          children: [for (final f in k.faq) _itemFaq(f)],
        ),
      ),
    );
  }

  Widget _itemFaq(_Faq f) {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedAlignment: Alignment.centerLeft,
        iconColor: warnaUtama,
        collapsedIconColor: Colors.grey,
        title: Text(
          f.tanya,
          style: authStyle(size: 12.5, weight: FontWeight.w500),
        ),
        children: [Text(f.jawab, style: authStyle(size: 12, height: 1.6))],
      ),
    );
  }

  Widget _kartuKontak(BuildContext context) {
    return _kartu(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: const Icon(Icons.support_agent, color: warnaUtama),
        title: Text(
          'Hubungi Kami',
          style: authStyle(size: 14, weight: FontWeight.w600),
        ),
        subtitle: Text(
          'Kirim pengaduan jika masalahmu belum terjawab.',
          style: authStyle(size: 11, color: Colors.grey.shade600),
        ),
        trailing: const Icon(Icons.chevron_right, color: warnaUtama),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const KontakPage())),
      ),
    );
  }
}
