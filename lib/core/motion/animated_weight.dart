import 'package:flutter/material.dart';

import 'motion_level.dart';
import 'spring_curve.dart';

/// Animates typography weight cleanly across Dally's bundled static
/// `Space Grotesk` font weights (`w400`, `w500`, `w600`, `w700`).
///
/// Expressive: steps smoothly on `springFast`. Subtle/Off: snaps immediately.
class AnimatedWeight extends StatefulWidget {
  const AnimatedWeight({
    super.key,
    required this.text,
    required this.style,
    required this.bold,
    this.restWeight = FontWeight.w500,
    this.boldWeight = FontWeight.w700,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final bool bold;
  final FontWeight restWeight;
  final FontWeight boldWeight;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  State<AnimatedWeight> createState() => _AnimatedWeightState();
}

class _AnimatedWeightState extends State<AnimatedWeight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: widget.bold ? 1 : 0,
  );

  @override
  void didUpdateWidget(AnimatedWeight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bold == widget.bold) return;
    final target = widget.bold ? 1.0 : 0.0;
    if (MotionTokens.levelOf(context) != MotionLevel.expressive) {
      _c.value = target;
    } else {
      _c.springTo(target, MotionTokens.springFast);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final w = _snapStaticWeight(
            widget.restWeight.value,
            widget.boldWeight.value,
            _c.value,
          );
          return Text(
            widget.text,
            maxLines: widget.maxLines,
            overflow: widget.overflow,
            textAlign: widget.textAlign,
            style: widget.style.copyWith(fontWeight: w),
          );
        },
      );
}

const List<(int, FontWeight)> _bundledWeights = [
  (400, FontWeight.w400),
  (500, FontWeight.w500),
  (600, FontWeight.w600),
  (700, FontWeight.w700),
];

FontWeight _snapStaticWeight(int from, int to, double t) {
  final targetVal = (from + (to - from) * t.clamp(0.0, 1.0)).round();
  var best = _bundledWeights.first.$2;
  var bestDist = 9999;
  for (final (val, w) in _bundledWeights) {
    final d = (val - targetVal).abs();
    if (d < bestDist) {
      bestDist = d;
      best = w;
    }
  }
  return best;
}
