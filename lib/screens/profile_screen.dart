import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../widgets/status_popup.dart';
import '../widgets/user_avatar.dart';
import 'bantuan_page.dart';
import 'notification_page.dart';
import 'pengaturan_page.dart';
import 'profile/edit_profile_sheet.dart';
import 'tentang_aplikasi_page.dart';
import 'ubah_password_page.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.profileStream,
    this.initialName,
    this.initialEmail,
    this.auth,
  });

  /// Untuk pengujian: aliran data dokumen profil (name, email, photoBase64).
  /// Bila null, profil dibaca dari FirebaseAuth + Firestore.
  final Stream<Map<String, dynamic>?>? profileStream;
  final String? initialName;
  final String? initialEmail;
  final AuthService? auth;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _navy = Color(0xFF153354);
  static const Color _primaryBlue = Color(0xFF2A5F99);

  StreamSubscription? _userSub;

  String _name = '';
  String _email = '';
  String? _photoBase64;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final injected = widget.profileStream;
    final currentUser = injected == null ? FirebaseAuth.instance.currentUser : null;
    _name = (injected != null ? widget.initialName : currentUser?.displayName)
            ?.trim() ??
        '';
    _email = (injected != null ? widget.initialEmail : currentUser?.email)
            ?.trim() ??
        '';

    if (injected != null) {
      _userSub = injected.listen(_onProfile, onError: _onProfileError);
      return;
    }

    final uid = currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      _loading = false;
      return;
    }

    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((doc) => _onProfile(doc.data()), onError: _onProfileError);
  }

  void _onProfile(Map<String, dynamic>? data) {
    if (!mounted) return;
    setState(() {
      final dbName = (data?['name'] as String?)?.trim() ?? '';
      if (dbName.isNotEmpty) _name = dbName;

      final dbEmail = (data?['email'] as String?)?.trim() ?? '';
      if (dbEmail.isNotEmpty) _email = dbEmail;

      _photoBase64 = data?['photoBase64'] as String?;
      _loading = false;
    });
  }

  void _onProfileError(Object e) {
    debugPrint('Gagal memuat profil: $e');
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  Future<void> _openEditProfile() async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => EditProfileSheet(
        initialName: _name,
        initialPhotoBase64: _photoBase64,
      ),
    );

    if (updated == true && mounted) {
      await StatusPopup.showSuccess(
        context,
        title: 'Profil Diperbarui!',
        message: 'Nama dan foto profil berhasil disimpan.',
      );
    }
  }

  void _openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _name.isNotEmpty ? _name : 'Pengguna FinMate';
    final displayEmail = _email.isNotEmpty ? _email : 'Akun FinMate';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul
              Row(
                children: [
                  if (Navigator.canPop(context))
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, color: _navy),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  Text(
                    'Profil',
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Header Profil Dinamis + Upload Foto
              Row(
                children: [
                  GestureDetector(
                    onTap: _openEditProfile,
                    child: Stack(
                      children: [
                        UserAvatar(
                          photoBase64: _photoBase64,
                          name: displayName,
                          radius: 35,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: _primaryBlue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _loading ? 'Memuat...' : displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          displayEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Daftar Menu Gabungan
              _buildMenuItem(
                Icons.edit_outlined,
                'Edit Profil',
                onTap: _openEditProfile,
              ),
              _buildMenuItem(
                Icons.lock_outline,
                'Ubah Password',
                onTap: () => _openPage(const UbahPasswordPage()),
              ),
              _buildMenuItem(
                Icons.notifications_none,
                'Notifikasi',
                onTap: () => _openPage(const NotificationPage()),
              ),
              _buildMenuItem(
                Icons.settings_outlined,
                'Pengaturan',
                onTap: () => _openPage(const PengaturanPage()),
              ),
              _buildMenuItem(
                Icons.help_outline,
                'Bantuan',
                onTap: () => _openPage(const BantuanPage()),
              ),
              _buildMenuItem(
                Icons.info_outline,
                'Tentang Aplikasi',
                onTap: () => _openPage(const TentangAplikasiPage()),
              ),

              const SizedBox(height: 32),

              // Tombol Logout
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () async {
                    try {
                      await StatusPopup.showSuccess(
                        context,
                        title: 'Logout Berhasil!',
                        message: 'Kamu telah keluar dari akun FinMate.',
                        duration: const Duration(milliseconds: 1200),
                      );
                      if (!context.mounted) return;
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      await (widget.auth ?? AuthService()).logout();
                    } catch (e) {
                      debugPrint('Gagal logout: $e');
                      if (!context.mounted) return;
                      await StatusPopup.showError(
                        context,
                        title: 'Logout Gagal',
                        message: 'Terjadi kesalahan saat keluar dari akun.',
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD9534F)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Logout',
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFFD9534F),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    IconData icon,
    String title, {
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Colors.black87),
      title: Text(
        title,
        style: GoogleFonts.inter(
          textStyle: const TextStyle(fontSize: 16, color: Colors.black87),
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
      onTap: onTap,
    );
  }
}
