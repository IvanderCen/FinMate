import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/local_notification_service.dart';
import '../services/user_service.dart';
import '../widgets/form_widgets.dart';
import '../widgets/status_popup.dart';
import 'ubah_password_page.dart';

/// Halaman Pengaturan: keuangan, preferensi aplikasi, data, dan keamanan akun.
class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key, this.authService, this.userService});

  /// Opsional: dipakai test untuk menyuntikkan service palsu.
  final AuthService? authService;
  final UserService? userService;

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  static const Color _dangerRed = Color(0xFFD9534F);

  late final AuthService _authService = widget.authService ?? AuthService();
  late final UserService _userService = widget.userService ?? UserService();

  StreamSubscription<AppUser?>? _userSub;
  int _initialBalance = 0;
  bool _processing = false;

  // Saat ini aplikasi baru mendukung tampilan terang & bahasa Indonesia.
  String _mode = 'Terang';
  String _bahasa = 'Indonesia';

  @override
  void initState() {
    super.initState();
    _userSub = _authService.watchCurrentUser().listen((user) {
      if (!mounted) return;
      setState(() {
        _initialBalance = user?.initialBalance ?? 0;
      });
    }, onError: (Object e) => debugPrint('Gagal memuat saldo awal: $e'));
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  String _formatRupiah(int value) {
    final digits = value.abs().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return '${value < 0 ? '-' : ''}Rp $digits';
  }

  // ---------- 1. UBAH SALDO AWAL ----------

  Future<void> _showInitialBalanceDialog() async {
    final savedAmount = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _InitialBalanceDialog(
        initial: _initialBalance,
        service: _userService,
      ),
    );
    if (savedAmount != null && mounted) {
      await StatusPopup.showSuccess(
        context,
        title: 'Saldo Awal Disimpan!',
        message:
            'Saldo awal berhasil diperbarui menjadi ${_formatRupiah(savedAmount)}.',
      );
    }
  }

  // ---------- 2. PREFERENSI APLIKASI ----------

  Future<void> _pilihOpsi({
    required String judul,
    required String terpilih,
    required List<String> tersedia,
    required List<String> segera,
    required ValueChanged<String> onPilih,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: authStyle(size: 18, weight: FontWeight.w600)),
              const SizedBox(height: 8),
              for (final o in tersedia)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(o, style: authStyle(size: 15)),
                  trailing: o == terpilih
                      ? const Icon(Icons.check, color: warnaUtama)
                      : null,
                  onTap: () {
                    onPilih(o);
                    Navigator.pop(ctx);
                  },
                ),
              for (final o in segera)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: false,
                  title: Text(
                    o,
                    style: authStyle(size: 15, color: Colors.grey),
                  ),
                  trailing: Text(
                    'Segera hadir',
                    style: authStyle(size: 12, color: Colors.grey),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- 3. HAPUS DATA LOKAL PERANGKAT ----------

  Future<void> _hapusDataLokal() async {
    if (_processing) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Hapus Data Aplikasi?',
          style: authStyle(size: 17, weight: FontWeight.w600),
        ),
        content: Text(
          'Pengaturan notifikasi dan pengingat yang tersimpan di perangkat '
          'ini akan direset. Data transaksi, anggaran, dan target di akun '
          'kamu tidak ikut terhapus.',
          style: authStyle(size: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: _dangerRed)),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await LocalNotificationService.instance.cancelAll();

    if (!mounted) return;
    await StatusPopup.showSuccess(
      context,
      title: 'Data Lokal Dihapus',
      message: 'Pengaturan dan pengingat lokal di perangkat berhasil direset.',
    );
  }

  // ---------- 4. RESET DATA KEUANGAN (FIRESTORE) ----------

  Future<void> _deleteUserDocs(
    String collectionName,
    String uid, {
    bool ignorePermissionError = false,
  }) async {
    try {
      final query = FirebaseFirestore.instance
          .collection(collectionName)
          .where('user_id', isEqualTo: uid);

      while (true) {
        final snap = await query.limit(400).get();
        if (snap.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      if (ignorePermissionError && e.code == 'permission-denied') {
        debugPrint('Lewati koleksi $collectionName: $e');
        return;
      }
      rethrow;
    }
  }

  Future<void> _confirmResetData() async {
    if (_processing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset Data Keuangan?',
          style: authStyle(size: 17, weight: FontWeight.w700),
        ),
        content: Text(
          'Seluruh riwayat transaksi, budget bulanan, target tabungan, dan saldo awal akan dihapus dan dikembalikan ke Rp 0. Akun kamu tidak akan terhapus.',
          style: authStyle(size: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset Sekarang'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    setState(() => _processing = true);
    try {
      await _deleteUserDocs('transaksi', uid);
      await _deleteUserDocs('budget', uid);
      await _deleteUserDocs('saving_goal', uid);
      await _deleteUserDocs('notifikasi', uid);
      await _deleteUserDocs(
        'riwayat_tabungan',
        uid,
        ignorePermissionError: true,
      );

      await _userService.updateInitialBalance(0);

      if (!mounted) return;
      setState(() => _processing = false);
      await StatusPopup.showSuccess(
        context,
        title: 'Data Keuangan Direset!',
        message: 'Seluruh catatan keuangan berhasil dikembalikan ke awal.',
      );
    } on AppException catch (e) {
      debugPrint('Gagal reset data keuangan: $e');
      if (!mounted) return;
      setState(() => _processing = false);
      await StatusPopup.showError(
        context,
        title: 'Gagal Reset Data',
        message: e.message,
      );
    } catch (e) {
      debugPrint('Gagal reset data keuangan: $e');
      if (!mounted) return;
      setState(() => _processing = false);
      await StatusPopup.showError(
        context,
        title: 'Gagal Reset Data',
        message: 'Terjadi kesalahan saat menghapus data keuangan. Coba lagi.',
      );
    }
  }

  // ---------- 5. HAPUS AKUN PERMANEN ----------

  Future<void> _confirmDeleteAccount() async {
    if (_processing) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final usesPassword = user.providerData.any(
      (p) => p.providerId == 'password',
    );
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(requirePassword: usesPassword),
    );

    if (password == null || !mounted) return;

    setState(() => _processing = true);
    try {
      if (usesPassword && user.email != null) {
        final cred = EmailAuthProvider.credential(
          email: user.email!,
          password: password,
        );
        await user.reauthenticateWithCredential(cred);
      }

      final uid = user.uid;
      await _deleteUserDocs('transaksi', uid);
      await _deleteUserDocs('budget', uid);
      await _deleteUserDocs('saving_goal', uid);
      await _deleteUserDocs('notifikasi', uid);
      await _deleteUserDocs(
        'riwayat_tabungan',
        uid,
        ignorePermissionError: true,
      );
      await _deleteUserDocs('kategori', uid, ignorePermissionError: true);
      await _deleteUserDocs('device', uid, ignorePermissionError: true);

      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      await user.delete();

      if (!mounted) return;
      setState(() => _processing = false);
      await StatusPopup.showSuccess(
        context,
        title: 'Akun Dihapus',
        message: 'Akun dan seluruh data kamu telah dihapus secara permanen.',
        duration: const Duration(milliseconds: 1400),
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      debugPrint('Gagal hapus akun (${e.code}): ${e.message}');
      if (!mounted) return;
      setState(() => _processing = false);

      final msg = switch (e.code) {
        'wrong-password' ||
        'invalid-credential' => 'Password yang kamu masukkan salah.',
        'requires-recent-login' => 'Demi keamanan, silakan Logout lalu Login ulang sebelum menghapus akun.',
        _ => 'Gagal menghapus akun. Periksa koneksi atau coba lagi.',
      };
      await StatusPopup.showError(
        context,
        title: 'Hapus Akun Gagal',
        message: msg,
      );
    } catch (e) {
      debugPrint('Gagal hapus akun: $e');
      if (!mounted) return;
      setState(() => _processing = false);
      await StatusPopup.showError(
        context,
        title: 'Hapus Akun Gagal',
        message: 'Terjadi kesalahan saat menghapus akun. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: appBarKembali(context, 'Pengaturan'),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          _judulBagian('Keuangan'),
          _item(
            ikon: Icons.account_balance_wallet_outlined,
            judul: 'Ubah Saldo Awal',
            sub: 'Saat ini: ${_formatRupiah(_initialBalance)}',
            onTap: _processing ? () {} : _showInitialBalanceDialog,
          ),
          const SizedBox(height: 12),

          _judulBagian('Preferensi Aplikasi'),
          _item(
            ikon: Icons.nightlight_outlined,
            judul: 'Mode Tampilan',
            sub: 'Atur tampilan aplikasi',
            nilai: _mode,
            onTap: () => _pilihOpsi(
              judul: 'Mode Tampilan',
              terpilih: _mode,
              tersedia: const ['Terang'],
              segera: const ['Gelap', 'Ikuti sistem'],
              onPilih: (v) => setState(() => _mode = v),
            ),
          ),
          _garis(),
          _item(
            ikon: Icons.language,
            judul: 'Bahasa',
            sub: 'Pilih bahasa aplikasi',
            nilai: _bahasa,
            onTap: () => _pilihOpsi(
              judul: 'Bahasa',
              terpilih: _bahasa,
              tersedia: const ['Indonesia'],
              segera: const ['English'],
              onPilih: (v) => setState(() => _bahasa = v),
            ),
          ),
          const SizedBox(height: 12),

          _judulBagian('Keamanan & Data'),
          _item(
            ikon: Icons.lock_outline,
            judul: 'Keamanan Akun',
            sub: 'Ubah password akun FinMate',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UbahPasswordPage()),
            ),
          ),
          _garis(),
          _item(
            ikon: Icons.cleaning_services_outlined,
            judul: 'Hapus Data Aplikasi',
            sub: 'Reset pengingat & cache lokal perangkat',
            onTap: _processing ? () {} : _hapusDataLokal,
          ),
          _garis(),
          _item(
            ikon: Icons.restart_alt,
            judul: 'Reset Data Keuangan',
            sub: 'Hapus semua transaksi, budget & target di akun',
            warna: Colors.orange.shade800,
            onTap: _processing ? () {} : _confirmResetData,
          ),
          _garis(),
          _item(
            ikon: Icons.delete_forever_outlined,
            judul: 'Hapus Akun',
            sub: 'Hapus akun dan seluruh data secara permanen',
            warna: _dangerRed,
            onTap: _processing ? () {} : _confirmDeleteAccount,
          ),

          if (_processing) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Widget _judulBagian(String teks) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: Text(teks, style: authStyle(size: 16, weight: FontWeight.w600)),
  );

  Widget _garis() => const Divider(height: 1, color: Color(0xFFE6E9EE));

  Widget _item({
    required IconData ikon,
    required String judul,
    required String sub,
    required VoidCallback onTap,
    String? nilai,
    Color? warna,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Icon(ikon, color: warna ?? warnaJudul),
      title: Text(
        judul,
        style: authStyle(
          size: 15,
          weight: FontWeight.w600,
          color: warna ?? warnaJudul,
        ),
      ),
      subtitle: Text(sub, style: authStyle(size: 12, color: Colors.grey)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (nilai != null)
            Text(nilai, style: authStyle(size: 13, color: Colors.grey)),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
      onTap: onTap,
    );
  }
}

// --------------Dialog Ubah Saldo Awal----------------

class _InitialBalanceDialog extends StatefulWidget {
  const _InitialBalanceDialog({required this.initial, this.service});

  final UserService? service;

  final int initial;

  @override
  State<_InitialBalanceDialog> createState() => _InitialBalanceDialogState();
}

class _InitialBalanceDialogState extends State<_InitialBalanceDialog> {
  late final UserService _service = widget.service ?? UserService();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial > 0 ? widget.initial.toString() : '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final amount = int.tryParse(_controller.text.trim());
    if (amount == null) {
      await _showError('Isi nominal saldo awal.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.updateInitialBalance(amount);
      if (!mounted) return;
      Navigator.of(context).pop(amount);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError(e.message);
    } catch (e) {
      debugPrint('Gagal menyimpan saldo awal: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      await _showError('Gagal menyimpan saldo awal.');
    }
  }

  Future<void> _showError(String message) {
    return StatusPopup.showError(
      context,
      title: 'Gagal Menyimpan',
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Ubah Saldo Awal',
        style: GoogleFonts.poppins(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF153354),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo kamu sebelum transaksi yang tercatat di aplikasi.',
            style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.black54),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Saldo Awal (Rp)',
              prefixIcon: const Icon(Icons.savings_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text('Batal', style: GoogleFonts.poppins(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2A5F99),
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: Text(
            _saving ? 'Menyimpan...' : 'Simpan',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

// -------Dialog Konfirmasi Hapus Akun--------------

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.requirePassword});

  final bool requirePassword;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Hapus Akun Permanen?',
        style: GoogleFonts.poppins(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: const Color(0xFFD9534F),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tindakan ini tidak dapat dibatalkan. Akun dan seluruh data keuanganmu akan dihapus selamanya.',
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.black87),
          ),
          if (widget.requirePassword) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Konfirmasi Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: GoogleFonts.poppins(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD9534F),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final pass = _passwordController.text.trim();
            if (widget.requirePassword && pass.isEmpty) {
              StatusPopup.showError(
                context,
                title: 'Password Kosong',
                message:
                    'Masukkan password untuk mengonfirmasi penghapusan akun.',
              );
              return;
            }
            Navigator.pop(context, pass);
          },
          child: Text('Hapus Akun', style: GoogleFonts.poppins()),
        ),
      ],
    );
  }
}
