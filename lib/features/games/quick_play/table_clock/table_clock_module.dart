import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/game/game_category.dart';
import '../../../../core/game/game_module.dart';
import '../../../../core/storage/stat_aggregate.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/widgets/game_glyph.dart';
import '../../../../core/widgets/how_to_play.dart';
import 'play_table_clock_screen.dart';

/// Table Clock — 1-to-4 player countdown timer and turn clock for board games
/// or speed rounds.
class TableClockModule extends GameModule {
  @override
  String get id => 'table_clock';

  @override
  String get title => 'Table Clock';

  @override
  String get tagline => 'Tap-to-pass countdown for solo or tabletop turns.';

  @override
  Widget buildGlyph(BuildContext context) => GameGlyph(asset: id);

  @override
  Set<PlayerMode> get players => {PlayerMode.single, PlayerMode.passAndPlay};

  @override
  Set<Vibe> get vibes => {Vibe.leisure};

  @override
  GameCategory get category => GameCategory.quickPlay;

  @override
  GameLength get typicalLength => GameLength.short;

  @override
  List<String> get tags => const ['clock', 'timer', 'turn', 'turn clock', 'countdown', 'board'];

  @override
  String get styleNoun => 'Clock';

  @override
  List<StyleOption> get styleOptions => const [
        StyleOption(id: 'digital', label: 'Digital', recommended: true),
        StyleOption(id: 'bar', label: 'Meter'),
        StyleOption(id: 'minimal', label: 'Minimal'),
      ];

  @override
  bool get supportsSaveResume => false;

  @override
  List<StatBlock> statBlocks(GameAggregate agg) => [
        StatBlock.cells(cells: [
          StatCell.count('Sessions', agg.sessions),
          StatCell.count('Turns passed', agg.metric('turns').sum.round()),
          StatCell('Time kept', StatFormat.duration.render(agg.seconds), earned: agg.seconds > 0),
        ]),
      ];

  @override
  String? statSummary(GameAggregate agg) => null;

  @override
  Widget buildSetupScreen(BuildContext context, WidgetRef ref) =>
      PlayTableClockScreen(module: this);

  @override
  Widget buildPlayScreen(BuildContext context, WidgetRef ref, GameConfig config) =>
      PlayTableClockScreen(module: this);

  @override
  HowToContent? buildHowToPlay(BuildContext context) {
    final t = context.tokens;
    return HowToContent(
      goal: 'Keep shared table time for up to four seats or run a solo countdown.',
      readingLabel: 'Reading the pads',
      reading: [
        HowToLegend(howToCell(t: t, color: t.accent), 'Active seat counting down.'),
        HowToLegend(howToCell(t: t, hairline: true), 'Waiting or paused seat.'),
      ],
      controls: [
        HowToStep(Icon(Icons.touch_app_outlined, size: 20, color: t.textMuted), 'Tap your pad',
            'Passes the active clock to the next player around the table'),
        HowToStep(Icon(Icons.pause_circle_outline_rounded, size: 20, color: t.textMuted),
            'Pause or Reset', 'Hold steady anytime from the centre bar'),
      ],
    );
  }
}
