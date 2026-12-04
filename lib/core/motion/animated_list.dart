import 'package:flutter/material.dart';

import 'motion_level.dart';
import 'spring_curve.dart';

/// List row entry/removal animation ported from Kuber / Mull. Zero ticker at rest
/// for already-present rows; [present] `false` collapses smoothly and calls
/// [onRemoved].
class MotionListItem extends StatefulWidget {
  const MotionListItem({
    super.key,
    required this.child,
    this.present = true,
    this.animateIn = false,
    this.index = 0,
    this.onRemoved,
  });

  final Widget child;
  final bool present;
  final bool animateIn;
  final int index;
  final VoidCallback? onRemoved;

  @override
  State<MotionListItem> createState() => _MotionListItemState();
}

class _MotionListItemState extends State<MotionListItem>
    with TickerProviderStateMixin {
  double _size = 1;
  double _scale = 1;
  double _fade = 1;
  AnimationController? _sizeC;
  AnimationController? _scaleC;
  AnimationController? _fadeC;
  bool _started = false;
  bool _removing = false;

  AnimationController _make(
    double from,
    void Function(double) set, {
    bool unbounded = true,
  }) {
    final c = unbounded
        ? AnimationController.unbounded(vsync: this, value: from)
        : AnimationController(vsync: this, value: from);
    c.addListener(() {
      if (mounted) setState(() => set(c.value));
    });
    return c;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final l = MotionTokens.levelOf(context);
    if (widget.animateIn) _insert(l);
    if (!widget.present) _remove(l);
  }

  @override
  void didUpdateWidget(MotionListItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.present && !widget.present) {
      _remove(MotionTokens.levelOf(context));
    }
  }

  Future<void> _insert(MotionLevel l) async {
    if (l == MotionLevel.off) {
      _fade = 0;
      _fadeC = _make(0, (v) => _fade = v, unbounded: false);
      await _fadeC!
          .animateTo(
            1,
            duration: MotionTokens.fxInstant,
            curve: MotionTokens.curveEffects,
          )
          .orCancel
          .catchError((_) {});
      return;
    }
    final delay = MotionTokens.staggerDelay(l, widget.index);
    _fade = 0;
    _size = 0;
    _fadeC = _make(0, (v) => _fade = v, unbounded: false);
    _sizeC = _make(0, (v) => _size = v.clamp(0.0, 1.0));
    if (l == MotionLevel.expressive) {
      _scale = 0.94;
      _scaleC = _make(0.94, (v) => _scale = v);
    }
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
      if (!mounted || _removing) return;
    }
    _fadeC!.animateTo(
      1,
      duration: MotionTokens.fxFast,
      curve: MotionTokens.curveEffects,
    );
    _sizeC!.springTo(1, MotionTokens.spatial(l, MotionTokens.springStandard));
    _scaleC?.springTo(1, MotionTokens.springDefault);
  }

  Future<void> _remove(MotionLevel l) async {
    if (_removing) return;
    _removing = true;
    _fadeC ??= _make(_fade, (v) => _fade = v, unbounded: false);
    if (l == MotionLevel.off) {
      await _fadeC!
          .animateTo(
            0,
            duration: MotionTokens.fxInstant,
            curve: MotionTokens.curveEffects,
          )
          .orCancel
          .catchError((_) {});
      if (mounted) widget.onRemoved?.call();
      return;
    }
    _sizeC ??= _make(_size, (v) => _size = v.clamp(0.0, 1.0));
    if (l == MotionLevel.expressive) {
      _scaleC ??= _make(_scale, (v) => _scale = v);
      _scaleC!.springTo(0.96, MotionTokens.springFast);
    }
    await _fadeC!
        .animateTo(
          0,
          duration: MotionTokens.fxInstant,
          curve: MotionTokens.curveEffects,
        )
        .orCancel
        .catchError((_) {});
    if (!mounted) return;
    await _sizeC!
        .springTo(0, MotionTokens.spatial(l, MotionTokens.springStandard))
        .orCancel
        .catchError((_) {});
    if (mounted) widget.onRemoved?.call();
  }

  @override
  void dispose() {
    _sizeC?.dispose();
    _scaleC?.dispose();
    _fadeC?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget w = Opacity(opacity: _fade.clamp(0.0, 1.0), child: widget.child);
    if (_scale != 1) {
      w = Transform.scale(scale: _scale, child: w);
    }
    if (_size < 1) {
      w = ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: _size.clamp(0.0, 1.0),
          child: w,
        ),
      );
    }
    return w;
  }
}
