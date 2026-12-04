import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'motion_level.dart';

/// Circular screen reveal for theme/mode/expressive changes (ported from Kuber
/// / Mull):
/// - `Expressive`: captures the pre-change frame, switches theme immediately,
///   and expands a hole from the tapped control (`centerOf(tapContext)`).
/// - `Subtle` / `Off`: swaps immediately without radial capture (or short fade).
class ThemeRipple extends StatefulWidget {
  const ThemeRipple({super.key, required this.child});

  final Widget child;

  static ThemeRippleController? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<_ThemeRippleState>();

  /// Convenience trigger from any control's [BuildContext] with automatic origin
  /// calculation and safe synchronous fallback if no [ThemeRipple] is mounted.
  static Future<void> run(
    BuildContext context,
    FutureOr<void> Function() apply,
  ) async {
    final ctrl = maybeOf(context);
    if (ctrl == null) {
      await apply();
      return;
    }
    await ctrl.trigger(originContext: context, apply: apply);
  }

  @override
  State<ThemeRipple> createState() => _ThemeRippleState();
}

abstract interface class ThemeRippleController {
  Future<void> trigger({
    required BuildContext originContext,
    required FutureOr<void> Function() apply,
  });
}

class _Ripple {
  _Ripple({
    required this.image,
    required this.center,
    required this.controller,
  });

  final ui.Image image;
  final Offset center;
  final AnimationController controller;

  void dispose() {
    controller.dispose();
    image.dispose();
  }
}

class _ThemeRippleState extends State<ThemeRipple>
    with TickerProviderStateMixin
    implements ThemeRippleController {
  final GlobalKey _boundaryKey = GlobalKey();
  _Ripple? _active;
  int _generation = 0;

  @override
  void dispose() {
    _clearActive();
    super.dispose();
  }

  void _clearActive() {
    _active?.controller.dispose();
    _active?.image.dispose();
    _active = null;
  }

  Offset? _originInBoundary(BuildContext originContext) {
    final hostObj = _boundaryKey.currentContext?.findRenderObject();
    final targetObj = originContext.mounted ? originContext.findRenderObject() : null;
    if (hostObj is! RenderBox ||
        !hostObj.attached ||
        targetObj is! RenderBox ||
        !targetObj.attached ||
        !targetObj.hasSize) {
      return null;
    }
    final globalCenter =
        targetObj.localToGlobal(targetObj.size.center(Offset.zero));
    return hostObj.globalToLocal(globalCenter);
  }

  @override
  Future<void> trigger({
    required BuildContext originContext,
    required FutureOr<void> Function() apply,
  }) async {
    final level = MotionTokens.levelOf(context);
    if (level == MotionLevel.off) {
      await apply();
      return;
    }

    final gen = ++_generation;
    final boundaryObj = _boundaryKey.currentContext?.findRenderObject();
    if (boundaryObj is! RenderRepaintBoundary || !boundaryObj.attached) {
      await apply();
      return;
    }

    final size = boundaryObj.size;
    final origin = _originInBoundary(originContext) ?? size.center(Offset.zero);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;

    ui.Image? snapshot;
    try {
      snapshot = await boundaryObj.toImage(pixelRatio: dpr);
    } catch (_) {
      snapshot = null;
    }

    if (!mounted || gen != _generation || snapshot == null) {
      snapshot?.dispose();
      await apply();
      return;
    }

    _clearActive();
    final controller = AnimationController(
      vsync: this,
      duration: level == MotionLevel.subtle
          ? MotionTokens.fxFast
          : MotionTokens.fxSlow,
    );
    final ripple = _Ripple(
      image: snapshot,
      center: origin,
      controller: controller,
    );
    setState(() {
      _active = ripple;
    });

    await apply();
    if (!mounted || gen != _generation) {
      if (identical(_active, ripple)) {
        _clearActive();
      } else {
        ripple.dispose();
      }
      return;
    }

    try {
      await controller.forward();
    } catch (_) {
      // Interrupted or disposed.
    }
    if (mounted && identical(_active, ripple)) {
      setState(_clearActive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _active;
    final level = MotionTokens.levelOf(context);
    final curve = level == MotionLevel.expressive
        ? MotionTokens.curveEffects
        : Curves.easeOut;

    return Stack(
      alignment: Alignment.topLeft,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (r != null)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _RipplePainter(
                  r,
                  fadeOnly: level != MotionLevel.expressive,
                  curve: curve,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.r, {required this.fadeOnly, required this.curve})
      : super(repaint: r.controller);

  final _Ripple r;
  final bool fadeOnly;
  final Curve curve;

  @override
  void paint(Canvas canvas, Size size) {
    final t = r.controller.value;
    final src = Rect.fromLTWH(
      0,
      0,
      r.image.width.toDouble(),
      r.image.height.toDouble(),
    );
    final dst = Offset.zero & size;
    if (fadeOnly) {
      final alpha = (1.0 - curve.transform(t)).clamp(0.0, 1.0);
      canvas.drawImageRect(
        r.image,
        src,
        dst,
        Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
      );
      return;
    }
    final c = r.center;
    final far = math.max(
      math.max((c - dst.topLeft).distance, (c - dst.topRight).distance),
      math.max((c - dst.bottomLeft).distance, (c - dst.bottomRight).distance),
    );
    final radius = far * curve.transform(t);
    final hole = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(dst)
      ..addOval(Rect.fromCircle(center: c, radius: radius));
    canvas.save();
    canvas.clipPath(hole);
    canvas.drawImageRect(r.image, src, dst, Paint());
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RipplePainter o) => o.r != r || o.fadeOnly != fadeOnly;
}
