import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';

/// Shared selectable / filter pill chip using [Pressable] corner morph (`pill`
/// -> `8 dp`), ink ripple, semantic state, and clear disabled dimming.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.enabled = true,
    this.showCloseWhenSelected = true,
    this.swatchColor,
    this.leading,
    this.minHeight = 36,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool enabled;
  final bool showCloseWhenSelected;
  final Color? swatchColor;
  final Widget? leading;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final active = enabled && onTap != null;
    final fill = selected
        ? Color.lerp(t.surfaceAlt, t.accent, 0.16)!
        : t.surface;
    final borderColor = selected ? t.accent : t.border;
    final textColor = !enabled
        ? t.textFaint
        : selected
            ? t.textPrimary
            : t.textMuted;

    final chip = Semantics(
      button: true,
      selected: selected,
      enabled: active,
      label: label,
      child: Pressable(
        kind: PressKind.chip,
        enabled: active,
        restRadius: minHeight / 2,
        pressedRadius: 8,
        builder: (context, radius, _) {
          final shape = RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: BorderSide(color: borderColor),
          );
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight, minWidth: 44),
            child: Material(
              color: fill,
              animationDuration: Duration.zero,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: active
                    ? () {
                        DallyHaptics.tick();
                        onTap!();
                      }
                    : null,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 13,
                    right: (selected && showCloseWhenSelected) ? 10 : 13,
                    top: 7,
                    bottom: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (swatchColor != null) ...[
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: swatchColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: t.textPrimary.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                        const Gap.h(Insets.s2),
                      ] else if (leading != null) ...[
                        leading!,
                        const Gap.h(Insets.s1),
                      ],
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DallyType.label.copyWith(
                          fontSize: 12.5,
                          color: textColor,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                      if (selected && showCloseWhenSelected) ...[
                        const Gap.h(4),
                        Icon(Icons.close_rounded, size: 13, color: t.accent),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!enabled) {
      return Opacity(opacity: 0.45, child: chip);
    }
    return chip;
  }
}
