import 'package:flutter/painting.dart';

/// Shared bounded cache of laid-out [TextPainter] glyphs for custom-painted
/// boards, cards, dice, coins, and puzzle grids. Keeps animation frames free
/// of repeated paragraph layout allocations.
class GlyphCache {
  GlyphCache._();

  static const int _maxEntries = 320;
  static final Map<(String, int, int, int, int), TextPainter> _cache = {};

  static void paint(
    Canvas canvas,
    Offset at,
    String text,
    TextStyle style, {
    bool centred = false,
  }) {
    final key = (
      text,
      style.fontFamily?.hashCode ?? 0,
      ((style.fontSize ?? 14) * 10).round(),
      style.fontWeight?.value ?? 400,
      style.color?.toARGB32() ?? 0,
    );
    var tp = _cache[key];
    if (tp == null) {
      if (_cache.length >= _maxEntries) _cache.clear();
      tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      _cache[key] = tp;
    }
    tp.paint(canvas, centred ? at - Offset(tp.width / 2, tp.height / 2) : at);
  }
}
