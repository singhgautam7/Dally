import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/wave_tank.dart';

enum WaveVisualStyle { contour, thermal, dots }

WaveVisualStyle waveStyleFromId(String id) => switch (id) {
      'thermal' => WaveVisualStyle.thermal,
      'dots' => WaveVisualStyle.dots,
      _ => WaveVisualStyle.contour,
    };

class RipplePainter extends CustomPainter {
  RipplePainter({
    required this.tank,
    required this.style,
    required this.accent,
    required this.ink,
    required this.wallColor,
    required this.revision,
  });

  final WaveTank tank;
  final WaveVisualStyle style;
  final Color accent;
  final Color ink;
  final Color wallColor;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = tank.cols;
    final rows = tank.rows;
    final cw = size.width / cols;
    final ch = size.height / rows;
    final h = tank.heights;
    final w = tank.walls;

    final wallPaint = Paint()..color = wallColor;
    final crestPaint = Paint()..isAntiAlias = style == WaveVisualStyle.dots;

    for (var r = 0; r < rows; r++) {
      final rowOff = r * cols;
      final top = r * ch;
      for (var c = 0; c < cols; c++) {
        final i = rowOff + c;
        if (w[i] != 0) {
          canvas.drawRect(Rect.fromLTWH(c * cw, top, cw + 0.5, ch + 0.5), wallPaint);
          continue;
        }
        final v = h[i];
        if (v.abs() < 0.015) continue;

        final norm = v.clamp(-1.0, 1.0);
        final strength = norm.abs();

        switch (style) {
          case WaveVisualStyle.contour:
            // Quantised topographic wave bands highlight interference fringes clearly.
            final band = (strength * 4).floor() / 4;
            if (band <= 0) continue;
            crestPaint.color = (norm > 0 ? accent : ink)
                .withValues(alpha: (0.15 + band * 0.72).clamp(0.0, 0.9));
            canvas.drawRect(Rect.fromLTWH(c * cw, top, cw + 0.4, ch + 0.4), crestPaint);
          case WaveVisualStyle.thermal:
            crestPaint.color = (norm > 0 ? accent : ink)
                .withValues(alpha: (strength * 0.85).clamp(0.0, 0.92));
            canvas.drawRect(Rect.fromLTWH(c * cw, top, cw + 0.4, ch + 0.4), crestPaint);
          case WaveVisualStyle.dots:
            final radius = math.min(cw, ch) * 0.48 * strength;
            if (radius < 0.5) continue;
            crestPaint.color = (norm > 0 ? accent : ink).withValues(alpha: 0.85);
            canvas.drawCircle(
              Offset((c + 0.5) * cw, (r + 0.5) * ch),
              radius,
              crestPaint,
            );
        }
      }
    }
  }

  @override
  bool shouldRepaint(RipplePainter old) =>
      old.revision != revision ||
      old.style != style ||
      old.accent != accent ||
      old.ink != ink ||
      old.wallColor != wallColor;
}
