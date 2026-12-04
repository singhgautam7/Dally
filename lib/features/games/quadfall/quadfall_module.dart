import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game/game_category.dart';
import '../../../core/game/game_module.dart';
import '../../../core/storage/game_session.dart';
import '../../../core/storage/stat_aggregate.dart';
import '../../../core/storage/stats_repository.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/util/format.dart';
import '../../../core/widgets/game_glyph.dart';
import '../../../core/widgets/how_to_play.dart';
import 'quadfall_config.dart';
import 'ui/play_quadfall_screen.dart';
import 'ui/setup_quadfall_screen.dart';

/// Quadfall — 10×20 falling polyomino puzzle with 7-bag pieces, hold slot, and
/// line clears.
class QuadfallModule extends GameModule {
  @override
  String get id => 'quadfall';

  @override
  String get title => 'Quadfall';

  @override
  String get tagline => 'Stack falling four-block shapes and clear full rows.';

  @override
  Widget buildGlyph(BuildContext context) => GameGlyph(asset: id);

  @override
  Set<PlayerMode> get players => {PlayerMode.single};

  @override
  Set<Vibe> get vibes => {Vibe.brainTeaser, Vibe.reflex};

  @override
  GameCategory get category => GameCategory.brain;

  @override
  GameLength get typicalLength => GameLength.medium;

  @override
  List<String> get tags => const ['blocks', 'polyomino', 'stack', 'lines', 'drop', 'cascade'];

  @override
  String get styleNoun => 'Blocks';

  @override
  List<StyleOption> get styleOptions => const [
        StyleOption(id: 'blocks', label: 'Blocks', recommended: true),
        StyleOption(id: 'hairline', label: 'Hairline'),
        StyleOption(id: 'pixel', label: 'Pixel'),
      ];

  @override
  bool get supportsSaveResume => false;

  @override
  String? homeBestLabel(StatsRepository stats) {
    final s = stats.bestOf('$id.bestScore');
    return s == null ? null : formatGrouped(s);
  }

  @override
  List<StatBlock> statBlocks(GameAggregate agg) => [
        StatBlock.hero(
          title: 'High score',
          cell: StatCell.metric('Best score', agg.metric('score'), StatFormat.number,
              higherIsBetter: true, accent: true),
        ),
        StatBlock.cells(cells: [
          StatCell.count('Games', agg.outcome(SessionOutcome.completed)),
          StatCell.count('Total lines', agg.metric('lines').sum.round()),
          StatCell.metric('Highest level', agg.metric('level'), StatFormat.number,
              higherIsBetter: true),
          StatCell('Play time', StatFormat.duration.render(agg.seconds), earned: agg.seconds > 0),
        ]),
      ];

  @override
  String? statSummary(GameAggregate agg) {
    final best = agg.metric('score').best(higherIsBetter: true);
    return best == null ? null : 'Best ${formatGrouped(best)}';
  }

  @override
  Widget buildSetupScreen(BuildContext context, WidgetRef ref) =>
      SetupQuadfallScreen(moduleId: id);

  @override
  Widget buildPlayScreen(BuildContext context, WidgetRef ref, GameConfig config) =>
      PlayQuadfallScreen(moduleId: id, config: config as QuadfallConfig);

  @override
  HowToContent? buildHowToPlay(BuildContext context) {
    final t = context.tokens;
    return HowToContent(
      goal: 'Rotate and place falling four-block shapes to complete horizontal lines.',
      readingLabel: 'Reading the board',
      reading: [
        HowToLegend(howToCell(t: t, color: t.accent), 'Active piece. Tap or drag to steer.'),
        HowToLegend(howToCell(t: t, hairline: true), 'Ghost landing silhouette.'),
      ],
      controls: [
        HowToStep(Icon(Icons.touch_app_outlined, size: 20, color: t.textMuted),
            'Tap or swipe', 'Tap board to rotate, swipe across to slide, flick down to drop'),
        HowToStep(Icon(Icons.swap_horiz_rounded, size: 20, color: t.textMuted),
            'Hold slot', 'Tap the Hold card once per piece to save it for later'),
      ],
    );
  }
}
