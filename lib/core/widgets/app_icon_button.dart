import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/motion_level.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import 'dally_tooltip.dart';

/// Visual style for [AppIconButton].
///
/// [plain] is Dally's default: simple icon with NO circular background fill,
/// while retaining a >= 48 dp touch target, press feedback, semantics and
/// long-press tooltip.
enum AppIconButtonKind { plain, surface, tonal, filled, danger }

/// Canonical icon-only button enforcing >= 48 dp tap targets, single-read
/// semantics + tooltip, and spring press response.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.kind = AppIconButtonKind.plain,
    this.visualSize = 40,
    this.glyphSize = 21,
    this.color,
    this.badge,
    this.tooltip = true,
    this.tooltipMessage,
    this.iconTurns,
    this.enabled = true,
    this.haptic = true,
    this.child,
  });

  final IconData? icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final AppIconButtonKind kind;
  final double visualSize;
  final double glyphSize;
  final Color? color;
  final String? badge;
  final bool tooltip;
  final String? tooltipMessage;
  final double? iconTurns;
  final bool enabled;
  final bool haptic;

  /// Optional custom glyph (e.g. home palette swatch), replacing [icon].
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final active = enabled && onPressed != null;

    final (Color bg, Color fg, Color? border) = switch (kind) {
      AppIconButtonKind.plain => (
          Colors.transparent,
          color ?? t.textPrimary,
          null,
        ),
      AppIconButtonKind.surface => (
          t.surface,
          color ?? t.textPrimary,
          t.border,
        ),
      AppIconButtonKind.tonal => (
          Color.lerp(t.surfaceAlt, t.accent, 0.18)!,
          color ?? t.accent,
          t.accent,
        ),
      AppIconButtonKind.filled => (
          t.accent,
          color ?? t.onAccent,
          null,
        ),
      AppIconButtonKind.danger => (
          Color.lerp(t.surfaceAlt, t.danger, 0.16)!,
          color ?? t.danger,
          t.danger,
        ),
    };

    final targetExtent = visualSize < 48.0 ? 48.0 : visualSize;
    final level = MotionTokens.levelOf(context);
    final hasBadge = badge != null && badge!.isNotEmpty;

    Widget glyph = child ?? Icon(icon, size: glyphSize, color: active ? fg : t.textFaint);
    if (iconTurns != null) {
      glyph = AnimatedRotation(
        turns: iconTurns!,
        duration: level == MotionLevel.off
            ? Duration.zero
            : MotionTokens.fastCurve.settle,
        curve: MotionTokens.spatialCurve(level, MotionTokens.fastCurve).clamped,
        child: glyph,
      );
    }

    Widget control = Pressable(
      kind: PressKind.iconButton,
      enabled: active,
      morphCorners: kind != AppIconButtonKind.plain,
      restRadius: visualSize / 2,
      pressedRadius: 12,
      builder: (context, radius, _) {
        final Widget visual = kind == AppIconButtonKind.plain
            ? SizedBox(
                width: targetExtent,
                height: targetExtent,
                child: Material(
                  color: Colors.transparent,
                  animationDuration: Duration.zero,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: active
                        ? () {
                            if (haptic) DallyHaptics.tick();
                            onPressed!();
                          }
                        : null,
                    child: Center(child: glyph),
                  ),
                ),
              )
            : Material(
                color: Colors.transparent,
                animationDuration: Duration.zero,
                child: InkWell(
                  borderRadius: BorderRadius.circular(radius),
                  onTap: active
                      ? () {
                          if (haptic) DallyHaptics.tick();
                          onPressed!();
                        }
                      : null,
                  child: SizedBox(
                    width: targetExtent,
                    height: targetExtent,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(radius),
                          border: border != null ? Border.all(color: border) : null,
                        ),
                        child: SizedBox(
                          width: visualSize,
                          height: visualSize,
                          child: Center(child: glyph),
                        ),
                      ),
                    ),
                  ),
                ),
              );

        if (!hasBadge) return visual;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            visual,
            Positioned(
              right: 4,
              top: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: BoxDecoration(
                  color: t.danger,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  badge!,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: t.onDanger,
                    height: 1,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (!active) {
      control = Opacity(opacity: 0.42, child: control);
    }

    if (tooltip) {
      control = DallyTooltip(
        message: tooltipMessage ?? semanticLabel,
        child: control,
      );
    }

    return Semantics(
      button: true,
      enabled: active,
      label: semanticLabel,
      child: control,
    );
  }
}
