
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _fadeAnimation = Tween<double>(begin: 0.35, end: 1).animate(curved);
    _scaleAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(curved);
    _controller.repeat(reverse: true);
    _timer = Timer(const Duration(seconds: 5), _navigateToHome);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.5,
              child: CustomPaint(
                painter: _TradingChartBackgroundPainter(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF050607).withOpacity(0.85),
                    const Color(0xFF0A0E13).withOpacity(0.85),
                    const Color(0xFF06080B).withOpacity(0.88),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ARVision Gold',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rajdhani(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                        color: const Color(0xFFF0B90B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'ai powered market analysis',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rajdhani(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.1,
                        color: const Color(0xFF9AA4AF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.65,
                    colors: [
                      const Color(0xFFF0B90B).withOpacity(0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TradingChartBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF3D4853)
      ..strokeWidth = 1;
    const step = 36.0;

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final linePaint = Paint()
      ..color = const Color(0xFFF0B90B)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, size.height * 0.7)
      ..cubicTo(
        size.width * 0.15,
        size.height * 0.55,
        size.width * 0.3,
        size.height * 0.78,
        size.width * 0.45,
        size.height * 0.52,
      )
      ..cubicTo(
        size.width * 0.62,
        size.height * 0.22,
        size.width * 0.78,
        size.height * 0.58,
        size.width,
        size.height * 0.32,
      );
    canvas.drawPath(path, linePaint);

    final candleRise = Paint()
      ..color = const Color(0xFF00E676)
      ..strokeWidth = 3;
    final candleFall = Paint()
      ..color = const Color(0xFFFF6B6B)
      ..strokeWidth = 3;

    final bars = <({double x, double high, double low, bool up})>[
      (x: size.width * 0.12, high: 0.58, low: 0.76, up: true),
      (x: size.width * 0.24, high: 0.50, low: 0.70, up: false),
      (x: size.width * 0.38, high: 0.42, low: 0.62, up: true),
      (x: size.width * 0.52, high: 0.34, low: 0.56, up: true),
      (x: size.width * 0.68, high: 0.40, low: 0.66, up: false),
      (x: size.width * 0.84, high: 0.28, low: 0.50, up: true),
    ];

    for (final bar in bars) {
      final paint = bar.up ? candleRise : candleFall;
      canvas.drawLine(
        Offset(bar.x, size.height * bar.high),
        Offset(bar.x, size.height * bar.low),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}