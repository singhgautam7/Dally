import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game/game_category.dart';
import '../../../core/game/game_module.dart';
import '../../../core/storage/game_session.dart';
import '../../../core/storage/stat_aggregate.dart';
import '../../../core/storage/stats_repository.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/widgets/game_glyph.dart';
import '../../../core/widgets/how_to_play.dart';
import 'nonogram_config.dart';
import 'ui/play_nonogram_screen.dart';
import 'ui/setup_nonogram_screen.dart';

/// Nonogram — row/column clue grid deduction puzzle with 100%-logical
/// generated puzzles.
class NonogramModule extends GameModule {
  @override
  String get id => 'nonogram';

  @override
  String get title => 'Nonogram';

  @override
  String get tagline => 'Fill the grid from row and column run lengths.';

  @override
  Widget buildGlyph(BuildContext context) => GameGlyph(asset: id);

  @override
  Set<PlayerMode> get players => {PlayerMode.single};

  @override
  Set<Vibe> get vibes => {Vibe.brainTeaser, Vibe.leisure};

  @override
  GameCategory get category => GameCategory.brain;

  @override
  GameLength get typicalLength => GameLength.medium;

  @override
  List<String> get tags => const ['grid', 'clues', 'logic', 'deduction', 'fill', 'puzzle'];

  @override
  String get styleNoun => 'Tile';

  @override
  List<StyleOption> get styleOptions => const [
        StyleOption(id: 'ink', label: 'Solid', recommended: true),
        StyleOption(id: 'hatch', label: 'Hatch'),
        StyleOption(id: 'pixel', label: 'Pixel'),
      ];

  @override
  bool get supportsSaveResume => false;

  @override
  String? homeBestLabel(StatsRepository stats) {
    final t = stats.bestOf('$id.bestTime.standard');
    return t == null ? null : StatFormat.duration.render(t);
  }

  @override
  List<StatBlock> statBlocks(GameAggregate agg) => [
        StatBlock.cells(cells: [
          StatCell.count('Solved', agg.outcome(SessionOutcome.solved)),
          StatCell.metric('Fastest 5×5', agg.config('5×5').metric('duration'),
              StatFormat.duration, higherIsBetter: false),
          StatCell.metric('Fastest 10×10', agg.config('10×10').metric('duration'),
              StatFormat.duration, higherIsBetter: false, accent: true),
          StatCell('Play time', StatFormat.duration.render(agg.seconds), earned: agg.seconds > 0),
        ]),
      ];

  @override
  String? statSummary(GameAggregate agg) {
    final best = agg.metric('duration').best(higherIsBetter: false);
    return best == null ? null : 'Best ${StatFormat.duration.render(best)}';
  }

  @override
  Widget buildSetupScreen(BuildContext context, WidgetRef ref) =>
      SetupNonogramScreen(moduleId: id);

  @override
  Widget buildPlayScreen(BuildContext context, WidgetRef ref, GameConfig config) =>
      PlayNonogramScreen(moduleId: id, config: config as NonogramConfig);

  @override
  HowToContent? buildHowToPlay(BuildContext context) {
    final t = context.tokens;
    return HowToContent(
      goal: 'Shade cells so every row and column matches the unbroken block lengths in order.',
      readingLabel: 'Reading clues',
      reading: [
        HowToLegend(howToCell(t: t, color: t.accent), 'Filled block. Separate runs leave at least one empty cell.'),
        HowToLegend(howToCell(t: t, hairline: true), 'Mark × for cells ruled empty.'),
      ],
      controls: [
        HowToStep(Icon(Icons.touch_app_outlined, size: 20, color: t.textMuted),
            'Tap or drag', 'Shade across rows and columns in one smooth stroke'),
        HowToStep(Icon(Icons.close_rounded, size: 20, color: t.textMuted),
            'Mark × mode', 'Switch below the board to rule out empty squares safely'),
      ],
    );
  }
}
