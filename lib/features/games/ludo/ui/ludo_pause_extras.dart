import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/theme/type_scale.dart';
import '../../../../core/widgets/segmented_toggle.dart';

/// Shared pause-sheet option: per-seat vs centre die in Ludo.
class LudoDicePositionRow extends ConsumerWidget {
  const LudoDicePositionRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final follows =
        ref.watch(settingsControllerProvider.select((s) => s.ludoDieFollowsTurn));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.s3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dice position',
                  style: DallyType.body.copyWith(fontSize: 15, color: t.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(
                  'Tap the die to roll it',
                  style: DallyType.body.copyWith(fontSize: 12, color: t.textFaint),
                ),
              ],
            ),
          ),
          const Gap.h(Insets.s2),
          SegmentedToggle<bool>(
            compact: true,
            selected: follows,
            options: const [
              SegmentedOption(value: true, label: 'Per-seat'),
              SegmentedOption(value: false, label: 'Centre'),
            ],
            onChanged: (value) => ref
                .read(settingsControllerProvider.notifier)
                .setLudoDieFollowsTurn(value),
          ),
        ],
      ),
    );
  }
}
