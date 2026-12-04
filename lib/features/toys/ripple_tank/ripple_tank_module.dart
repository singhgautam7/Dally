import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game/game_category.dart';
import '../../../core/game/game_module.dart';
import '../../../core/game/toy_module.dart';
import '../../../core/widgets/game_glyph.dart';
import 'ui/play_ripple_screen.dart';

/// Ripple Tank — 2D water-wave heightfield toy for tapping ripples and sketching
/// reflective barriers. Nothing to win or lose.
class RippleTankModule extends ToyModule {
  @override
  String get id => 'ripple_tank';

  @override
  String get title => 'Ripple Tank';

  @override
  String get tagline => 'Drop ripples and draw walls to bend and bounce waves.';

  @override
  String get firstRunHint => 'Tap or drag anywhere to make waves.';

  @override
  Widget buildGlyph(BuildContext context) => GameGlyph(asset: id);

  @override
  Set<Vibe> get vibes => {Vibe.leisure};

  @override
  List<String> get tags => const [
        'wave',
        'water',
        'ripple',
        'interference',
        'physics',
        'sandbox',
        'simulation',
      ];

  @override
  String get styleNoun => 'Wave';

  @override
  List<StyleGroup> get styleGroups => const [
        StyleGroup(id: '', label: 'Wave look', options: [
          StyleOption(id: 'contour', label: 'Contour', recommended: true),
          StyleOption(id: 'thermal', label: 'Smooth'),
          StyleOption(id: 'dots', label: 'Dots'),
        ]),
        StyleGroup(id: 'damping', label: 'Ripple decay', options: [
          StyleOption(id: 'normal', label: 'Normal', recommended: true),
          StyleOption(id: 'low', label: 'Long'),
        ]),
      ];

  @override
  List<StyleOption> get styleOptions => styleGroups.first.options;

  @override
  Widget buildPlayScreen(BuildContext context, WidgetRef ref, GameConfig config) =>
      PlayRippleScreen(module: this);
}
