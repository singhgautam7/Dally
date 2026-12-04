import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';

/// Shared toggle row backed by Material 3 [Switch] and [Pressable] row
/// feedback. Supports optional [enabled] state that dims and ignores pointer
/// input cleanly when unavailable.
class DallyToggle extends StatelessWidget {
  const DallyToggle({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    final Widget row = Pressable(
      kind: PressKind.row,
      enabled: enabled,
      onTap: enabled
          ? () {
              DallyHaptics.tick();
              onChanged(!value);
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: DallyType.body.copyWith(
                      color: enabled ? t.textPrimary : t.textFaint,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: DallyType.label.copyWith(
                        fontSize: 12,
                        color: enabled ? t.textMuted : t.textFaint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Gap.h(Insets.s3),
            Switch(
              value: value,
              onChanged: enabled
                  ? (v) {
                      DallyHaptics.tick();
                      onChanged(v);
                    }
                  : null,
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) return t.textFaint;
                return states.contains(WidgetState.selected)
                    ? t.onAccent
                    : t.textMuted;
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return t.surfaceAlt;
                }
                return states.contains(WidgetState.selected)
                    ? t.accent
                    : t.surfaceAlt;
              }),
              trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.transparent;
                }
                return t.border;
              }),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );

    final Widget semantic = Semantics(
      toggled: value,
      enabled: enabled,
      label: title,
      child: row,
    );
    return enabled ? semantic : Opacity(opacity: 0.45, child: semantic);
  }
}
