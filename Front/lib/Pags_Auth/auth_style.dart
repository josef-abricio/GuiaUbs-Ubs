import 'package:flutter/material.dart';

class AuthColors {
  static const Color green = Color(0xFF2B5620);
  static const Color darkGreen = Color(0xFF23531D);
  static const Color iconGreen = Color(0xFF4F7A46);
  static const Color cardSage = Color(0xFFAEC09E);
  static const Color cardSageBorder = Color(0xFF4E7A46);
  static const Color gold = Color(0xFFE4C327);
  static const Color cream = Color(0xFFFAF7EB);
  static const Color fieldFill = Color(0xFFF5F2E6);
  static const Color fieldBorder = Color(0xFFDCE4D5);
  static const Color textMuted = Color(0xFF5D6B57);
  static const Color hint = Color(0xFFA09C8B);
  static const Color errorBg = Color(0xFFF9E4E1);
  static const Color errorText = Color(0xFF9B2C22);
}

Route<void> greenTransitionRoute(Widget page) {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 700),
    reverseTransitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final pageFade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      final pageScale = Tween<double>(
        begin: 0.97,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final greenFade = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: const Interval(0.1, 1.0, curve: Curves.easeOutCubic),
        ),
      );

      return Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: pageFade,
            child: ScaleTransition(scale: pageScale, child: child),
          ),
          FadeTransition(
            opacity: greenFade,
            child: const ColoredBox(color: AuthColors.green),
          ),
        ],
      );
    },
  );
}
