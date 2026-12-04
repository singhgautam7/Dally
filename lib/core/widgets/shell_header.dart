import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';

/// Standard shell screen header: simple plain back button + page title.
class ShellHeader extends StatelessWidget {
  const ShellHeader({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pop = onBack ?? () => context.pop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.s2, Insets.s2, Insets.s4, Insets.s2),
      child: Row(
        children: [
          AppIconButton(
            icon: Icons.chevron_left_rounded,
            semanticLabel: 'Back',
            kind: AppIconButtonKind.plain,
            glyphSize: 26,
            onPressed: pop,
          ),
          const Gap.h(Insets.s1),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DallyType.title.copyWith(color: t.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
