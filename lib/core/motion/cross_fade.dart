import 'package:flutter/material.dart';

import 'motion_level.dart';

/// Cross-fades [placeholder] into [child] using `fxDefault` on `curveEffects`
/// (`fxInstant` in Off); [shrinkOut] adds an exit scale-down in Expressive.
class SkeletonCrossFade extends StatefulWidget {
  const SkeletonCrossFade({
    super.key,
    required this.loading,
    required this.placeholder,
    required this.child,
    this.shrinkOut = false,
  });

  final bool loading;
  final Widget placeholder;
  final Widget child;
  final bool shrinkOut;

  @override
  State<SkeletonCrossFade> createState() => _SkeletonCrossFadeState();
}

class _SkeletonCrossFadeState extends State<SkeletonCrossFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: widget.loading ? 0 : 1,
  )..addStatusListener((_) {
      if (mounted) setState(() {});
    });

  @override
  void didUpdateWidget(SkeletonCrossFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading == widget.loading) return;
    final off = MotionTokens.levelOf(context) == MotionLevel.off;
    _c.animateTo(
      widget.loading ? 0 : 1,
      duration: off ? MotionTokens.fxInstant : MotionTokens.fxDefault,
      curve: MotionTokens.curveEffects,
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shrink = widget.shrinkOut &&
        MotionTokens.levelOf(context) == MotionLevel.expressive;
    final showChild = !widget.loading || _c.value > 0;
    final showHolder = widget.loading || _c.value < 1;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final out = shrink
            ? (1 -
                    t *
                        (MotionTokens.fxDefault.inMilliseconds /
                            MotionTokens.fxInstant.inMilliseconds))
                .clamp(0.0, 1.0)
            : 1 - t;
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            if (showHolder)
              KeyedSubtree(
                key: const ValueKey('placeholder'),
                child: IgnorePointer(
                  ignoring: !widget.loading,
                  child: Opacity(
                    opacity: out,
                    child: shrink
                        ? Transform.scale(
                            scale: 0.8 + 0.2 * out,
                            child: widget.placeholder,
                          )
                        : widget.placeholder,
                  ),
                ),
              ),
            if (showChild)
              KeyedSubtree(
                key: const ValueKey('content'),
                child: Opacity(opacity: t, child: widget.child),
              ),
          ],
        );
      },
    );
  }
}
