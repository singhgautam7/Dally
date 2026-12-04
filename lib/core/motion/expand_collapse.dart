import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion_level.dart';
import 'spring_curve.dart';

/// Smoothly expands/collapses [child] using clipped height factor + delayed
/// fade-in; when collapsed and settled, places [child] offstage cleanly.
class ExpandCollapse extends StatefulWidget {
  const ExpandCollapse({
    super.key,
    required this.expanded,
    required this.child,
    this.alignment = Alignment.topCenter,
  });

  final bool expanded;
  final Widget child;
  final Alignment alignment;

  @override
  State<ExpandCollapse> createState() => _ExpandCollapseState();
}

class _ExpandCollapseState extends State<ExpandCollapse>
    with TickerProviderStateMixin {
  late final AnimationController _h = AnimationController.unbounded(
    vsync: this,
    value: widget.expanded ? 1 : 0,
  );
  late final AnimationController _f = AnimationController(
    vsync: this,
    value: widget.expanded ? 1 : 0,
  );

  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _hidden = !widget.expanded;
    _h.addListener(_rebuildIfEdge);
  }

  void _rebuildIfEdge() {
    final hidden = !widget.expanded && _h.value <= 0.001;
    if (hidden != _hidden && mounted) setState(() => _hidden = hidden);
  }

  @override
  void didUpdateWidget(ExpandCollapse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded == widget.expanded) return;
    final l = MotionTokens.levelOf(context);
    final open = widget.expanded;
    setState(() => _hidden = false);
    if (l == MotionLevel.off) {
      _h.value = open ? 1 : 0;
      _f.animateTo(
        open ? 1 : 0,
        duration: MotionTokens.fxInstant,
        curve: MotionTokens.curveEffects,
      );
      return;
    }
    _h.springTo(
      open ? 1 : 0,
      MotionTokens.spatial(
        l,
        open ? MotionTokens.springDefault : MotionTokens.springStandard,
      ),
    );
    if (open) {
      const delay = Duration(milliseconds: 40);
      final total = delay + MotionTokens.fxFast;
      _f.animateTo(
        1,
        duration: total,
        curve: Interval(
          delay.inMicroseconds / total.inMicroseconds,
          1,
          curve: MotionTokens.curveEffects,
        ),
      );
    } else {
      _f.animateTo(
        0,
        duration: MotionTokens.fxInstant,
        curve: MotionTokens.curveEffects,
      );
    }
  }

  @override
  void dispose() {
    _h.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hidden = !widget.expanded && _h.value <= 0.001;
    return ClipRect(
      child: AnimatedBuilder(
        animation: _h,
        child: Offstage(
          offstage: hidden,
          child: FadeTransition(opacity: _f, child: widget.child),
        ),
        builder: (context, child) => Align(
          heightFactor: math.max(0.0, _h.value),
          alignment: widget.alignment,
          child: child,
        ),
      ),
    );
  }
}
