import 'package:flutter/material.dart';

import '../widgets/app_image.dart';
import '../widgets/form_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});

  final Widget next;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _duration = Duration(milliseconds: 2400);

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                const Spacer(flex: 3),
                // Placeholder: ganti file assets/images/logo.png
                const AppImage(assetPath: AppAssets.logo, size: 120),
                const SizedBox(height: 40),
                Text(
                  'FinMate',
                  style: authStyle(size: 30, weight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kelola Keuangan\nRaih Masa Depan',
                  textAlign: TextAlign.center,
                  style: authStyle(
                    size: 13,
                    weight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 36),
                const AppImage(
                  assetPath: AppAssets.splashIllustration,
                  size: 130,
                ),
                const Spacer(flex: 3),
                SizedBox(
                  width: 150,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: _duration,
                    curve: Curves.easeInOut,
                    onEnd: _goNext,
                    builder: (context, value, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFDADADA),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
