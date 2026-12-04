import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/type_scale.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/dally_toggle.dart';

String floatingHeaderModeName(FloatingHeaderMode mode) => switch (mode) {
      FloatingHeaderMode.always => 'Always',
      FloatingHeaderMode.scrollUp => 'When scrolling up',
      FloatingHeaderMode.scrollStop => 'When scrolling stops',
      FloatingHeaderMode.off => 'Off',
    };

/// Settings sheet for Floating Header (`Always`, `When scrolling up`,
/// `When scrolling stops`, `Off`) with live mini scroll-preview cards.
Future<void> showFloatingHeaderSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context: context,
      title: 'Floating header',
      description: 'The top header follows you as a floating pill on scroll.',
      showClose: true,
      actions: AppButton(
        label: 'Done',
        onPressed: () => Navigator.of(context).pop(),
      ),
      builder: (context) => const _FloatingHeaderBody(),
    );

const List<(FloatingHeaderMode, String)> _modes = [
  (FloatingHeaderMode.always, 'Always'),
  (FloatingHeaderMode.scrollUp, 'When scrolling up'),
  (FloatingHeaderMode.scrollStop, 'When scrolling stops'),
];

class _FloatingHeaderBody extends ConsumerStatefulWidget {
  const _FloatingHeaderBody();

  @override
  ConsumerState<_FloatingHeaderBody> createState() => _FloatingHeaderBodyState();
}

class _FloatingHeaderBodyState extends ConsumerState<_FloatingHeaderBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = systemMotionOff(context) ||
        MotionTokens.levelOf(context) == MotionLevel.off;
    if (_still) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final mode = ref.watch(floatingHeaderModeProvider);
    final ctl = ref.read(settingsControllerProvider.notifier);
    final enabled = mode != FloatingHeaderMode.off;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DallyToggle(
          title: 'Floating header',
          subtitle: enabled
              ? 'Turns into a floating pill as you scroll'
              : 'Scrolls away with the page',
          value: enabled,
          onChanged: (on) {
            DallyHaptics.tick();
            ctl.setFloatingHeaderMode(
              on ? FloatingHeaderMode.always : FloatingHeaderMode.off,
            );
          },
        ),
        const Gap(Insets.s3),
        Text(
          'SHOW THE PILL',
          style: DallyType.label.copyWith(
            fontSize: 10.5,
            letterSpacing: 1.4,
            color: t.textMuted,
          ),
        ),
        const Gap(Insets.s2),
        for (final (m, label) in _modes) ...[
          _OptionCard(
            mode: m,
            label: label,
            selected: enabled && mode == m,
            enabled: enabled,
            still: _still,
            clock: _loop,
            onTap: () {
              DallyHaptics.tick();
              ctl.setFloatingHeaderMode(m);
            },
          ),
          const Gap(Insets.s2),
        ],
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.mode,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.still,
    required this.clock,
    required this.onTap,
  });

  final FloatingHeaderMode mode;
  final String label;
  final bool selected;
  final bool enabled;
  final bool still;
  final AnimationController clock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Pressable(
        kind: PressKind.card,
        enabled: enabled,
        child: Material(
          color: selected
              ? Color.lerp(t.surfaceAlt, t.accent, 0.14)
              : t.surfaceAlt,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.containerBR,
            side: BorderSide(
              color: selected ? t.accent : t.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(Insets.s3),
              child: Row(
                children: [
                  SizedBox(
                    width: 68,
                    height: 56,
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: clock,
                        builder: (context, _) => CustomPaint(
                          painter: _MiniPagePainter(
                            mode: mode,
                            t: still ? 0.55 : clock.value,
                            tokens: t,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Gap.h(Insets.s3),
                  Expanded(
                    child: Text(
                      label,
                      style: DallyType.bodyStrong.copyWith(
                        color: enabled ? t.textPrimary : t.textFaint,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: selected ? t.accent : t.textFaint,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return enabled ? card : Opacity(opacity: 0.45, child: card);
  }
}

class _MiniPagePainter extends CustomPainter {
  _MiniPagePainter({
    required this.mode,
    required this.t,
    required this.tokens,
  });

  final FloatingHeaderMode mode;
  final double t;
  final DallyTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final bgRect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(bgRect, const Radius.circular(8)));
    canvas.drawRect(bgRect, Paint()..color = tokens.bg);

    // Mini tiles scrolling upward then back down.
    final scroll = t < 0.45
        ? t / 0.45
        : (t < 0.70 ? 1.0 - (t - 0.45) / 0.25 : 0.0);
    final linePaint = Paint()..color = tokens.surfaceAlt;
    for (var i = 0; i < 4; i++) {
      final y = 18.0 + i * 14.0 - scroll * 18.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(8, y, size.width - 16, 9),
          const Radius.circular(3),
        ),
        linePaint,
      );
    }

    final pillOpacity = switch (mode) {
      FloatingHeaderMode.always => 1.0,
      FloatingHeaderMode.scrollUp => (t < 0.42) ? 0.0 : 1.0,
      FloatingHeaderMode.scrollStop => (t > 0.70 || (t > 0.45 && t < 0.55)) ? 1.0 : 0.0,
      FloatingHeaderMode.off => 0.0,
    };

    if (pillOpacity > 0.01) {
      final pillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 5, size.width - 12, 12),
        const Radius.circular(999),
      );
      canvas.drawRRect(
        pillRect,
        Paint()..color = tokens.surface.withValues(alpha: pillOpacity),
      );
      canvas.drawRRect(
        pillRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = tokens.accent.withValues(alpha: 0.7 * pillOpacity),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MiniPagePainter old) =>
      old.t != t || old.mode != mode || old.tokens != tokens;
}
