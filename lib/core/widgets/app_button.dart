import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';

/// Visual hierarchy for [AppButton] (Mull / Kuber button contract).
enum AppButtonKind { filled, tonal, outline, danger, text }

/// Shared primary/secondary/danger/text action button across Dally.
///
/// Uses [Pressable] for spring scale + corner morph (`pill` -> `10 dp`) and
/// cleanly dims & disables interaction whenever `enabled == false` or
/// `onPressed == null`.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.filled,
    this.leading,
    this.fullWidth = true,
    this.compact = false,
    this.enabled = true,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final Widget? leading;
  final bool fullWidth;
  final bool compact;
  final bool enabled;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final active = enabled && onPressed != null;

    final (Color bg, Color fg, Color? border) = switch ((kind, active)) {
      (AppButtonKind.filled, true) => (t.accent, t.onAccent, null),
      (AppButtonKind.filled, false) => (t.surfaceAlt, t.textFaint, t.border),
      (AppButtonKind.tonal, true) => (
          Color.lerp(t.surfaceAlt, t.accent, 0.14)!,
          t.textPrimary,
          t.border,
        ),
      (AppButtonKind.tonal, false) => (t.surfaceAlt, t.textFaint, t.border),
      (AppButtonKind.outline, true) => (Colors.transparent, t.textPrimary, t.border),
      (AppButtonKind.outline, false) => (Colors.transparent, t.textFaint, t.border),
      (AppButtonKind.danger, true) => (t.danger, t.onDanger, null),
      (AppButtonKind.danger, false) => (t.surfaceAlt, t.textFaint, t.border),
      (AppButtonKind.text, true) => (Colors.transparent, t.accent, null),
      (AppButtonKind.text, false) => (Colors.transparent, t.textFaint, null),
    };

    final vPad = compact ? 10.0 : 14.0;
    final hPad = kind == AppButtonKind.text ? 12.0 : Insets.s4;
    final minHeight = compact ? 44.0 : 48.0;

    final Widget row = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[
          IconTheme(
            data: IconThemeData(color: fg, size: 18),
            child: leading!,
          ),
          const Gap.h(Insets.s2),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: (compact ? DallyType.label : DallyType.bodyStrong).copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );

    final Widget control = Semantics(
      button: true,
      enabled: active,
      label: semanticsLabel ?? label,
      child: Pressable(
        kind: PressKind.button,
        enabled: active,
        restRadius: minHeight / 2,
        pressedRadius: compact ? 8 : 10,
        builder: (context, radius, _) {
          final shape = RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: border != null ? BorderSide(color: border) : BorderSide.none,
          );
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight, minWidth: 48),
            child: Material(
              color: bg,
              animationDuration: Duration.zero,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: active
                    ? () {
                        DallyHaptics.tick();
                        onPressed!();
                      }
                    : null,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
                  child: Center(
                    widthFactor: fullWidth ? null : 1,
                    heightFactor: 1,
                    child: row,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!active) {
      return Opacity(opacity: 0.68, child: control);
    }
    return control;
  }
}
