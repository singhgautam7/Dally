import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/game/game_registry.dart';
import '../../../../core/game/how_to_launcher.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/widgets/dally_toggle.dart';
import '../../../../core/widgets/option_stepper.dart';
import '../../../../core/widgets/setup_scaffold.dart';
import '../nonogram_config.dart';

class SetupNonogramScreen extends ConsumerStatefulWidget {
  const SetupNonogramScreen({super.key, required this.moduleId});
  final String moduleId;

  @override
  ConsumerState<SetupNonogramScreen> createState() => _SetupNonogramScreenState();
}

class _SetupNonogramScreenState extends ConsumerState<SetupNonogramScreen> {
  int _sizeIndex = 1; // 10×10
  bool _checkMistakes = true;

  NonogramSize get _size => NonogramSize.values[_sizeIndex];

  @override
  Widget build(BuildContext context) {
    final module = ref.read(gameByIdProvider(widget.moduleId))!;

    return SetupScaffold(
      title: module.title,
      preview: const _Preview(),
      options: [
        OptionStepper(
          value: _size.label,
          subtitle: 'Grid size',
          canPrev: _sizeIndex > 0,
          canNext: _sizeIndex < NonogramSize.values.length - 1,
          onPrev: () => setState(() => _sizeIndex--),
          onNext: () => setState(() => _sizeIndex++),
        ),
        const Gap(Insets.s3),
        DallyToggle(
          title: 'Mistake guard',
          subtitle: 'Cross out misplaced fills automatically',
          value: _checkMistakes,
          onChanged: (v) => setState(() => _checkMistakes = v),
        ),
      ],
      onHowToPlay: () => openHowTo(
        context,
        ref,
        moduleId: widget.moduleId,
        subtitle: module.title,
      ),
      startLabel: 'Start',
      onStart: () => context.push(
        Routes.gamePlay(widget.moduleId),
        extra: NonogramConfig(size: _size, checkMistakes: _checkMistakes),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const grid = [
      [1, 0, 1, 1],
      [1, 1, 1, 0],
      [0, 1, 1, 1],
      [0, 0, 1, 0],
    ];
    return Container(
      padding: const EdgeInsets.all(Insets.s3),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: Radii.containerBR,
        border: Border.all(color: t.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in grid)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final cell in row)
                  Container(
                    width: 24,
                    height: 24,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: cell == 1 ? t.accent : t.surfaceAlt,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
