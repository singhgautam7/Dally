import 'package:flutter/services.dart';

/// Five canonical haptics shared across Dally (ported from Kuber / Mull):
/// - gated by [enabled] (settings switch)
/// - throttled to >= 50 ms between triggers
/// - suppressed while a scroll/fling is active ([scrolling])
/// Independent of [MotionLevel].
abstract final class DallyHaptics {
  static bool enabled = true;
  static bool scrolling = false;

  static const Duration minGap = Duration(milliseconds: 50);

  /// Replaceable clock hook for deterministic unit tests.
  static DateTime Function() now = DateTime.now;
  static DateTime? _last;

  /// Clears throttle state (for tests).
  static void reset() => _last = null;

  static bool _allow() {
    if (!enabled || scrolling) return false;
    final t = now();
    final l = _last;
    if (l != null && t.difference(l) < minGap) return false;
    _last = t;
    return true;
  }

  /// Selection change: switch, chip, segmented control, tab, header action.
  static void tick() {
    if (_allow()) HapticFeedback.selectionClick();
  }

  /// Long press trigger (fired at trigger point, not during hold).
  static void longPress() {
    if (_allow()) HapticFeedback.mediumImpact();
  }

  /// Drag/gesture threshold crossed or decisive board impact.
  static void threshold() {
    if (_allow()) HapticFeedback.mediumImpact();
  }

  /// Save, completion, or gentle confirmation.
  static void confirm() {
    if (_allow()) HapticFeedback.lightImpact();
  }

  /// Invalid action, collision, or failure.
  static void reject() {
    if (_allow()) HapticFeedback.heavyImpact();
  }
}
