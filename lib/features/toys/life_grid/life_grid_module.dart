import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game/game_category.dart';
import '../../../core/game/game_module.dart';
import '../../../core/game/toy_module.dart';
import '../../../core/widgets/game_glyph.dart';
import 'ui/play_life_screen.dart';

/// Life Grid — classic B3/S23 cellular automaton sandbox. Nothing to win or lose.
class LifeGridModule extends ToyModule {
  @override
  String get id => 'life_grid';

  @override
  String get title => 'Life Grid';

  @override
  String get tagline => 'Sketch cells, drop gliders, and watch patterns evolve.';

  @override
  String get firstRunHint => 'Draw cells or drop a pattern.';

  @override
  Widget buildGlyph(BuildContext context) => GameGlyph(asset: id);

  @override
  Set<Vibe> get vibes => {Vibe.leisure, Vibe.brainTeaser};

  @override
  List<String> get tags => const [
        'cellular automata',
        'grid',
        'sandbox',
        'patterns',
        'glider',
        'simulation',
      ];

  @override
  String get styleNoun => 'Cell';

  @override
  List<StyleGroup> get styleGroups => const [
        StyleGroup(id: '', label: 'Cell look', options: [
          StyleOption(id: 'square', label: 'Square', recommended: true),
          StyleOption(id: 'dot', label: 'Dots'),
          StyleOption(id: 'soft', label: 'Rounded'),
        ]),
        StyleGroup(id: 'age', label: 'Age tint', options: [
          StyleOption(id: 'fade', label: 'Fade', recommended: true),
          StyleOption(id: 'solid', label: 'Solid'),
        ]),
      ];

  @override
  List<StyleOption> get styleOptions => styleGroups.first.options;

  @override
  Widget buildPlayScreen(BuildContext context, WidgetRef ref, GameConfig config) =>
      PlayLifeScreen(module: this);
}
