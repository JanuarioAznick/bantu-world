import 'package:flutter/material.dart';

import '../theme/bantu_theme.dart';

/// Signature flowing multi-color wave footer inspired by the official
/// BantuWorld graphic ("BANTUWORLD — Conectando Línguas, Unindo Pessoas.").
/// Uses intrinsic height so it scales gracefully even at 150% text scale.
class BantuWaveFooter extends StatelessWidget {
  final String subtitle;

  const BantuWaveFooter({
    super.key,
    this.subtitle = 'Conectando Línguas, Unindo Pessoas.',
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: 112,
        ),
        child: CustomPaint(
          painter: _BantuWavePainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 44, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'BANTUWORLD',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BantuWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Base light cream backdrop
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = BantuColors.creamBackground,
    );

    // Top warm ribbon (emerald -> gold -> sunset orange -> flame red)
    final ribbonPath = Path()
      ..moveTo(0, size.height * 0.22)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.50,
        size.width * 0.65,
        size.height * 0.08,
        size.width,
        size.height * 0.02,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final warmPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          BantuColors.emeraldVibrant,
          BantuColors.goldBright,
          BantuColors.sunsetOrange,
          BantuColors.flameRed,
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Offset.zero & size);
    canvas.drawPath(ribbonPath, warmPaint);

    // Lower deep forest green wave
    final greenWave = Path()
      ..moveTo(0, size.height * 0.34)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.62,
        size.width * 0.66,
        size.height * 0.22,
        size.width,
        size.height * 0.16,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final greenPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          BantuColors.forestDeep,
          BantuColors.forestRich,
          Color(0xFF07311B),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    canvas.drawPath(greenWave, greenPaint);

    // Subtle golden highlight thread
    final highlightPath = Path()
      ..moveTo(0, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.96,
        size.width,
        size.height * 0.76,
      );
    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = BantuColors.goldBright.withValues(alpha: 0.45);
    canvas.drawPath(highlightPath, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
