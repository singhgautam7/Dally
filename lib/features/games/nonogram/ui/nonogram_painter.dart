import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/type_scale.dart';
import '../../../../core/util/glyph_cache.dart';
import '../logic/nonogram_game.dart';

enum NonogramStyle { ink, hatch, pixel }

NonogramStyle nonogramStyleFromId(String id) => switch (id) {
      'hatch' => NonogramStyle.hatch,
      'pixel' => NonogramStyle.pixel,
      _ => NonogramStyle.ink,
    };

class NonogramGeometry {
  NonogramGeometry(Size size, NonogramPuzzle puzzle) {
    final n = puzzle.size;
    final maxRowClues = puzzle.rowClues.fold<int>(1, (m, c) => math.max(m, c.length));
    final maxColClues = puzzle.colClues.fold<int>(1, (m, c) => math.max(m, c.length));

    // Proportional gutter reserve so large 15×15 clues stay sharp on tablets & phones.
    final gutterUnitsX = math.max(2.2, maxRowClues * 0.66);
    final gutterUnitsY = math.max(2.2, maxColClues * 0.66);

    cell = math.min(
      size.width / (n + gutterUnitsX),
      size.height / (n + gutterUnitsY),
    );
    gridLeft = gutterUnitsX * cell;
    gridTop = gutterUnitsY * cell;
    gridSide = n * cell;
    origin = Offset(
      math.max(0, (size.width - (gridLeft + gridSide)) / 2),
      math.max(0, (size.height - (gridTop + gridSide)) / 2),
    );
  }

  late final double cell;
  late final double gridLeft;
  late final double gridTop;
  late final double gridSide;
  late final Offset origin;

  (int, int)? cellAt(Offset p, int n) {
    final dx = p.dx - origin.dx - gridLeft;
    final dy = p.dy - origin.dy - gridTop;
    if (dx < 0 || dy < 0 || dx >= gridSide || dy >= gridSide) return null;
    final c = (dx / cell).floor().clamp(0, n - 1);
    final r = (dy / cell).floor().clamp(0, n - 1);
    return (r, c);
  }
}

class NonogramPainter extends CustomPainter {
  NonogramPainter({
    required this.game,
    required this.style,
    required this.tokens,
    required this.revision,
    this.shakeCell,
    this.shakeOffset = 0,
  });

  final NonogramGame game;
  final NonogramStyle style;
  final DallyTokens tokens;
  final int revision;
  final (int, int)? shakeCell;
  final double shakeOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final g = NonogramGeometry(size, game.puzzle);
    final n = game.size;
    final left = g.origin.dx + g.gridLeft;
    final top = g.origin.dy + g.gridTop;

    final clueFontSize = (g.cell * (n >= 15 ? 0.44 : 0.48)).clamp(8.5, 16.0);
    final rowStep = math.min(g.cell * 0.62, clueFontSize * 1.15);

    // Row clues on the left.
    for (var r = 0; r < n; r++) {
      final solved = game.isRowSolved(r);
      final clues = game.puzzle.rowClues[r];
      final cy = top + (r + 0.5) * g.cell;
      for (var k = 0; k < clues.length; k++) {
        final v = clues[clues.length - 1 - k];
        final cx = left - g.cell * 0.42 - k * rowStep;
        GlyphCache.paint(
          canvas,
          Offset(cx, cy),
          '$v',
          DallyType.monoChip.copyWith(
            fontSize: clueFontSize,
            color: solved ? tokens.textFaint.withValues(alpha: 0.45) : tokens.textPrimary,
            fontWeight: solved ? FontWeight.w400 : FontWeight.w600,
          ),
          centred: true,
        );
      }
    }

    // Column clues on the top.
    for (var c = 0; c < n; c++) {
      final solved = game.isColSolved(c);
      final clues = game.puzzle.colClues[c];
      final cx = left + (c + 0.5) * g.cell;
      for (var k = 0; k < clues.length; k++) {
        final v = clues[clues.length - 1 - k];
        final cy = top - g.cell * 0.42 - k * rowStep;
        GlyphCache.paint(
          canvas,
          Offset(cx, cy),
          '$v',
          DallyType.monoChip.copyWith(
            fontSize: clueFontSize,
            color: solved ? tokens.textFaint.withValues(alpha: 0.45) : tokens.textPrimary,
            fontWeight: solved ? FontWeight.w400 : FontWeight.w600,
          ),
          centred: true,
        );
      }
    }

    // Board background.
    final boardRect = Rect.fromLTWH(left, top, g.gridSide, g.gridSide);
    canvas.drawRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(6)),
      Paint()..color = tokens.surface,
    );

    // Cells & marks.
    final fillPaint = Paint()..color = tokens.accent;
    final crossPaint = Paint()
      ..color = tokens.textFaint
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, g.cell * 0.08)
      ..strokeCap = StrokeCap.round;

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final mark = game.at(r, c);
        if (mark == NonogramMark.empty) continue;
        final dx = (shakeCell == (r, c)) ? shakeOffset : 0.0;
        final rect = Rect.fromLTWH(
          left + c * g.cell + dx,
          top + r * g.cell,
          g.cell,
          g.cell,
        );
        if (mark == NonogramMark.filled) {
          final inset = style == NonogramStyle.pixel ? 0.5 : g.cell * 0.1;
          final inner = rect.deflate(inset);
          switch (style) {
            case NonogramStyle.ink:
              canvas.drawRRect(
                RRect.fromRectAndRadius(inner, Radius.circular(g.cell * 0.16)),
                fillPaint,
              );
            case NonogramStyle.hatch:
              canvas.drawRRect(
                RRect.fromRectAndRadius(inner, Radius.circular(g.cell * 0.14)),
                Paint()
                  ..color = tokens.accent
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = math.max(1.4, g.cell * 0.1),
              );
              canvas.drawLine(inner.bottomLeft, inner.topRight,
                  Paint()..color = tokens.accent..strokeWidth = math.max(1.2, g.cell * 0.08));
            case NonogramStyle.pixel:
              canvas.drawRect(inner, fillPaint);
          }
        } else {
          final d = g.cell * 0.28;
          canvas.drawLine(
            rect.center - Offset(d, d),
            rect.center + Offset(d, d),
            crossPaint,
          );
          canvas.drawLine(
            rect.center + Offset(d, -d),
            rect.center + Offset(-d, d),
            crossPaint,
          );
        }
      }
    }

    // Grid lines with crisp 5-cell block dividers.
    final thin = Paint()
      ..color = tokens.border.withValues(alpha: 0.65)
      ..strokeWidth = 0.8;
    final bold = Paint()
      ..color = tokens.textMuted
      ..strokeWidth = 1.6;
    for (var i = 0; i <= n; i++) {
      final major = i == 0 || i == n || (n >= 10 && i % 5 == 0);
      final p = major ? bold : thin;
      final x = left + i * g.cell;
      final y = top + i * g.cell;
      canvas.drawLine(Offset(x, top), Offset(x, top + g.gridSide), p);
      canvas.drawLine(Offset(left, y), Offset(left + g.gridSide, y), p);
    }
  }

  @override
  bool shouldRepaint(NonogramPainter old) =>
      old.revision != revision ||
      old.style != style ||
      old.shakeOffset != shakeOffset ||
      old.shakeCell != shakeCell ||
      old.tokens.palette != tokens.palette ||
      old.tokens.bg != tokens.bg ||
      old.tokens.accent != tokens.accent;
}
