import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'spring_curve.dart';

/// How much Dally moves (Kuber / Mull three-level motion system).
enum MotionLevel { expressive, subtle, off }

/// What the user chose in Settings -> Motion. [auto] resolves via [DeviceClass].
enum MotionPreference { auto, expressive, subtle, off }

/// One-off Android RAM classification cached in settings.
enum DeviceClass { unknown, normal, low }

/// When the floating header pill appears as the page scrolls.
enum FloatingHeaderMode { always, scrollUp, scrollStop, off }

/// Total RAM under 3.5 GB (reported as ~3.6 GB on 4 GB devices, ~2.8 GB on
/// 3 GB devices) puts the device in [DeviceClass.low] so [MotionPreference.auto]
/// chooses [MotionLevel.subtle].
const int kLowRamMb = 3584;

DeviceClass classifyDevice({required int? ramMb, bool lowRamFlag = false}) =>
    lowRamFlag || (ramMb != null && ramMb < kLowRamMb)
        ? DeviceClass.low
        : DeviceClass.normal;

/// Effective motion level for [pref] on [device]; OS accessibility flags
/// (`Remove animations` / `accessibleNavigation`) always force [MotionLevel.off].
MotionLevel resolveMotionLevel(
  DeviceClass device, {
  MotionPreference pref = MotionPreference.auto,
  bool systemOff = false,
}) {
  if (systemOff) return MotionLevel.off;
  return switch (pref) {
    MotionPreference.expressive => MotionLevel.expressive,
    MotionPreference.subtle => MotionLevel.subtle,
    MotionPreference.off => MotionLevel.off,
    MotionPreference.auto =>
      device == DeviceClass.low ? MotionLevel.subtle : MotionLevel.expressive,
  };
}

/// True when Android/iOS OS accessibility turns off animations.
bool systemMotionOff(BuildContext context) =>
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
    (MediaQuery.maybeAccessibleNavigationOf(context) ?? false);

/// Motion constants matching Kuber & Mull (`tokens.dart`).
abstract final class MotionTokens {
  // Spatial springs (stiffness, dampingRatio).
  static final SpringDescription springFast = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: 0.90,
  );
  static final SpringDescription springDefault =
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: 350,
        ratio: 0.85,
      );
  static final SpringDescription springStandard =
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: 300,
        ratio: 0.88,
      );
  static final SpringDescription springSlow = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 260,
    ratio: 0.85,
  );
  static final SpringDescription springSubtle =
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: 700,
        ratio: 1.0,
      );

  static final SpringCurve fastCurve =
      SpringCurve(springFast, settle: const Duration(milliseconds: 260));
  static final SpringCurve defaultCurve =
      SpringCurve(springDefault, settle: const Duration(milliseconds: 340));
  static final SpringCurve slowCurve =
      SpringCurve(springSlow, settle: const Duration(milliseconds: 420));
  static final SpringCurve subtleCurve =
      SpringCurve(springSubtle, settle: const Duration(milliseconds: 220));

  // Effects timing.
  static const Duration fxInstant = Duration(milliseconds: 90);
  static const Duration fxFast = Duration(milliseconds: 150);
  static const Duration fxDefault = Duration(milliseconds: 220);
  static const Duration fxSlow = Duration(milliseconds: 340);
  static const Duration digitRoll = Duration(milliseconds: 140);
  static const Curve curveEffects = Cubic(0.2, 0.0, 0.0, 1.0);

  // Scrim & stagger.
  static const double sheetScrim = 0.40;
  static const double menuScrim = 0.22;
  static const Duration staggerStep = Duration(milliseconds: 20);
  static const int staggerCap = 4;

  // Press scale factors.
  static const double pressScaleCard = 0.98;
  static const double pressScaleRow = 0.98;
  static const double pressScaleButton = 0.98;
  static const double pressScaleIconButton = 0.96;
  static const double pressScaleFab = 0.96;
  static const double pressScaleChip = 0.96;
  static const double pressScaleSubtle = 0.99;

  /// Active motion level from [MotionScope]; falls back cleanly when unmounted
  /// (for isolated unit/golden harnesses) using [systemMotionOff].
  static MotionLevel levelOf(BuildContext context) {
    final scope = MotionScope.maybeOf(context);
    if (scope != null) return scope.level;
    return systemMotionOff(context) ? MotionLevel.off : MotionLevel.expressive;
  }

  /// Spring for a spatial transition at [level].
  static SpringDescription spatial(
    MotionLevel level,
    SpringDescription expressive,
  ) =>
      level == MotionLevel.subtle ? springSubtle : expressive;

  /// Wrapped curve for explicit `CurvedAnimation` callers at [level].
  static SpringCurve spatialCurve(MotionLevel level, SpringCurve expressive) =>
      level == MotionLevel.subtle ? subtleCurve : expressive;

  /// Bounded list stagger (`0..4` * 20 ms) in Expressive; zero otherwise.
  static Duration staggerDelay(MotionLevel level, int index) {
    if (level != MotionLevel.expressive || index <= 0) return Duration.zero;
    return staggerStep * math.min(index, staggerCap);
  }
}

/// Provides [level] and [systemOff] down the tree; dependents rebuild only when
/// the effective motion level changes.
class MotionScope extends InheritedWidget {
  const MotionScope({
    super.key,
    required this.level,
    required this.systemOff,
    required super.child,
  });

  final MotionLevel level;
  final bool systemOff;

  static MotionScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MotionScope>();

  @override
  bool updateShouldNotify(MotionScope oldWidget) =>
      oldWidget.level != level || oldWidget.systemOff != systemOff;
}
