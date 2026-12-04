import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Bridges a physics [SpringDescription] into Flutter's [Curve] API so standard
/// route transitions and sheets move on the exact same spring dynamics.
class SpringCurve extends Curve {
  const SpringCurve(this.spring, {required this.settle});

  final SpringDescription spring;

  /// Nominal settling time for route/sheet `duration` values.
  final Duration settle;

  @override
  double transformInternal(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    final sim = SpringSimulation(
      spring,
      0,
      1,
      0,
      tolerance: const Tolerance(distance: 0.0005, velocity: 0.005),
    );
    return sim.x(t * (settle.inMicroseconds / Duration.microsecondsPerSecond));
  }

  /// Clamped wrapper for routes/clips where an overshoot past `1.0` would
  /// reveal an edge or negative radius.
  Curve get clamped => _ClampedCurve(this);
}

class _ClampedCurve extends Curve {
  const _ClampedCurve(this.inner);

  final Curve inner;

  @override
  double transformInternal(double t) =>
      inner.transformInternal(t).clamp(0.0, 1.0);
}

extension SpringControllerX on AnimationController {
  /// Drives an unbounded controller to [target] on [spring] preserving velocity.
  TickerFuture springTo(
    double target,
    SpringDescription spring, {
    Tolerance tolerance = const Tolerance(distance: 0.001, velocity: 0.005),
  }) {
    final sim = SpringSimulation(
      spring,
      value,
      target,
      velocity,
      tolerance: tolerance,
    );
    final future = animateWith(sim);
    future.then((_) {
      if (isAnimating) return;
      try {
        value = target;
      } catch (_) {
        // Ignore if disposed before settling.
      }
    });
    return future;
  }
}
