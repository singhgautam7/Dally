import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/pressable.dart';
import '../theme/dally_tokens.dart';
import '../theme/spacing.dart';
import '../theme/type_scale.dart';
import 'app_button.dart';

/// The Sudoku input pad: 1-9 circular buttons carrying a remaining-count
/// subscript, an erase key, and a Notes toggle pill. Constrained on tablets so
/// rows stay comfortably reachable instead of stretching edge-to-edge.
class CircularNumberPad extends StatelessWidget {
  const CircularNumberPad({
    super.key,
    required this.remaining,
    required this.onDigit,
    required this.onErase,
    required this.pencilOn,
    required this.onTogglePencil,
  });

  final Map<int, int> remaining;
  final ValueChanged<int> onDigit;
  final VoidCallback onErase;
  final bool pencilOn;
  final VoidCallback onTogglePencil;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var d = 1; d <= 5; d++) _digit(t, d)],
            ),
            const Gap(Insets.s2 + 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var d = 6; d <= 9; d++) _digit(t, d), _erase(t)],
            ),
            const Gap(Insets.s3 + 2),
            _notes(),
          ],
        ),
      ),
    );
  }

  Widget _digit(DallyTokens t, int d) {
    final left = remaining[d] ?? 0;
    final done = left <= 0;
    return Opacity(
      opacity: done ? 0.4 : 1,
      child: Semantics(
        button: true,
        enabled: !done,
        label: 'Place $d, $left left',
        child: Pressable(
          kind: PressKind.iconButton,
          enabled: !done,
          restRadius: 28,
          pressedRadius: 14,
          builder: (context, radius, _) {
            final shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(color: t.border),
            );
            return Material(
              color: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: done
                    ? null
                    : () {
                        DallyHaptics.tick();
                        onDigit(d);
                      },
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          '$d',
                          style: DallyType.monoLg.copyWith(
                            fontSize: 21,
                            fontWeight: FontWeight.w500,
                            color: t.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Text(
                          '$left',
                          style: DallyType.monoSm.copyWith(
                            fontSize: 10,
                            color: t.textFaint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _erase(DallyTokens t) => Semantics(
        button: true,
        label: 'Erase',
        child: Pressable(
          kind: PressKind.iconButton,
          restRadius: 28,
          pressedRadius: 14,
          builder: (context, radius, _) {
            final shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(color: t.border),
            );
            return Material(
              color: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: () {
                  DallyHaptics.tick();
                  onErase();
                },
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(
                    Icons.backspace_outlined,
                    size: 18,
                    color: t.textMuted,
                  ),
                ),
              ),
            );
          },
        ),
      );

  Widget _notes() => Semantics(
        toggled: pencilOn,
        child: AppButton(
          label: pencilOn ? 'Notes on' : 'Notes',
          kind: pencilOn ? AppButtonKind.filled : AppButtonKind.outline,
          leading: const Icon(Icons.edit_outlined),
          compact: true,
          onPressed: onTogglePencil,
        ),
      );
}
