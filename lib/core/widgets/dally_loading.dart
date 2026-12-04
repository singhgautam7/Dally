import 'package:flutter/material.dart';

import '../motion/motion_level.dart';
import '../motion/shape_loader.dart';
import '../motion/shimmer.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';

/// The app's one loading mark: the icon tile quartered into four accent squares
/// that fade in sequence, 110ms apart, over a 480ms loop. Accent only; on a
/// filled accent button it takes the background colour instead.
///
/// Sizes from the design: 6 inline · 7 in-button · 9 section/game · 10 cold
/// start. [tile] is the size of one square.
class DallyLoadingMark extends StatefulWidget {
  const DallyLoadingMark({super.key, this.tile = 9, this.color});

  const DallyLoadingMark.inline({super.key}) : tile = 6, color = null;
  const DallyLoadingMark.large({super.key}) : tile = 10, color = null;

  final double tile;
  final Color? color;

  @override
  State<DallyLoadingMark> createState() => _DallyLoadingMarkState();
}

class _DallyLoadingMarkState extends State<DallyLoadingMark> {
  @override
  Widget build(BuildContext context) {
    final extent = widget.tile * 2 + widget.tile * 0.3;
    return Semantics(
      label: 'Loading',
      child: ShapeLoader(
        size: (extent * 2.2).clamp(20.0, 48.0),
        color: widget.color ?? context.tokens.accent,
      ),
    );
  }
}

/// A skeleton block using [ShimmerBox] (animated highlight in Expressive,
/// static surface block in Subtle/Off).
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, required this.height, this.radius = 5});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final highlight = Color.lerp(t.surfaceAlt, t.textPrimary, 0.08)!;
    return ShimmerBox(
      width: width,
      height: height,
      radius: radius,
      base: t.surfaceAlt,
      highlight: highlight,
    );
  }
}

/// A skeleton list row — icon block plus two text blocks.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: Insets.s3),
        child: Row(
          children: [
            Skeleton(width: 34, height: 34, radius: 9),
            Gap.h(Insets.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 120, height: 12),
                  Gap(Insets.s2),
                  Skeleton(width: 74, height: 10),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Holds a skeleton for a 250ms minimum then cross-fades 160ms to content, so
/// a fast local read never flashes a loader and a slow one never jumps.
///
/// Nothing under 250ms shows anything at all: pass `ready: true` immediately
/// and this renders the child directly.
class LoadingGate extends StatefulWidget {
  const LoadingGate({
    super.key,
    required this.ready,
    required this.skeleton,
    required this.child,
  });

  final bool ready;
  final Widget skeleton;
  final Widget child;

  @override
  State<LoadingGate> createState() => _LoadingGateState();
}

class _LoadingGateState extends State<LoadingGate> {
  late bool _showChild = widget.ready;
  DateTime? _skeletonSince;

  @override
  void initState() {
    super.initState();
    if (!widget.ready) _skeletonSince = DateTime.now();
  }

  @override
  void didUpdateWidget(LoadingGate old) {
    super.didUpdateWidget(old);
    if (widget.ready && !_showChild) _release();
  }

  Future<void> _release() async {
    final since = _skeletonSince;
    if (since != null) {
      final held = DateTime.now().difference(since);
      const minimum = Duration(milliseconds: 250);
      if (held < minimum) await Future<void>.delayed(minimum - held);
    }
    if (mounted) setState(() => _showChild = true);
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: MotionTokens.levelOf(context) == MotionLevel.off
            ? MotionTokens.fxInstant
            : const Duration(milliseconds: 160),
        switchInCurve: MotionTokens.curveEffects,
        child: _showChild
            ? KeyedSubtree(key: const ValueKey('content'), child: widget.child)
            : KeyedSubtree(key: const ValueKey('skeleton'), child: widget.skeleton),
      );
}

/// Centred mark plus one line naming the work — used for game init and section
/// loads. Never shown for work that finishes inside 250ms.
class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const DallyLoadingMark(),
          if (label != null) ...[
            const Gap(Insets.s4),
            Text(label!,
                textAlign: TextAlign.center,
                style: DallyType.body.copyWith(fontSize: 13, color: t.textFaint)),
          ],
        ],
      ),
    );
  }
}
