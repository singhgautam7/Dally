import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/life_sim.dart';

enum LifeCellStyle { square, dot, soft }

LifeCellStyle lifeCellStyleFromId(String id) => switch (id) {
      'dot' => LifeCellStyle.dot,
      'soft' => LifeCellStyle.soft,
      _ => LifeCellStyle.square,
    };

class LifePainter extends CustomPainter {
  LifePainter({
    required this.sim,
    required this.style,
    required this.fadeByAge,
    required this.accent,
    required this.gridColor,
    required this.revision,
  });

  final LifeSim sim;
  final LifeCellStyle style;
  final bool fadeByAge;
  final Color accent;
  final Color gridColor;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = sim.cols;
    final rows = sim.rows;
    final cw = size.width / cols;
    final ch = size.height / rows;
    final paint = Paint()..isAntiAlias = style != LifeCellStyle.square;

    // Subtle hairline mesh helps orientation without competing with cells.
    if (cw >= 10) {
      final line = Paint()
        ..color = gridColor.withValues(alpha: 0.25)
        ..strokeWidth = 0.6;
      for (var c = 1; c < cols; c++) {
        final x = c * cw;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      }
      for (var r = 1; r < rows; r++) {
        final y = r * ch;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
    }

    final cells = sim.cells;
    final age = sim.age;
    final inset = math.min(cw, ch) * 0.1;

    for (var r = 0; r < rows; r++) {
      final rowOff = r * cols;
      final top = r * ch;
      for (var c = 0; c < cols; c++) {
        final i = rowOff + c;
        if (cells[i] == 0) continue;

        final a = fadeByAge
            ? (1.0 - (math.min(age[i], 24) / 24) * 0.55).clamp(0.45, 1.0)
            : 1.0;
        paint.color = accent.withValues(alpha: a);

        final rect = Rect.fromLTWH(c * cw + inset, top + inset, cw - inset * 2, ch - inset * 2);
        switch (style) {
          case LifeCellStyle.square:
            canvas.drawRect(rect, paint);
          case LifeCellStyle.dot:
            canvas.drawCircle(rect.center, math.min(rect.width, rect.height) * 0.45, paint);
          case LifeCellStyle.soft:
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide * 0.3)),
              paint,
            );
        }
      }
    }
  }

  @override
  bool shouldRepaint(LifePainter old) =>
      old.revision != revision ||
      old.style != style ||
      old.fadeByAge != fadeByAge ||
      old.accent != accent ||
      old.gridColor != gridColor;
}
