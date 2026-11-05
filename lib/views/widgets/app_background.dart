import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Sfondo con sfumatura crema e strisce orizzontali (stile insegna del barbiere).
/// Le strisce sono disegnate in proporzione all'altezza, quindi si adattano
/// a qualsiasi schermo. Si usa avvolgendo uno Scaffold con backgroundColor trasparente.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.crema, Color(0xFFF9E4DB)],
            ),
          ),
        ),
        const CustomPaint(painter: _StripesPainter()),
        child,
      ],
    );
  }
}

class _StripesPainter extends CustomPainter {
  const _StripesPainter();

  // [posizione, altezza] come frazione dell'altezza dello schermo
  static const _bande = [
    [0.12, 0.05],
    [0.24, 0.03],
    [0.38, 0.06],
    [0.52, 0.03],
    [0.66, 0.05],
    [0.80, 0.03],
    [0.92, 0.04],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color.fromRGBO(240, 214, 205, 0.55);
    for (final b in _bande) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * b[0], size.width, size.height * b[1]),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
