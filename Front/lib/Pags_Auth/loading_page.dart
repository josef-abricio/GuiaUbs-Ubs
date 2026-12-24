import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../Pags_UBS/admin_ubs.dart';
import '../Pags_UBS/inicio_ubs.dart';
import '../services/api_service.dart';
import '../services/ubs_session.dart';

class LoadingPage extends StatefulWidget {
  const LoadingPage({super.key});

  @override
  State<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends State<LoadingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _waitForDatabase();
  }

  Future<void> _waitForDatabase() async {
    final started = DateTime.now();
    var connected = false;

    while (mounted && !connected) {
      connected = await ApiService.checkHealth();
      if (!connected && mounted) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }

    if (!mounted) return;

    const minDuration = Duration(milliseconds: 1800);
    final elapsed = DateTime.now().difference(started);
    if (elapsed < minDuration) {
      await Future<void>.delayed(minDuration - elapsed);
    }

    if (!mounted || _navigated) return;
    _navigated = true;

    final Widget destination = UbsSession.isAdmin
        ? const AdminUbsPage()
        : const InicioUBS();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Bem-vindo(a)!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 22),
              RotationTransition(
                turns: _controller,
                child: const SizedBox(
                  width: 92,
                  height: 92,
                  child: CustomPaint(painter: _LoadingRingPainter()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingRingPainter extends CustomPainter {
  const _LoadingRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.13;
    final radius = (size.width - stroke) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final basePaint = Paint()
      ..color = const Color(0xFFCFD9CF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawCircle(center, radius, basePaint);

    final arcPaint = Paint()
      ..color = const Color(0xFF1F5E1E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, math.pi * 0.46, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
