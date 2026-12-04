import '../../../core/game/game_module.dart';

enum NonogramSize {
  quick('5×5', 5),
  standard('10×10', 10),
  large('15×15', 15);

  const NonogramSize(this.label, this.cells);
  final String label;
  final int cells;
}

class NonogramConfig extends GameConfig {
  const NonogramConfig({
    this.size = NonogramSize.standard,
    this.checkMistakes = true,
  });

  final NonogramSize size;
  final bool checkMistakes;

  String get configLabel =>
      checkMistakes ? size.label : '${size.label} · Unchecked';
}
