import 'package:flutter/material.dart';

import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_icon_button.dart';
import 'fields.dart';

/// One numbered player name field with an accessible remove button.
class PlayerNameRow extends StatelessWidget {
  const PlayerNameRow({
    super.key,
    required this.index,
    required this.controller,
    required this.canRemove,
    required this.onRemove,
    required this.onChanged,
    this.hintPrefix = 'Player',
  });

  final int index;
  final TextEditingController controller;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onChanged;
  final String hintPrefix;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s2),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '${index + 1}',
              style: DallyType.monoSm.copyWith(fontSize: 12, color: t.textFaint),
            ),
          ),
          Expanded(
            child: LabelledField(
              controller: controller,
              onChanged: (_) => onChanged(),
              textCapitalization: TextCapitalization.words,
              maxLength: 16,
              hintText: '$hintPrefix ${index + 1}',
              style: DallyType.body.copyWith(fontSize: 16, color: t.textPrimary),
            ),
          ),
          if (canRemove)
            AppIconButton(
              icon: Icons.close_rounded,
              semanticLabel: 'Remove player ${index + 1}',
              kind: AppIconButtonKind.plain,
              glyphSize: 18,
              visualSize: 40,
              color: t.textMuted,
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}
