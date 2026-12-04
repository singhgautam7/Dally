import 'package:flutter/material.dart';

import '../theme/dally_tokens.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';

/// `< label >` — steps through an ordered list of options using [AppIconButton].
class OptionStepper extends StatelessWidget {
  const OptionStepper({
    super.key,
    required this.value,
    required this.subtitle,
    required this.onPrev,
    required this.onNext,
    this.canPrev = true,
    this.canNext = true,
  });

  final String value;
  final String? subtitle;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final bool canPrev;
  final bool canNext;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppIconButton(
            icon: Icons.chevron_left_rounded,
            semanticLabel: 'Previous',
            kind: AppIconButtonKind.plain,
            visualSize: 48,
            glyphSize: 26,
            onPressed: canPrev ? onPrev : null,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  value,
                  textAlign: TextAlign.center,
                  style: DallyType.title.copyWith(
                    fontSize: 19,
                    color: t.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: DallyType.monoSm.copyWith(
                      fontSize: 11,
                      color: t.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.chevron_right_rounded,
            semanticLabel: 'Next',
            kind: AppIconButtonKind.plain,
            visualSize: 48,
            glyphSize: 26,
            onPressed: canNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}
