import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/game/game_registry.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/widgets/dally_empty_state.dart';
import '../../../core/widgets/floating_header.dart';
import 'stats_widgets.dart';

/// Stats level 3 — one game's own analytics driven cleanly by declared [statBlocks].
class GameStatsScreen extends ConsumerWidget {
  const GameStatsScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final module = ref.watch(gameByIdProvider(gameId));
    final agg = ref.watch(historyRepositoryProvider).aggregateFor(gameId);

    if (module == null) {
      return const FloatingHeaderScaffold(
        title: 'Stats',
        child: Padding(
          padding: EdgeInsets.only(top: 58),
          child: DallyEmptyState(
            icon: Icons.help_outline_rounded,
            title: 'Game not found',
            message: 'That game is no longer part of Dally.',
          ),
        ),
      );
    }

    final blocks = module.statBlocks(agg);

    return FloatingHeaderScaffold(
      title: module.title,
      child: agg.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(top: 58),
              child: DallyEmptyState(
                icon: Icons.bar_chart_rounded,
                title: 'Nothing yet',
                message: 'Play ${module.title} once and its stats appear here.',
              ),
            )
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                Insets.s4 + 2,
                66,
                Insets.s4 + 2,
                Insets.s6,
              ),
              children: [
                for (final block in blocks) ...[
                  StatBlockView(block: block),
                  const Gap(Insets.s5),
                ],
              ],
            ),
    );
  }
}
