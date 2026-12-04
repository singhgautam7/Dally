import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/game/game_loop.dart';
import '../../../../core/game/toy_module.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/widgets/segmented_selector.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../../toy_controls.dart';
import '../../toy_scaffold.dart';
import '../logic/wave_tank.dart';
import 'ripple_painter.dart';

enum _RippleTool {
  drop('Drop'),
  wall('Wall'),
  erase('Erase');

  const _RippleTool(this.label);
  final String label;
}

/// Ripple Tank — tap or drag to emit waves, draw walls to test reflection and
/// interference, nothing to win or lose.
class PlayRippleScreen extends ConsumerStatefulWidget {
  const PlayRippleScreen({super.key, required this.module});

  final ToyModule module;

  @override
  ConsumerState<PlayRippleScreen> createState() => _PlayRippleScreenState();
}

class _PlayRippleScreenState extends ConsumerState<PlayRippleScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver, RealTimeGameMixin {
  WaveTank? _tank;
  Size _canvas = Size.zero;
  double _cell = 8;

  _RippleTool _tool = _RippleTool.drop;
  ToySpeed _speed = ToySpeed.normal;
  bool _running = true;
  bool _touched = false;
  double _stepCredit = 0;
  double _damping = 0.985;
  (int, int)? _lastCell;

  final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _revision.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    handleLifecycle(state);
    super.didChangeAppLifecycleState(state);
  }

  void _ensureTank(Size size) {
    if (_tank != null && _canvas == size) return;
    _canvas = size;
    // Clamp grid dimensions so wave physics remains 60Hz smooth on large tablets.
    final cols = (size.width / 8.5).round().clamp(28, 66);
    _cell = size.width / cols;
    final rows = (size.height / _cell).round().clamp(24, 96);
    final next = WaveTank(cols: cols, rows: rows);
    final prev = _tank;
    if (prev != null) {
      next.copyFrom(prev);
    } else {
      // Seed an opening concentric droplet so the first screen isn't flat blank.
      next.drop(cols ~/ 2, rows ~/ 2, radius: 3, impulse: 1.4);
    }
    _tank = next;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _revision.value++;
      if (_running && !loopRunning) startLoop();
    });
  }

  @override
  void onFixedUpdate(double dt) {
    if (!_running || _tank == null) return;
    _stepCredit += _speed.multiplier;
    while (_stepCredit >= 1) {
      _stepCredit -= 1;
      _tank!.step(damping: _damping);
      _revision.value++;
    }
  }

  @override
  void onLoopFrame() {}

  void _interactAt(Offset local, {required bool continuing}) {
    final tank = _tank;
    if (tank == null) return;
    final c = (local.dx / _cell).floor().clamp(0, tank.cols - 1);
    final r = (local.dy / (_canvas.height / tank.rows)).floor().clamp(0, tank.rows - 1);
    final last = continuing ? _lastCell : null;
    if (last == null) {
      if (_tool == _RippleTool.drop) {
        tank.drop(c, r, radius: 2, impulse: 1.3);
      } else {
        tank.paintWall(c, r, wall: _tool == _RippleTool.wall, radius: 1);
      }
    } else {
      tank.paintLine(
        last.$1,
        last.$2,
        c,
        r,
        asWall: _tool == _RippleTool.wall,
        eraseWall: _tool == _RippleTool.erase,
        radius: _tool == _RippleTool.drop ? 2 : 1,
      );
    }
    _lastCell = (c, r);
    _revision.value++;
    if (!_touched) setState(() => _touched = true);
  }

  void _stepOnce() {
    final tank = _tank;
    if (tank == null) return;
    tank.step(damping: _damping);
    _revision.value++;
  }

  void _clear() {
    final tank = _tank;
    if (tank == null) return;
    tank.clearAll();
    _revision.value++;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final waveGroup = widget.module.styleGroups.first;
    final dampingGroup = widget.module.styleGroups[1];
    final style = waveStyleFromId(styleIdForGroup(ref, widget.module, waveGroup));
    _damping =
        styleIdForGroup(ref, widget.module, dampingGroup) == 'low' ? 0.994 : 0.985;

    return ToyScaffold(
      module: widget.module,
      hintDismissed: _touched,
      stylePreviewBuilder: (context, groupId, id) {
        if (groupId == 'damping') {
          return Icon(
            id == 'low' ? Icons.waves_rounded : Icons.water_rounded,
            size: 20,
            color: t.accent,
          );
        }
        return _StylePreview(style: waveStyleFromId(id));
      },
      secondary: SegmentedSelector<_RippleTool>(
        options: _RippleTool.values,
        selected: _tool,
        labelOf: (tool) => tool.label,
        onSelect: (tool) => setState(() => _tool = tool),
      ),
      controls: ToyControlBar(
        running: _running,
        onPlayPause: () {
          setState(() => _running = !_running);
          _running ? startLoop() : stopLoop();
        },
        onStep: _stepOnce,
        speed: _speed,
        onSpeed: (s) => setState(() => _speed = s),
        actionLabel: 'Clear',
        onAction: _clear,
      ),
      canvas: (context, size) {
        _ensureTank(size);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _interactAt(d.localPosition, continuing: false),
          onPanStart: (d) => _interactAt(d.localPosition, continuing: false),
          onPanUpdate: (d) => _interactAt(d.localPosition, continuing: true),
          onPanEnd: (_) => _lastCell = null,
          onPanCancel: () => _lastCell = null,
          child: ValueListenableBuilder<int>(
            valueListenable: _revision,
            builder: (_, rev, _) => CustomPaint(
              painter: RipplePainter(
                tank: _tank!,
                style: style,
                accent: t.accent,
                ink: t.textMuted,
                wallColor: t.textMuted,
                revision: rev,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StylePreview extends StatelessWidget {
  const _StylePreview({required this.style});
  final WaveVisualStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      width: 48,
      height: 28,
      child: CustomPaint(painter: _MiniWavePainter(style, t.accent)),
    );
  }
}

class _MiniWavePainter extends CustomPainter {
  _MiniWavePainter(this.style, this.accent);
  final WaveVisualStyle style;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 1; i <= 3; i++) {
      final r = i * 4.2;
      final paint = Paint()
        ..color = accent.withValues(alpha: 1.0 - i * 0.25)
        ..style = style == WaveVisualStyle.dots ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = style == WaveVisualStyle.thermal ? 2.6 : 1.5;
      if (style == WaveVisualStyle.dots) {
        canvas.drawCircle(Offset(c.dx + (i - 2) * 11, c.dy), math.max(1.5, 4.5 - i), paint);
      } else {
        canvas.drawCircle(c, r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MiniWavePainter old) => old.style != style || old.accent != accent;
}
