import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/motion_level.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';

/// Choice descriptor for [SegmentedToggle].
class SegmentedOption<T> {
  const SegmentedOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Canonical segmented pill toggle replacing `SegmentedSelector`, Settings'
/// `_MiniSegmented`, and the Snake/Ludo pause chip rows.
class SegmentedToggle<T> extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  final List<SegmentedOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final level = MotionTokens.levelOf(context);

    Widget buildSegment(SegmentedOption<T> option) {
      final isSelected = option.value == selected;
      final fill = isSelected ? t.accent : t.surface;
      final fg = isSelected ? t.onAccent : t.textPrimary;
      final border = isSelected ? t.accent : t.border;

      final pill = Semantics(
        button: true,
        selected: isSelected,
        label: option.label,
        child: Pressable(
          kind: PressKind.chip,
          restRadius: compact ? 18.0 : 22.0,
          pressedRadius: 8,
          builder: (context, radius, _) {
            final shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(color: border),
            );
            return TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: fill),
              duration: level == MotionLevel.off
                  ? Duration.zero
                  : MotionTokens.fxFast,
              curve: MotionTokens.curveEffects,
              builder: (context, color, child) => Material(
                color: color,
                animationDuration: Duration.zero,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
              child: InkWell(
                customBorder: shape,
                onTap: () {
                  if (!isSelected) DallyHaptics.tick();
                  onChanged(option.value);
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 12 : Insets.s2,
                    vertical: compact ? 8 : 11,
                  ),
                  child: Center(
                    widthFactor: compact ? 1 : null,
                    heightFactor: 1,
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (compact ? DallyType.label : DallyType.body).copyWith(
                        fontSize: compact ? 12.5 : 14,
                        color: fg,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );

      return compact ? pill : Expanded(child: pill);
    }

    final row = Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) Gap.h(compact ? Insets.s2 : Insets.s2),
          buildSegment(options[i]),
        ],
      ],
    );
    return compact
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: row,
          )
        : row;
  }
}
