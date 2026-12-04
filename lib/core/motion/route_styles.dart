import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'container_transform.dart';
import 'motion_level.dart';
import 'spring_curve.dart';

/// Bottom sheet animation style calibrated to [MotionLevel].
AnimationStyle sheetStyle(BuildContext context) => _style(
      MotionTokens.levelOf(context),
      MotionTokens.slowCurve,
      reverse: MotionTokens.defaultCurve,
    );

/// Dialog animation style calibrated to [MotionLevel].
AnimationStyle dialogStyle(BuildContext context) => _style(
      MotionTokens.levelOf(context),
      MotionTokens.defaultCurve,
    );

AnimationStyle _style(
  MotionLevel level,
  SpringCurve spring, {
  SpringCurve? reverse,
}) {
  if (level == MotionLevel.off) {
    return const AnimationStyle(
      curve: Curves.linear,
      duration: MotionTokens.fxInstant,
      reverseCurve: Curves.linear,
      reverseDuration: MotionTokens.fxInstant,
    );
  }
  final inC = MotionTokens.spatialCurve(level, spring);
  final outC =
      level == MotionLevel.subtle ? MotionTokens.subtleCurve : (reverse ?? spring);
  return AnimationStyle(
    curve: inC.clamped,
    duration: inC.settle,
    reverseCurve: outC.clamped,
    reverseDuration: outC.settle,
  );
}

Duration appTransitionDuration(MotionLevel level) => switch (level) {
      MotionLevel.expressive => MotionTokens.defaultCurve.settle,
      MotionLevel.subtle => MotionTokens.subtleCurve.settle,
      MotionLevel.off => MotionTokens.fxInstant,
    };

/// Shared-axis slide + fade forward transition matching [MotionLevel] (or
/// container transform when [sourceRect] is provided).
Widget buildAppPageTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child, {
  Rect? sourceRect,
  Color? containerColor,
}) {
  final level = MotionTokens.levelOf(context);
  if (sourceRect != null) {
    return containerTransformTransition(
      context,
      animation,
      child,
      level: level,
      sourceRect: sourceRect,
      color: containerColor,
    );
  }
  if (level == MotionLevel.off) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: MotionTokens.curveEffects,
      ),
      child: child,
    );
  }
  final curve = MotionTokens.spatialCurve(level, MotionTokens.defaultCurve).clamped;
  final slideDist = level == MotionLevel.expressive ? 0.08 : 0.03;
  final inPos = Tween<Offset>(
    begin: Offset(slideDist, 0),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: animation, curve: curve));
  final fade = CurvedAnimation(
    parent: animation,
    curve: const Interval(0.0, 0.72, curve: MotionTokens.curveEffects),
  );
  return FadeTransition(
    opacity: fade,
    child: SlideTransition(position: inPos, child: child),
  );
}

/// Convenience [GoRouter] page wrapping [child] in Dally's motion-aware
/// transition.
CustomTransitionPage<T> motionPage<T>({
  required LocalKey key,
  required BuildContext context,
  required Widget child,
  Rect? sourceRect,
  Color? containerColor,
}) {
  final level = MotionTokens.levelOf(context);
  final dur = sourceRect != null
      ? containerTransitionDuration(level)
      : appTransitionDuration(level);
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: dur,
    reverseTransitionDuration: dur,
    transitionsBuilder: (ctx, animation, secondaryAnimation, pageChild) =>
        buildAppPageTransition(
      ctx,
      animation,
      secondaryAnimation,
      pageChild,
      sourceRect: sourceRect,
      containerColor: containerColor,
    ),
  );
}
