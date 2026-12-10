import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/auth_service.dart';
import '../widgets/status_popup.dart';
import 'bantuan_page.dart';
import 'notification_page.dart';
import 'pengaturan_page.dart';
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
      builder: (_) => _EditProfileSheet(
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
                        _UserAvatar(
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

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({
    required this.photoBase64,
    required this.name,
    required this.radius,
  });

  final String? photoBase64;
  final String name;
  final double radius;

  Uint8List? _decodeBytes() {
    final raw = photoBase64;
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  String get _initial {
    final trimmed = name.trim();
    return trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'F';
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decodeBytes();
    if (bytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFE8EEF6),
        backgroundImage: MemoryImage(bytes),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF153354),
      child: Text(
        _initial,
        style: GoogleFonts.inter(
          fontSize: radius * 0.85,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.initialName,
    required this.initialPhotoBase64,
  });

  final String initialName;
  final String? initialPhotoBase64;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  static const Color _navy = Color(0xFF153354);
  static const Color _primaryBlue = Color(0xFF2A5F99);

  late final TextEditingController _nameController;
  final _picker = ImagePicker();

  String? _photoBase64;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _photoBase64 = widget.initialPhotoBase64;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickFromDevice() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 70,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > 700 * 1024) {
        if (!mounted) return;
        await StatusPopup.showError(
          context,
          title: 'Ukuran Foto Terlalu Besar',
          message: 'Pilih foto lain dengan ukuran di bawah 700 KB.',
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _photoBase64 = base64Encode(bytes);
      });
    } catch (e) {
      debugPrint('Gagal mengambil gambar: $e');
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Gagal Memilih Foto',
        message: 'Tidak dapat membuka file gambar dari perangkat.',
      );
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final newName = _nameController.text.trim();
    if (newName.isEmpty) {
      await StatusPopup.showError(
        context,
        title: 'Nama Kosong',
        message: 'Nama lengkap tidak boleh kosong.',
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await StatusPopup.showError(
        context,
        title: 'Sesi Berakhir',
        message: 'Silakan login kembali untuk memperbarui profil.',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await user.updateDisplayName(newName);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': newName,
        'photoBase64': _photoBase64,
      }, SetOptions(merge: true));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Gagal menyimpan profil: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      await StatusPopup.showError(
        context,
        title: 'Gagal Menyimpan',
        message: 'Terjadi kesalahan saat memperbarui profil. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'FinMate';
    final hasPhoto = _photoBase64 != null && _photoBase64!.isNotEmpty;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          14,
          24,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Edit Profil',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Column(
                  children: [
                    _UserAvatar(
                      photoBase64: _photoBase64,
                      name: previewName,
                      radius: 46,
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickFromDevice,
                      icon: const Icon(Icons.upload_file, size: 18),
                      label: const Text('Upload Foto dari Perangkat'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryBlue,
                        side: const BorderSide(color: _primaryBlue),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (hasPhoto)
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _photoBase64 = null),
                        child: Text(
                          'Hapus Foto (Gunakan Inisial)',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Nama Lengkap',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Masukkan nama lengkap...',
                  prefixIcon: const Icon(Icons.person_outline, color: _navy),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey[700],
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
