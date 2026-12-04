import '../../../core/game/game_module.dart';

enum QuadfallSpeed {
  calm('Calm', 1),
  standard('Standard', 4),
  brisk('Brisk', 7);

  const QuadfallSpeed(this.label, this.startLevel);
  final String label;
  final int startLevel;
}

class QuadfallConfig extends GameConfig {
  const QuadfallConfig({
    this.speed = QuadfallSpeed.standard,
    this.showGhost = true,
  });

  final QuadfallSpeed speed;
  final bool showGhost;

  String get configLabel => showGhost ? speed.label : '${speed.label} · No ghost';

  String get statKey => '${speed.name}.${showGhost ? 'ghost' : 'noGhost'}';
}
