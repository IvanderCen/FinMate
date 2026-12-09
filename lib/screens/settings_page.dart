import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../widgets/status_popup.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const Color _navy = Color(0xFF153354);
  static const Color _primaryBlue = Color(0xFF2A5F99);
  static const Color _dangerRed = Color(0xFFD9534F);

  final _authService = AuthService();
  final _userService = UserService();

  StreamSubscription<AppUser?>? _userSub;
  int _initialBalance = 0;
  bool _processing = false;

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
      builder: (_) => _InitialBalanceDialog(initial: _initialBalance),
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

  // ---------- 2. RESET DATA KEUANGAN ----------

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
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _navy,
          ),
        ),
        content: Text(
          'Seluruh riwayat transaksi, budget bulanan, target tabungan, dan saldo awal akan dihapus dan dikembalikan ke Rp 0. Akun kamu tidak akan terhapus.',
          style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.poppins(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Reset Sekarang', style: GoogleFonts.poppins()),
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

  // ---------- 3. HAPUS AKUN ----------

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

  Widget _buildCard({required Widget child}) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFDADDE6)),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5FB),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                // Header
                Row(
                  children: [
                    IconButton(
                      onPressed: _processing
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: _navy),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Pengaturan',
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bagian Keuangan
                Text(
                  'Keuangan',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 10),
                _buildCard(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _primaryBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: _primaryBlue,
                      ),
                    ),
                    title: Text(
                      'Ubah Saldo Awal',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _navy,
                      ),
                    ),
                    subtitle: Text(
                      'Saat ini: ${_formatRupiah(_initialBalance)}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                    ),
                    onTap: _processing ? null : _showInitialBalanceDialog,
                  ),
                ),

                const SizedBox(height: 26),

                // Bagian Data & Akun
                Text(
                  'Data & Akun',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 10),
                _buildCard(
                  child: Column(
                    children: [
                      // Reset Data Keuangan
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.restart_alt,
                            color: Colors.orange,
                          ),
                        ),
                        title: Text(
                          'Reset Data Keuangan',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _navy,
                          ),
                        ),
                        subtitle: Text(
                          'Hapus semua transaksi, budget & target',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: Colors.grey,
                        ),
                        onTap: _processing ? null : _confirmResetData,
                      ),
                      const Divider(height: 1, color: Color(0xFFECEEF4)),

                      // Hapus Akun
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _dangerRed.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.delete_forever_outlined,
                            color: _dangerRed,
                          ),
                        ),
                        title: Text(
                          'Hapus Akun',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _dangerRed,
                          ),
                        ),
                        subtitle: Text(
                          'Hapus akun dan seluruh data permanen',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: _dangerRed,
                        ),
                        onTap: _processing ? null : _confirmDeleteAccount,
                      ),
                    ],
                  ),
                ),

                if (_processing) ...[
                  const SizedBox(height: 24),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================
// Dialog Ubah Saldo Awal
// =============================================================

class _InitialBalanceDialog extends StatefulWidget {
  const _InitialBalanceDialog({required this.initial});

  final int initial;

  @override
  State<_InitialBalanceDialog> createState() => _InitialBalanceDialogState();
}

class _InitialBalanceDialogState extends State<_InitialBalanceDialog> {
  final _service = UserService();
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

// =============================================================
// Dialog Konfirmasi Hapus Akun
// =============================================================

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
