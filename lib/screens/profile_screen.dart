import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul 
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
              const SizedBox(height: 24),

              // Header Profil
              Row(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.transparent, 
                    backgroundImage: const NetworkImage(
                      'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQreQT-WX1YzwtEPngwzlg7J0Iuml6v2XMquwIUKnERuQ&s=10', 
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Somebody',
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
                        'Mahasiswa\nNIM 2501020067',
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
                ],
              ),
              const SizedBox(height: 32),

              // Daftar Menu 
              _buildMenuItem(Icons.edit_outlined, 'Edit Profil'),
              _buildMenuItem(Icons.lock_outline, 'Ubah Password'),
              _buildMenuItem(Icons.notifications_none, 'Notifikasi'),
              _buildMenuItem(Icons.settings_outlined, 'Pengaturan'),
              _buildMenuItem(Icons.help_outline, 'Bantuan'),
              _buildMenuItem(Icons.info_outline, 'Tentang Aplikasi'),

              const SizedBox(height: 32),

              // Tombol Logout
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () async {
                    // Tutup halaman yang ditumpuk, lalu keluar.
                    // AuthGate otomatis menampilkan halaman login.
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    await AuthService().logout();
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

  // list penulisan profil
  Widget _buildMenuItem(IconData icon, String title) {
    return ListTile(
      contentPadding: EdgeInsets.zero, 
      leading: Icon(icon, color: Colors.black87),
      title: Text(
        title,
        style: GoogleFonts.inter(
          textStyle: const TextStyle(fontSize: 16, color: Colors.black87),
        ),
      ),
      onTap: () {
      },
    );
  }
}