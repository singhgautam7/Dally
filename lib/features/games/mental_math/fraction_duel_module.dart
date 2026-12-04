import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game/game_category.dart';
import '../../../core/game/game_module.dart';
import '../../../core/storage/stat_aggregate.dart';
import '../../../core/theme/dally_tokens.dart';
import '../../../core/widgets/game_glyph.dart';
import '../../../core/widgets/how_to_play.dart';
import 'ui/math_previews.dart';
import 'ui/play_fraction_duel_screen.dart';
import 'ui/setup_math_screen.dart';

/// Fraction Duel — 20 rapid comparisons between fractions and percentages.
class FractionDuelModule extends GameModule {
  @override
  String get id => 'fraction_duel';

  @override
  String get title => 'Fraction Duel';

  @override
  String get tagline => 'Twenty quick calls on which quantity is larger.';

  @override
  Widget buildGlyph(BuildContext context) => GameGlyph(asset: id);

  @override
  Set<PlayerMode> get players => {PlayerMode.single};

  @override
  Set<Vibe> get vibes => {Vibe.mentalMath, Vibe.brainTeaser};

  @override
  GameCategory get category => GameCategory.mentalMath;

  @override
  GameLength get typicalLength => GameLength.short;

  @override
  List<String> get tags => const ['fractions', 'percent', 'compare', 'maths', 'ratio', 'drill'];

  @override
  String get styleNoun => 'Card';

  @override
  List<StyleOption> get styleOptions => const [
        StyleOption(id: 'stacked', label: 'Stacked', recommended: true),
        StyleOption(id: 'slash', label: 'Inline'),
        StyleOption(id: 'framed', label: 'Framed'),
      ];

  @override
  bool get supportsSaveResume => false;

  @override
  List<StatBlock> statBlocks(GameAggregate agg) {
    final blocks = <StatBlock>[
      StatBlock.hero(
        title: 'Best score',
        cell: StatCell.metric('Best right', agg.metric('score'), StatFormat.number,
            higherIsBetter: true, accent: true),
      ),
      StatBlock.cells(cells: [
        StatCell.count('Rounds', agg.sessions),
        StatCell.metric('Best streak', agg.metric('bestStreak'), StatFormat.number,
            higherIsBetter: true),
        StatCell.metric('Accuracy', agg.metric('accuracy'), StatFormat.percent,
            higherIsBetter: true),
      ]),
    ];
    for (final level in const ['Easy', 'Normal', 'Hard']) {
      final c = agg.config(level);
      blocks.add(c.isEmpty
          ? StatBlock.waiting(title: level, waitingFor: 'Not played at this level yet.')
          : StatBlock.cells(title: level, cells: [
              StatCell.metric('Best streak', c.metric('bestStreak'), StatFormat.number,
                  higherIsBetter: true, accent: true),
              StatCell.count('Rounds', c.sessions),
              StatCell.metric('Accuracy', c.metric('accuracy'), StatFormat.percent,
                  higherIsBetter: true),
            ]));
    }
    return blocks;
  }

  @override
  String? statSummary(GameAggregate agg) {
    final best = agg.metric('bestStreak').best(higherIsBetter: true);
    return best == null ? null : '${best.round()} streak';
  }

  @override
  Widget buildSetupScreen(BuildContext context, WidgetRef ref) => SetupMathScreen(
        module: this,
        preview: const FractionDuelPreview(),
        levelCaption: 'Smaller fractions on Easy; close ratios and percentages on Hard.',
      );

  @override
  Widget buildPlayScreen(BuildContext context, WidgetRef ref, GameConfig config) =>
      PlayFractionDuelScreen(module: this);

  @override
  HowToContent? buildHowToPlay(BuildContext context) {
    final t = context.tokens;
    return HowToContent(
      goal: 'Judge whether the left quantity is less than, equal to, or greater than the right.',
      readingLabel: 'Levels',
      reading: [
        HowToLegend(howToCell(t: t, color: t.accent), 'Hard adds percentages alongside fractions.'),
      ],
      controls: [
        HowToStep(Icon(Icons.compare_arrows_rounded, size: 20, color: t.textMuted), 'Pick a relation',
            'Tap <, = or > quickly; streaks track consecutive right calls'),
      ],
    );
  }
}
