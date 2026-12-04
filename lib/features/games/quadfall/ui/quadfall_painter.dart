import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/dally_tokens.dart';
import '../logic/quadfall_game.dart';

enum QuadfallStyle { blocks, hairline, pixel }

QuadfallStyle quadfallStyleFromId(String id) => switch (id) {
      'hairline' => QuadfallStyle.hairline,
      'pixel' => QuadfallStyle.pixel,
      _ => QuadfallStyle.blocks,
    };

/// Harmonious palette-derived shades per polyomino family so each silhouette
/// reads distinct without breaking theme harmony.
Color _toneFor(PolyType type, DallyTokens t, {bool active = false}) {
  final base = active ? t.accent : t.accent;
  final mixTarget = t.isDark ? t.textPrimary : t.textMuted;
  return switch (type) {
    PolyType.I => Color.lerp(base, t.success, 0.28)!,
    PolyType.O => base,
    PolyType.T => Color.lerp(base, mixTarget, 0.22)!,
    PolyType.S => Color.lerp(t.success, base, 0.45)!,
    PolyType.Z => Color.lerp(t.danger, base, 0.45)!,
    PolyType.J => Color.lerp(base, mixTarget, 0.36)!,
    PolyType.L => Color.lerp(Color.lerp(t.danger, t.success, 0.45)!, base, 0.35)!,
  };
}

void paintQuadCell(
  Canvas canvas,
  Rect rect,
  Color color,
  QuadfallStyle style, {
  required Color highlight,
}) {
  switch (style) {
    case QuadfallStyle.blocks:
      final r = RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.2));
      canvas.drawRRect(r, Paint()..color = color);
      canvas.drawRRect(
        r.deflate(rect.width * 0.24),
        Paint()..color = highlight.withValues(alpha: 0.16),
      );
    case QuadfallStyle.hairline:
      final r = RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.18));
      canvas.drawRRect(
        r.deflate(0.75),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(rect.center, rect.width * 0.14, Paint()..color = color);
    case QuadfallStyle.pixel:
      canvas.drawRect(rect, Paint()..color = color);
      canvas.drawRect(
        rect.deflate(rect.width * 0.26),
        Paint()..color = highlight.withValues(alpha: 0.2),
      );
  }
}

class QuadfallPainter extends CustomPainter {
  QuadfallPainter({
    required this.game,
    required this.style,
    required this.tokens,
    required this.clearFlash,
    required this.revision,
  });

  final QuadfallGame game;
  final QuadfallStyle style;
  final DallyTokens tokens;

  /// 0..1 brief flash alpha on completed lines before clearing settles.
  final double clearFlash;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / QuadfallGame.cols;
    final cellH = size.height / QuadfallGame.rows;
    final cell = math.min(cellW, cellH);

    // Subtle interior grid hairlines.
    final gridPaint = Paint()
      ..color = tokens.border.withValues(alpha: 0.35)
      ..strokeWidth = 0.6;
    for (var c = 1; c < QuadfallGame.cols; c++) {
      final x = c * cell;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var r = 1; r < QuadfallGame.rows; r++) {
      final y = r * cell;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final gap = math.max(1.0, cell * 0.08);
    Rect cellRect(int c, int r) => Rect.fromLTWH(
          c * cell + gap / 2,
          r * cell + gap / 2,
          cell - gap,
          cell - gap,
        );

    // Locked blocks.
    for (var r = 0; r < QuadfallGame.rows; r++) {
      for (var c = 0; c < QuadfallGame.cols; c++) {
        final type = game.at(c, r);
        if (type == null) continue;
        paintQuadCell(
          canvas,
          cellRect(c, r),
          _toneFor(type, tokens),
          style,
          highlight: tokens.onAccent,
        );
      }
    }

    if (!game.gameOver) {
      // Ghost projection outline.
      if (game.showGhost) {
        final ghostPaint = Paint()
          ..color = tokens.accent.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        for (final (c, r) in game.ghostCells) {
          final rect = cellRect(c, r);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.deflate(0.7), Radius.circular(rect.width * 0.16)),
            ghostPaint,
          );
        }
      }

      // Active falling piece.
      final activeColor = _toneFor(game.activeType, tokens, active: true);
      for (final (c, r) in game.activeCells) {
        paintQuadCell(
          canvas,
          cellRect(c, r),
          activeColor,
          style,
          highlight: tokens.onAccent,
        );
      }
    }

    if (clearFlash > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = tokens.accent.withValues(alpha: clearFlash * 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(QuadfallPainter old) =>
      old.revision != revision ||
      old.style != style ||
      old.clearFlash != clearFlash ||
      old.tokens.palette != tokens.palette ||
      old.tokens.bg != tokens.bg ||
      old.tokens.accent != tokens.accent;
}

class MiniPolyomino extends StatelessWidget {
  const MiniPolyomino({
    super.key,
    required this.type,
    required this.style,
    this.size = 44,
    this.dimmed = false,
  });

  final PolyType? type;
  final QuadfallStyle style;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      width: size,
      height: size * 0.72,
      child: type == null
          ? const SizedBox.shrink()
          : Opacity(
              opacity: dimmed ? 0.38 : 1,
              child: CustomPaint(
                painter: _MiniPolyPainter(type!, style, t),
              ),
            ),
    );
  }
}

class _MiniPolyPainter extends CustomPainter {
  _MiniPolyPainter(this.type, this.style, this.tokens);
  final PolyType type;
  final QuadfallStyle style;
  final DallyTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final cells = QuadfallGame.shapeCells(type, 0);
    var minX = 4, maxX = 0, minY = 4, maxY = 0;
    for (final (x, y) in cells) {
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
    final w = maxX - minX + 1;
    final h = maxY - minY + 1;
    final cell = math.min(size.width / math.max(w, 2), size.height / math.max(h, 2)) * 0.86;
    final ox = (size.width - w * cell) / 2;
    final oy = (size.height - h * cell) / 2;
    final gap = math.max(1.0, cell * 0.08);
    final color = _toneFor(type, tokens, active: true);
    for (final (x, y) in cells) {
      paintQuadCell(
        canvas,
        Rect.fromLTWH(
          ox + (x - minX) * cell + gap / 2,
          oy + (y - minY) * cell + gap / 2,
          cell - gap,
          cell - gap,
        ),
        color,
        style,
        highlight: tokens.onAccent,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniPolyPainter old) =>
      old.type != type || old.style != style || old.tokens.accent != tokens.accent;
}
