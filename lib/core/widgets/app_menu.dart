import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/motion_level.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';

/// Menu option shown by [showAppMenu].
class AppMenuItem<T> {
  const AppMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.danger = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool danger;
}

/// Anchored popup menu matching Kuber / Mull motion and token styling.
Future<T?> showAppMenu<T>({
  required BuildContext context,
  required List<AppMenuItem<T>> items,
  RelativeRect? position,
}) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
  final box = context.findRenderObject() as RenderBox?;
  final rect = position ??
      (overlay != null && box != null
          ? RelativeRect.fromRect(
              Rect.fromPoints(
                box.localToGlobal(Offset.zero, ancestor: overlay),
                box.localToGlobal(box.size.bottomRight(Offset.zero),
                    ancestor: overlay),
              ),
              Offset.zero & overlay.size,
            )
          : const RelativeRect.fromLTRB(100, 100, 16, 16));

  final level = MotionTokens.levelOf(context);
  final media = MediaQuery.of(context);
  final viewW = media.size.width;
  final viewH = media.size.height;
  final pad = media.padding;
  final safeTop = pad.top + 8;
  final safeRight = math.max(pad.right + 12, rect.right);
  final maxHeight = math.max(160.0, viewH - safeTop - pad.bottom - 16);
  final clampedTop = rect.top + 8 <= safeTop ? safeTop : math.min(rect.top + 8, viewH - pad.bottom - 120);
  final clampedRight =
      safeRight.clamp(12.0, math.max(12.0, viewW - 196.0)).toDouble();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss menu',
    barrierColor: Colors.black.withValues(alpha: MotionTokens.menuScrim),
    transitionDuration: level == MotionLevel.off
        ? MotionTokens.fxInstant
        : MotionTokens.fxFast,
    pageBuilder: (ctx, _, _) => Stack(
      children: [
        Positioned(
          top: clampedTop,
          right: clampedRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              child: _MenuCard<T>(items: items),
            ),
          ),
        ),
      ],
    ),
    transitionBuilder: (ctx, anim, _, child) {
      final t = MotionTokens.curveEffects.transform(anim.value);
      return FadeTransition(
        opacity: anim,
        child: Transform.scale(
          scale: level == MotionLevel.expressive ? 0.94 + 0.06 * t : 1.0,
          alignment: Alignment.topRight,
          child: child,
        ),
      );
    },
  );
}

class _MenuCard<T> extends StatelessWidget {
  const _MenuCard({required this.items});

  final List<AppMenuItem<T>> items;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.surface,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.containerBR,
        side: BorderSide(color: t.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items)
              Pressable(
                kind: PressKind.row,
                onTap: () {
                  DallyHaptics.tick();
                  Navigator.of(context).pop(item.value);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.s4,
                    vertical: 13,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.icon != null) ...[
                        Icon(
                          item.icon,
                          size: 18,
                          color: item.danger ? t.danger : t.textMuted,
                        ),
                        const Gap.h(Insets.s3),
                      ],
                      Flexible(
                        child: Text(
                          item.label,
                          style: DallyType.body.copyWith(
                            color: item.danger ? t.danger : t.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
