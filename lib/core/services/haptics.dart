import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../motion/haptics.dart';
import '../theme/theme_controller.dart';

/// Game-facing haptic facade synchronized with [DallyHaptics] (throttle +
/// scroll suppression + user setting toggle).
abstract final class Haptics {
  static bool _enabled(WidgetRef ref) {
    final on = ref.read(settingsControllerProvider.select((s) => s.hapticsEnabled));
    DallyHaptics.enabled = on;
    return on;
  }

  /// Toggle, stepper, card flip, or board selection.
  static void selection(WidgetRef ref) {
    if (_enabled(ref)) DallyHaptics.tick();
  }

  /// Gentle move or soft confirmation.
  static void light(WidgetRef ref) {
    if (_enabled(ref)) DallyHaptics.confirm();
  }

  /// Match, win, capture, or threshold trigger.
  static void medium(WidgetRef ref) {
    if (_enabled(ref)) DallyHaptics.threshold();
  }

  /// Collision, loss, or invalid move.
  static void heavy(WidgetRef ref) {
    if (_enabled(ref)) DallyHaptics.reject();
  }
}
