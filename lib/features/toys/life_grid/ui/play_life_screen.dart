import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/game/game_loop.dart';
import '../../../../core/game/toy_module.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/dally_toggle.dart';
import '../../../../core/widgets/segmented_selector.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../../toy_controls.dart';
import '../../toy_scaffold.dart';
import '../logic/life_sim.dart';
import 'life_painter.dart';

enum _LifeBrush {
  draw('Draw'),
  erase('Erase'),
  glider('Glider'),
  spinner('Pulse');

  const _LifeBrush(this.label);
  final String label;
}

/// Life Grid — Conway B3/S23 cellular automaton sandbox. Draw cells, place classic
/// gliders, seed random soups, and step or run live. Nothing to win or lose.
class PlayLifeScreen extends ConsumerStatefulWidget {
  const PlayLifeScreen({super.key, required this.module});

  final ToyModule module;

  @override
  ConsumerState<PlayLifeScreen> createState() => _PlayLifeScreenState();
}

class _PlayLifeScreenState extends ConsumerState<PlayLifeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver, RealTimeGameMixin {
  LifeSim? _sim;
  Size _canvas = Size.zero;
  double _cell = 13;

  _LifeBrush _brush = _LifeBrush.draw;
  ToySpeed _speed = ToySpeed.normal;
  bool _running = true;
  bool _wrap = true;
  bool _touched = false;
  double _stepCredit = 0;
  (int, int)? _lastCell;

  Uint8List? _clearedCells;
  Uint8List? _clearedAges;
  double _undoLeft = 0;

  static const double _undoWindowSeconds = 3.5;
  static const double _undoThreshold = 0.04;

  final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  @override
  Duration get loopStep => const Duration(milliseconds: 95);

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

  void _ensureSim(Size size) {
    if (_sim != null && _canvas == size) return;
    _canvas = size;
    final cols = (size.width / 13.0).floor().clamp(16, 48);
    _cell = size.width / cols;
    final rows = (size.height / _cell).floor().clamp(16, 72);
    final next = LifeSim(
      cols: cols,
      rows: rows,
      rng: ref.read(randomProvider),
      wrap: _wrap,
    );
    final prev = _sim;
    if (prev != null) {
      next.copyFrom(prev);
    } else {
      // Launch with a live glider + spinner so the first frame moves right away.
      next.stamp(cols ~/ 3, rows ~/ 3, LifePattern.glider);
      next.stamp((cols * 2) ~/ 3, (rows * 2) ~/ 3, LifePattern.spinner);
    }
    _sim = next;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _revision.value++;
      _syncLoop();
    });
  }

  void _syncLoop() {
    if (_running || _undoLeft > 0) {
      startLoop();
    } else {
      stopLoop();
    }
  }

  @override
  void onFixedUpdate(double dt) {
    if (_undoLeft > 0) {
      _undoLeft -= dt;
      if (_undoLeft <= 0) {
        _clearedCells = null;
        _clearedAges = null;
        if (mounted) setState(() {});
        if (!_running) stopLoop();
      }
    }
    if (!_running || _sim == null) return;
    _stepCredit += _speed.multiplier;
    while (_stepCredit >= 1) {
      _stepCredit -= 1;
      _sim!.step();
      _revision.value++;
    }
  }

  @override
  void onLoopFrame() {}

  void _paintAt(Offset local, {required bool continuing}) {
    final sim = _sim;
    if (sim == null) return;
    final c = (local.dx / _cell).floor().clamp(0, sim.cols - 1);
    final r = (local.dy / (_canvas.height / sim.rows)).floor().clamp(0, sim.rows - 1);

    if (_brush == _LifeBrush.glider) {
      if (!continuing) sim.stamp(c, r, LifePattern.glider);
    } else if (_brush == _LifeBrush.spinner) {
      if (!continuing) sim.stamp(c, r, LifePattern.spinner);
    } else {
      final alive = _brush == _LifeBrush.draw;
      final last = continuing ? _lastCell : null;
      if (last == null) {
        sim.setCell(c, r, alive);
      } else {
        sim.paintLine(last.$1, last.$2, c, r, alive);
      }
      _lastCell = (c, r);
    }
    _revision.value++;
    if (!_touched) setState(() => _touched = true);
  }

  void _stepOnce() {
    final sim = _sim;
    if (sim == null) return;
    sim.step();
    _revision.value++;
  }

  void _seed() {
    final sim = _sim;
    if (sim == null) return;
    sim.seedRandom();
    _revision.value++;
    if (!_touched) setState(() => _touched = true);
  }

  void _clear() {
    final sim = _sim;
    if (sim == null) return;
    final worthKeeping = sim.fillRatio > _undoThreshold;
    setState(() {
      if (worthKeeping) {
        _clearedCells = sim.snapshot();
        _clearedAges = sim.ageSnapshot();
        _undoLeft = _undoWindowSeconds;
      }
      sim.clear();
      _revision.value++;
    });
    _syncLoop();
  }

  void _undoClear() {
    final sim = _sim;
    final cells = _clearedCells, ages = _clearedAges;
    if (sim == null || cells == null || ages == null) return;
    setState(() {
      sim.restore(cells, ages);
      _clearedCells = null;
      _clearedAges = null;
      _undoLeft = 0;
      _revision.value++;
    });
    _syncLoop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cellGroup = widget.module.styleGroups.first;
    final ageGroup = widget.module.styleGroups[1];
    final style = lifeCellStyleFromId(styleIdForGroup(ref, widget.module, cellGroup));
    final fadeByAge = styleIdForGroup(ref, widget.module, ageGroup) == 'fade';

    return ToyScaffold(
      module: widget.module,
      hintDismissed: _touched,
      stylePreviewBuilder: (context, groupId, id) {
        if (groupId == 'age') {
          return Icon(
            id == 'fade' ? Icons.gradient_rounded : Icons.square_rounded,
            size: 18,
            color: t.accent,
          );
        }
        return _CellPreview(style: lifeCellStyleFromId(id));
      },
      extraSheetRows: [
        DallyToggle(
          title: 'Wrap edges',
          subtitle: 'Gliders wrap seamlessly across opposite edges',
          value: _wrap,
          onChanged: (v) {
            setState(() => _wrap = v);
            _sim?.wrap = v;
          },
        ),
      ],
      secondary: _undoLeft > 0
          ? ToyUndoSnack(message: 'Grid cleared', onUndo: _undoClear)
          : Row(
              children: [
                Expanded(
                  child: SegmentedSelector<_LifeBrush>(
                    options: _LifeBrush.values,
                    selected: _brush,
                    labelOf: (b) => b.label,
                    onSelect: (b) => setState(() => _brush = b),
                  ),
                ),
                const Gap.h(Insets.s2),
                AppButton(
                  leading: Icon(Icons.casino_outlined, size: 16, color: t.textPrimary),
                  label: 'Soup',
                  kind: AppButtonKind.tonal,
                  compact: true,
                  fullWidth: false,
                  onPressed: _seed,
                ),
              ],
            ),
      controls: ToyControlBar(
        running: _running,
        onPlayPause: () {
          setState(() => _running = !_running);
          _syncLoop();
        },
        onStep: _stepOnce,
        speed: _speed,
        onSpeed: (s) => setState(() => _speed = s),
        actionLabel: 'Clear',
        onAction: _clear,
      ),
      canvas: (context, size) {
        _ensureSim(size);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _paintAt(d.localPosition, continuing: false),
          onPanStart: (d) => _paintAt(d.localPosition, continuing: false),
          onPanUpdate: (d) => _paintAt(d.localPosition, continuing: true),
          onPanEnd: (_) => _lastCell = null,
          onPanCancel: () => _lastCell = null,
          child: ValueListenableBuilder<int>(
            valueListenable: _revision,
            builder: (_, rev, _) => CustomPaint(
              painter: LifePainter(
                sim: _sim!,
                style: style,
                fadeByAge: fadeByAge,
                accent: t.accent,
                gridColor: t.border,
                revision: rev,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CellPreview extends StatelessWidget {
  const _CellPreview({required this.style});
  final LifeCellStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      width: 44,
      height: 28,
      child: CustomPaint(painter: _MiniCellPainter(style, t.accent)),
    );
  }
}

class _MiniCellPainter extends CustomPainter {
  _MiniCellPainter(this.style, this.accent);
  final LifeCellStyle style;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = accent;
    const pts = [(1, 0), (2, 1), (0, 2), (1, 2), (2, 2)];
    final cell = math.min(size.width / 3.4, size.height / 3.4);
    final ox = (size.width - cell * 3) / 2;
    final oy = (size.height - cell * 3) / 2;
    for (final (c, r) in pts) {
      final rect = Rect.fromLTWH(ox + c * cell + 1, oy + r * cell + 1, cell - 2, cell - 2);
      switch (style) {
        case LifeCellStyle.square:
          canvas.drawRect(rect, paint);
        case LifeCellStyle.dot:
          canvas.drawCircle(rect.center, rect.shortestSide * 0.45, paint);
        case LifeCellStyle.soft:
          canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide * 0.3)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MiniCellPainter old) => old.style != style || old.accent != accent;
}
