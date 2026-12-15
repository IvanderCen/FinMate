import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StatusPopup {
  /// Pop-up BERHASIL di tengah layar dengan animasi centang hijau
  static Future<void> showSuccess(
    BuildContext context, {
    String title = 'Berhasil!',
    required String message,
    bool autoClose = true,
    Duration duration = const Duration(seconds: 2),
  }) {
    return _show(
      context,
      isSuccess: true,
      title: title,
      message: message,
      autoClose: autoClose,
      duration: duration,
    );
  }

  /// Pop-up GAGAL di tengah layar dengan animasi silang merah
  static Future<void> showError(
    BuildContext context, {
    String title = 'Gagal!',
    required String message,
    bool autoClose = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    return _show(
      context,
      isSuccess: false,
      title: title,
      message: message,
      autoClose: autoClose,
      duration: duration,
    );
  }

  static Future<void> _show(
    BuildContext context, {
    required bool isSuccess,
    required String title,
    required String message,
    required bool autoClose,
    required Duration duration,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'StatusPopup',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Center(
          child: _StatusDialogCard(
            isSuccess: isSuccess,
            title: title,
            message: message,
            autoClose: autoClose,
            duration: duration,
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _StatusDialogCard extends StatefulWidget {
  final bool isSuccess;
  final String title;
  final String message;
  final bool autoClose;
  final Duration duration;

  const _StatusDialogCard({
    required this.isSuccess,
    required this.title,
    required this.message,
    required this.autoClose,
    required this.duration,
  });

  @override
  State<_StatusDialogCard> createState() => _StatusDialogCardState();
}

class _StatusDialogCardState extends State<_StatusDialogCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    if (widget.autoClose) {
      Future.delayed(widget.duration, () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = widget.isSuccess
        ? const Color(0xFF16A34A) // Hijau Berhasil
        : const Color(0xFFDC2626); // Merah Gagal
    final bgCircleColor = widget.isSuccess
        ? const Color(0xFFDCFCE7)
        : const Color(0xFFFEE2E2);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.82,
        constraints: const BoxConstraints(maxWidth: 340),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.14),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: bgCircleColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return CustomPaint(
                      size: const Size(52, 52),
                      painter: _StatusIconPainter(
                        progress: _controller.value,
                        isSuccess: widget.isSuccess,
                        color: primaryColor,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF132D46),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                height: 1.5,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Oke',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIconPainter extends CustomPainter {
  final double progress;
  final bool isSuccess;
  final Color color;

  _StatusIconPainter({
    required this.progress,
    required this.isSuccess,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final circleProgress = (progress / 0.5).clamp(0.0, 1.0);
    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 2),
      -pi / 2,
      2 * pi * circleProgress,
      false,
      circlePaint,
    );

    if (progress > 0.45) {
      final iconProgress = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
      final iconPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      if (isSuccess) {
        path.moveTo(size.width * 0.28, size.height * 0.52);
        path.lineTo(size.width * 0.44, size.height * 0.68);
        path.lineTo(size.width * 0.74, size.height * 0.34);
      } else {
        path.moveTo(size.width * 0.32, size.height * 0.32);
        path.lineTo(size.width * 0.68, size.height * 0.68);
        path.moveTo(size.width * 0.68, size.height * 0.32);
        path.lineTo(size.width * 0.32, size.height * 0.68);
      }

      for (final metric in path.computeMetrics()) {
        final extractPath = metric.extractPath(0, metric.length * iconProgress);
        canvas.drawPath(extractPath, iconPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StatusIconPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isSuccess != isSuccess ||
        oldDelegate.color != color;
  }
}
