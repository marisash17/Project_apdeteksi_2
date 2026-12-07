import 'package:flutter/material.dart';
import 'core/theme/app_colors.dart';

import 'shell/main_shell.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  void _goToDashboard() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const MainShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      // Ketuk di mana saja untuk masuk ke dashboard.
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goToDashboard,
        child: SizedBox.expand(
          child: DecoratedBox(
            // Cahaya lembut di belakang logo supaya latar tidak datar.
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 1.0,
                colors: [
                  Color.lerp(AppColors.navy, Colors.white, 0.08)!,
                  AppColors.navy,
                  Color.lerp(AppColors.navy, Colors.black, 0.3)!,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
            child: SafeArea(
              // Satu animasi masuk saat halaman dibuka, tanpa mengubah state.
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) {
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * 16),
                      child: child,
                    ),
                  );
                },
                child: Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLogo(),
                          const SizedBox(height: 40),
                          _buildTitle(),
                          const SizedBox(height: 10),
                          const Text(
                            'Sistem Deteksi Kelengkapan APD',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            width: 72,
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.yellow,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 30),
                          _buildTaglines(),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 28),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.touch_app_outlined,
                              size: 18,
                              color: AppColors.yellow.withAlpha(200),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Ketuk di mana saja untuk memulai',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12.5,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return SizedBox(
      width: 160,
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(160, 140),
            painter: _ScanCornerPainter(),
          ),
          Container(
            width: 88,
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.yellow,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.yellow.withAlpha(70),
                  blurRadius: 32,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 52,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return RichText(
      text: const TextSpan(
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          height: 1.1,
        ),
        children: [
          TextSpan(
            text: 'Cek',
            style: TextStyle(color: Colors.white),
          ),
          TextSpan(
            text: 'APD',
            style: TextStyle(color: AppColors.yellow),
          ),
        ],
      ),
    );
  }

  Widget _buildTaglines() {
    Widget item(String text) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: AppColors.yellow,
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          item('Pantau Keselamatan'),
          const SizedBox(height: 10),
          item('Pastikan Kelengkapan'),
        ],
      ),
    );
  }
}

/// Empat sudut kuning seperti bingkai scanner.
class _ScanCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.yellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const arm = 46.0; // panjang garis lurus
    const r = 14.0; // radius sudut
    final w = size.width;
    final h = size.height;

    final path = Path()
      // kiri atas
      ..moveTo(0, arm)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(arm, 0)
      // kanan atas
      ..moveTo(w - arm, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, arm)
      // kanan bawah
      ..moveTo(w, h - arm)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(w - arm, h)
      // kiri bawah
      ..moveTo(arm, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, h - arm);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}