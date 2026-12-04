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
import '../logic/quadfall_game.dart';
import '../quadfall_config.dart';
import 'quadfall_painter.dart';

class SetupQuadfallScreen extends ConsumerStatefulWidget {
  const SetupQuadfallScreen({super.key, required this.moduleId});
  final String moduleId;

  @override
  ConsumerState<SetupQuadfallScreen> createState() => _SetupQuadfallScreenState();
}

class _SetupQuadfallScreenState extends ConsumerState<SetupQuadfallScreen> {
  int _speedIndex = 1; // Standard
  bool _showGhost = true;

  QuadfallSpeed get _speed => QuadfallSpeed.values[_speedIndex];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final module = ref.read(gameByIdProvider(widget.moduleId))!;

    return SetupScaffold(
      title: module.title,
      preview: Container(
        padding: const EdgeInsets.symmetric(horizontal: Insets.s5, vertical: Insets.s4),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: Radii.containerBR,
          border: Border.all(color: t.border),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MiniPolyomino(type: PolyType.T, style: QuadfallStyle.blocks, size: 44),
            Gap.h(Insets.s3),
            MiniPolyomino(type: PolyType.L, style: QuadfallStyle.blocks, size: 44),
            Gap.h(Insets.s3),
            MiniPolyomino(type: PolyType.I, style: QuadfallStyle.blocks, size: 44),
          ],
        ),
      ),
      options: [
        OptionStepper(
          value: _speed.label,
          subtitle: 'Starting pace · Lv ${_speed.startLevel}',
          canPrev: _speedIndex > 0,
          canNext: _speedIndex < QuadfallSpeed.values.length - 1,
          onPrev: () => setState(() => _speedIndex--),
          onNext: () => setState(() => _speedIndex++),
        ),
        const Gap(Insets.s3),
        DallyToggle(
          title: 'Ghost outline',
          subtitle: 'Preview where the falling piece lands',
          value: _showGhost,
          onChanged: (v) => setState(() => _showGhost = v),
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
        extra: QuadfallConfig(speed: _speed, showGhost: _showGhost),
      ),
    );
  }
}
