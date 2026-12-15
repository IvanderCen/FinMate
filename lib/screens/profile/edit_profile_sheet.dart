import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../widgets/status_popup.dart';
import '../../widgets/user_avatar.dart';

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({
    super.key,
    required this.initialName,
    required this.initialPhotoBase64,
  });

  final String initialName;
  final String? initialPhotoBase64;

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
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
                    UserAvatar(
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
