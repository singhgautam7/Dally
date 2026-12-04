import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/dally_tokens.dart';
import 'motion_level.dart';
import 'spring_curve.dart';

/// Global bounds of [key] (typically a tapped tile or row) or null when offscreen.
Rect? globalRectOf(GlobalKey key) {
  final o = key.currentContext?.findRenderObject();
  if (o is! RenderBox || !o.attached || !o.hasSize) return null;
  return o.localToGlobal(Offset.zero) & o.size;
}

/// Spring curve between standard & slow (~340ms) for standard container collapses.
final SpringCurve _standardSpringCurve = SpringCurve(
  MotionTokens.springDefault,
  settle: const Duration(milliseconds: 340),
);

/// Container transform transition from [sourceRect] into full screen in
/// Expressive mode, fade-through + 4 dp lift in Subtle, instant cross-fade in Off.
Widget containerTransformTransition(
  BuildContext context,
  Animation<double> animation,
  Widget child, {
  required MotionLevel level,
  Rect? sourceRect,
  Color? color,
}) {
  final tColors = context.tokens;
  final container = color ?? tColors.surface;
  if (level == MotionLevel.off) {
    return FadeTransition(opacity: animation, child: child);
  }

  final fwd = level == MotionLevel.subtle
      ? MotionTokens.subtleCurve
      : MotionTokens.slowCurve;
  final rev = level == MotionLevel.subtle
      ? MotionTokens.subtleCurve.flipped
      : _standardSpringCurve.flipped;
  final fade = Interval(
    0.25,
    math.min(
      1.0,
      0.25 + MotionTokens.fxFast.inMilliseconds / fwd.settle.inMilliseconds,
    ),
    curve: MotionTokens.curveEffects,
  );
  final bounds = level == MotionLevel.expressive ? sourceRect : null;

  return AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final reversing = animation.status == AnimationStatus.reverse;
      final t = (reversing ? rev : fwd).transform(animation.value);
      if (bounds == null) {
        final o = reversing ? animation.value : fade.transform(animation.value);
        return Opacity(
          opacity: o.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 6 * (1 - t.clamp(0.0, 1.0))),
            child: child,
          ),
        );
      }
      final full = Offset.zero & MediaQuery.sizeOf(context);
      final rect = Rect.lerp(bounds, full, t)!;
      final r = math.max(0.0, 16 * (1 - t));
      return Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              clipper: _RectClipper(rect, r),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: container),
                  Opacity(
                    opacity: (reversing
                            ? animation.value
                            : fade.transform(animation.value))
                        .clamp(0.0, 1.0),
                    child: child,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _RectClipper extends CustomClipper<RRect> {
  _RectClipper(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  bool shouldReclip(_RectClipper old) =>
      old.rect != rect || old.radius != radius;
}

Duration containerTransitionDuration(MotionLevel level) => switch (level) {
      MotionLevel.expressive => MotionTokens.slowCurve.settle,
      MotionLevel.subtle => MotionTokens.subtleCurve.settle,
      MotionLevel.off => MotionTokens.fxInstant,
    };
