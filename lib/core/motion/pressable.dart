import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'haptics.dart';
import 'motion_level.dart';
import 'spring_curve.dart';

/// What is being pressed: determines press scale and whether corners morph.
enum PressKind { card, row, button, iconButton, fab, chip }

/// Tactile press response ported from Kuber / Mull:
/// - `Expressive`: scale down on springFast, release on springDefault/springFast;
///   buttons/iconButtons/chips also morph corner radius on spring.
/// - `Subtle`: gentler scale (.99 for card/row/button) on springSubtle.
/// - `Off`: no scale animation; corner morph snaps immediately if enabled.
/// Zero tickers run at rest; drags past touch slop cancel the press cleanly.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    this.child,
    this.builder,
    this.onTap,
    this.onLongPress,
    this.kind = PressKind.card,
    this.restRadius,
    this.pressedRadius,
    this.morphCorners,
    this.enabled = true,
  }) : assert((child == null) != (builder == null));

  final Widget? child;
  final Widget Function(BuildContext context, double radius, double pressed)?
      builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final PressKind kind;
  final double? restRadius;
  final double? pressedRadius;
  final bool? morphCorners;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _v = ValueNotifier<double>(0);
  AnimationController? _c;
  Offset? _down;

  AnimationController get _ctrl => _c ??=
      AnimationController.unbounded(vsync: this)..addListener(_sync);

  void _sync() => _v.value = _c!.value;

  @override
  void dispose() {
    _c?.dispose();
    _v.dispose();
    super.dispose();
  }

  bool get _morphs =>
      widget.morphCorners ??
      switch (widget.kind) {
        PressKind.card || PressKind.row => false,
        _ => true,
      };

  double _scale(MotionLevel l) {
    if (l == MotionLevel.off) return 1;
    if (l == MotionLevel.subtle) {
      return switch (widget.kind) {
        PressKind.card || PressKind.row || PressKind.button =>
          MotionTokens.pressScaleSubtle,
        _ => 1,
      };
    }
    return switch (widget.kind) {
      PressKind.card || PressKind.row => MotionTokens.pressScaleCard,
      PressKind.button || PressKind.iconButton => 1,
      PressKind.fab => MotionTokens.pressScaleFab,
      PressKind.chip => MotionTokens.pressScaleChip,
    };
  }

  double get _rest =>
      widget.restRadius ??
      switch (widget.kind) {
        PressKind.button || PressKind.iconButton => 24,
        PressKind.fab => 16,
        PressKind.chip => 18,
        _ => 14,
      };

  double get _pressed =>
      widget.pressedRadius ??
      switch (widget.kind) {
        PressKind.button => 10,
        PressKind.iconButton || PressKind.fab => 12,
        PressKind.chip => 8,
        _ => _rest,
      };

  void _press(PointerDownEvent e) {
    if (!widget.enabled) return;
    final l = MotionTokens.levelOf(context);
    if (l == MotionLevel.off && !_morphs) return;
    _down = e.position;
    if (l == MotionLevel.off) {
      _v.value = 1;
      return;
    }
    _ctrl.springTo(1, MotionTokens.spatial(l, MotionTokens.springFast));
  }

  void _release([PointerEvent? e]) {
    if (_down == null) return;
    _down = null;
    final l = MotionTokens.levelOf(context);
    if (l == MotionLevel.off) {
      _v.value = 0;
      return;
    }
    final up = _morphs ? MotionTokens.springFast : MotionTokens.springDefault;
    _ctrl.springTo(0, MotionTokens.spatial(l, up));
  }

  void _move(PointerMoveEvent e) {
    final d = _down;
    if (d != null && (e.position - d).distance > kTouchSlop) _release();
  }

  @override
  Widget build(BuildContext context) {
    final level = MotionTokens.levelOf(context);
    final scale = _scale(level);
    final morph = _morphs;
    final rest = _rest;
    final pressed = _pressed;

    Widget body = AnimatedBuilder(
      animation: _v,
      child: widget.child,
      builder: (context, child) {
        final v = _v.value;
        final inner = widget.builder?.call(
              context,
              morph ? math.max(0.0, rest + (pressed - rest) * v) : rest,
              v,
            ) ??
            child!;
        if (scale == 1) return inner;
        return Transform.scale(scale: 1 + (scale - 1) * v, child: inner);
      },
    );
    if (widget.onTap != null || widget.onLongPress != null) {
      body = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onTap : null,
        onLongPress: widget.enabled && widget.onLongPress != null
            ? () {
                DallyHaptics.longPress();
                widget.onLongPress!();
              }
            : null,
        child: body,
      );
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _press,
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: body,
    );
  }
}
