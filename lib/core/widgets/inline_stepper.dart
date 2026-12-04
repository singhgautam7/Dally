import 'package:flutter/material.dart';

import '../theme/dally_tokens.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';

/// Compact `< value >` stepper for inline settings rows, backed by [AppIconButton].
class InlineStepper extends StatelessWidget {
  const InlineStepper({
    super.key,
    required this.value,
    required this.onPrev,
    required this.onNext,
    this.width = 58,
  });

  final String value;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIconButton(
          icon: Icons.chevron_left_rounded,
          semanticLabel: 'Decrease',
          kind: AppIconButtonKind.plain,
          glyphSize: 20,
          visualSize: 40,
          onPressed: onPrev,
        ),
        SizedBox(
          width: width,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: DallyType.monoChip.copyWith(color: t.textPrimary),
          ),
        ),
        AppIconButton(
          icon: Icons.chevron_right_rounded,
          semanticLabel: 'Increase',
          kind: AppIconButtonKind.plain,
          glyphSize: 20,
          visualSize: 40,
          onPressed: onNext,
        ),
      ],
    );
  }
}
