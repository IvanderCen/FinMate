import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'models/app_user.dart';
import 'repositories/user_repository.dart';
import 'screens/login_page.dart';
import 'screens/main_page.dart';
import 'screens/onboarding_page.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/presence_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(useMaterial3: true);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FinMate',
      theme: base.copyWith(
        textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
      ),
      home: const SplashScreen(next: AuthGate()),
    );
  }
}

/// Menentukan halaman awal berdasarkan status login.
/// Login/logout cukup mengubah status Firebase Auth, perpindahan halaman
/// terjadi otomatis di sini.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authState,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user != null) return _UserGate(key: ValueKey(user.uid));
        return const LoginPage();
      },
    );
  }
}

/// Setelah login: pengguna baru (onboarding_done == false) melihat halaman
/// sambutan dulu, selebihnya langsung ke halaman utama.
/// Di sini juga dicatat aktivitas terakhir (last_active_at) dan status
/// online/offline (presence) untuk dashboard admin.
class _UserGate extends StatefulWidget {
  const _UserGate({super.key});

  @override
  State<_UserGate> createState() => _UserGateState();
}

class _UserGateState extends State<_UserGate> with WidgetsBindingObserver {
  final _auth = AuthService();
  final _users = UserRepository();
  late final Stream<AppUser?> _userStream = _auth.watchCurrentUser();
  Timer? _fallbackTimer;
  bool _waitedTooLong = false;

  void _catatAktivitas() {
    final uid = _auth.currentUser?.uid;
    if (uid != null) _users.touchLastActive(uid);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _catatAktivitas();
    final uid = _auth.currentUser?.uid;
    if (uid != null) PresenceService.instance.mulai(uid);
    // Dokumen user dibuat sesaat setelah akun terdaftar. Bila tak kunjung
    // ada (misalnya akun lama tanpa dokumen), jangan tertahan di loading.
    _fallbackTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _waitedTooLong = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _catatAktivitas();
      PresenceService.instance.online();
    } else if (state == AppLifecycleState.paused) {
      PresenceService.instance.offline();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fallbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _userStream,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          if (_waitedTooLong || snapshot.hasError) return const MainPage();
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!user.onboardingDone) return OnboardingPage(userName: user.name);
        return const MainPage();
      },
    );
  }
}
