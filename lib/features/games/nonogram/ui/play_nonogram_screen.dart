import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/game/game_registry.dart';
import '../../../../core/game/how_to_launcher.dart';
import '../../../../core/game/session_recorder.dart';
import '../../../../core/game/undo.dart';
import '../../../../core/services/haptics.dart';
import '../../../../core/storage/game_session.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/motion.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/util/dally_random.dart';
import '../../../../core/util/format.dart';
import '../../../../core/util/game_clock.dart';
import '../../../../core/widgets/board_chip.dart';
import '../../../../core/widgets/dally_loading.dart';
import '../../../../core/widgets/game_exit.dart';
import '../../../../core/widgets/game_over_strip.dart';
import '../../../../core/widgets/game_scaffold.dart';
import '../../../../core/widgets/pause_sheet.dart';
import '../../../../core/widgets/segmented_toggle.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../logic/nonogram_game.dart';
import '../nonogram_config.dart';
import 'nonogram_painter.dart';

class PlayNonogramScreen extends ConsumerStatefulWidget {
  const PlayNonogramScreen({
    super.key,
    required this.moduleId,
    required this.config,
  });

  final String moduleId;
  final NonogramConfig config;

  @override
  ConsumerState<PlayNonogramScreen> createState() => _PlayNonogramScreenState();
}

class _PlayNonogramScreenState extends ConsumerState<PlayNonogramScreen>
    with
        WidgetsBindingObserver,
        GameClock,
        TickerProviderStateMixin<PlayNonogramScreen>,
        MotionRunner<PlayNonogramScreen> {
  NonogramGame? _game;
  final _undo = UndoStack<List<NonogramMark>>();
  final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  NonogramMark _tool = NonogramMark.filled;
  bool _loading = true;
  bool _solved = false;
  bool _reduceMotion = false;
  int _gen = 0;
  int _shakeGen = 0;
  DateTime _startedAt = DateTime.now();
  (int, int)? _shakeCell;
  (int, int)? _lastDragCell;
  Size _boardSize = Size.zero;

  @override
  bool get motionReduced => _reduceMotion;

  @override
  void initState() {
    super.initState();
    initClock();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _newPuzzle();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = readReduceMotion(context, ref);
  }

  @override
  void dispose() {
    _gen++;
    _revision.dispose();
    disposeClock();
    super.dispose();
  }

  Future<void> _newPuzzle() async {
    final gen = ++_gen;
    if (!_loading || _game != null || _solved) {
      setState(() {
        _loading = true;
        _solved = false;
        _game = null;
      });
    }
    final seed = ref.read(randomProvider).nextInt(1 << 31);
    final n = widget.config.size.cells;
    final puzzle = await Future<NonogramPuzzle>(
      () => generateNonogram(DallyRandom.seeded(seed), n),
    );
    if (!mounted || _gen != gen) return;
    _undo.reset();
    _startedAt = DateTime.now();
    _shakeCell = null;
    resetClock();
    startClock();
    ref.read(statsRepositoryProvider).increment('${widget.moduleId}.played');
    setState(() {
      _game = NonogramGame(
        puzzle: puzzle,
        checkMistakes: widget.config.checkMistakes,
      );
      _loading = false;
    });
  }

  void _applyAt(Offset local, {required bool isDrag}) {
    final game = _game;
    if (game == null || _solved || _boardSize.isEmpty) return;
    final hit = NonogramGeometry(_boardSize, game.puzzle).cellAt(local, game.size);
    if (hit == null) return;
    if (isDrag && _lastDragCell == hit) return;
    _lastDragCell = hit;

    final before = game.snapshot();
    final targetTool = (!isDrag && _tool == NonogramMark.filled && game.at(hit.$1, hit.$2) == NonogramMark.filled)
        ? NonogramMark.empty
        : _tool;
    final res = game.apply(hit.$1, hit.$2, targetTool);
    if (!res.changed) return;

    _undo.push(before);
    _revision.value++;
    if (res.mistake) {
      Haptics.heavy(ref);
      final sgen = ++_shakeGen;
      _shakeCell = hit;
      play(MotionPreset.shake).then((_) {
        if (mounted && sgen == _shakeGen) setState(() => _shakeCell = null);
      });
    } else {
      Haptics.selection(ref);
    }

    if (game.isSolved) {
      _onSolved();
    } else {
      setState(() {});
    }
  }

  void _onSolved() {
    stopClock();
    _undo.clear();
    Haptics.medium(ref);
    setState(() => _solved = true);
    final game = _game!;
    if (!_undo.used) {
      ref.read(statsRepositoryProvider).recordBest(
            '${widget.moduleId}.bestTime.${widget.config.size.name}',
            elapsedSeconds.toDouble(),
            higherIsBetter: false,
          );
    }
    recordSession(
      ref,
      gameId: widget.moduleId,
      startedAt: _startedAt,
      durationSeconds: elapsedSeconds,
      outcome: SessionOutcome.solved,
      configLabel: widget.config.configLabel,
      score: elapsedSeconds,
      extras: {'mistakes': game.mistakes},
      usedUndo: _undo.used,
    );
  }

  void _undoMove() {
    final game = _game;
    if (game == null || _solved) return;
    final prev = _undo.pop();
    if (prev == null) return;
    Haptics.light(ref);
    game.restore(prev);
    _revision.value++;
    setState(() {});
  }

  Future<void> _openPause() async {
    final wasRunning = clockRunning;
    stopClock();
    final module = ref.read(gameByIdProvider(widget.moduleId))!;
    final result = await showPauseSheet(
      context,
      ref,
      title: module.title,
      configLine: widget.config.configLabel,
      timeLabel: formatClock(elapsedSeconds),
      onHowToPlay: () => openHowTo(context, ref,
          moduleId: widget.moduleId, subtitle: widget.config.configLabel),
      extraRows: [
        ?stylePickerRow(
          context,
          ref,
          module: module,
          previewBuilder: (context, _, id) => _StyleChip(style: nonogramStyleFromId(id)),
        ),
      ],
    );
    if (!mounted) return;
    switch (result) {
      case PauseResult.restart:
        _newPuzzle();
      case PauseResult.exit:
        await leaveGame(context, ended: _solved);
      case PauseResult.resume:
      case null:
        if (wasRunning && !_solved) startClock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final module = ref.read(gameByIdProvider(widget.moduleId))!;
    final style = nonogramStyleFromId(styleIdFor(ref, module));

    if (_loading || _game == null) {
      return GameScaffold(
        onOverflow: _openPause,
        ended: false,
        progressSaved: false,
        statusBar: const SizedBox(height: 26),
        board: const LoadingPanel(label: 'Preparing grid'),
      );
    }

    final game = _game!;
    return GameScaffold(
      onOverflow: _openPause,
      onUndo: _undoMove,
      canUndo: _undo.canUndo && !_solved,
      ended: _solved,
      progressSaved: false,
      statusBar: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoardChip(
              label: 'filled',
              value: '${game.currentFilled}/${game.targetFilled}',
            ),
            if (widget.config.checkMistakes) ...[
              const Gap.h(Insets.s2),
              BoardChip(label: 'miss', value: '${game.mistakes}'),
            ],
            const Gap.h(Insets.s2),
            BoardChip(icon: Icons.schedule_rounded, value: formatClock(elapsedSeconds)),
          ],
        ),
      ),
      board: LayoutBuilder(
        builder: (context, constraints) {
          final minPlayable = game.size >= 15 ? 360.0 : (game.size >= 10 ? 280.0 : 0.0);
          final needScroll = constraints.maxWidth < minPlayable ||
              constraints.maxHeight < minPlayable;
          final w = needScroll
              ? math.max(constraints.maxWidth, minPlayable).clamp(120.0, 600.0)
              : math.min(constraints.maxWidth, 600.0);
          final h = needScroll
              ? math.max(constraints.maxHeight, minPlayable).clamp(120.0, 600.0)
              : math.min(constraints.maxHeight, 600.0);
          _boardSize = Size(w, h);
          final boardPaint = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              _lastDragCell = null;
              _applyAt(d.localPosition, isDrag: false);
            },
            onPanStart: (d) {
              _lastDragCell = null;
              _applyAt(d.localPosition, isDrag: true);
            },
            onPanUpdate: (d) => _applyAt(d.localPosition, isDrag: true),
            onPanEnd: (_) => _lastDragCell = null,
            onPanCancel: () => _lastDragCell = null,
            child: SizedBox(
              width: w,
              height: h,
              child: ValueListenableBuilder<int>(
                valueListenable: _revision,
                builder: (_, rev, _) => CustomPaint(
                  painter: NonogramPainter(
                    game: game,
                    style: style,
                    tokens: t,
                    revision: rev,
                    shakeCell: _shakeCell,
                    shakeOffset: motionPreset == MotionPreset.shake
                        ? motionEased.shakeOffset(amplitude: 4)
                        : 0,
                  ),
                ),
              ),
            ),
          );
          if (needScroll) {
            return Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(child: boardPaint),
              ),
            );
          }
          return Center(child: boardPaint);
        },
      ),
      controls: Padding(
        padding: const EdgeInsets.only(top: Insets.s4),
        child: _solved
            ? GameOverStrip(
                title: 'Solved in ${formatClock(elapsedSeconds)}',
                subtitle: widget.config.checkMistakes
                    ? '${game.mistakes} mistake${game.mistakes == 1 ? '' : 's'}.'
                    : 'Every clue satisfied.',
                primaryLabel: 'New grid',
                onPrimary: _newPuzzle,
                secondaryLabel: 'Change size',
                onSecondary: () => leaveGame(context, ended: true),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: SegmentedToggle<NonogramMark>(
                    selected: _tool,
                    options: const [
                      SegmentedOption(value: NonogramMark.filled, label: 'Fill'),
                      SegmentedOption(value: NonogramMark.crossed, label: 'Mark ×'),
                    ],
                    onChanged: (m) => setState(() => _tool = m),
                  ),
                ),
              ),
      ),
    );
  }
}

class _StyleChip extends StatelessWidget {
  const _StyleChip({required this.style});
  final NonogramStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      width: 34,
      height: 34,
      child: CustomPaint(painter: _MiniCellChipPainter(style, t.accent)),
    );
  }
}

class _MiniCellChipPainter extends CustomPainter {
  _MiniCellChipPainter(this.style, this.accent);
  final NonogramStyle style;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(style == NonogramStyle.pixel ? 2 : 4);
    switch (style) {
      case NonogramStyle.ink:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()..color = accent,
        );
      case NonogramStyle.hatch:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(5)),
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawLine(rect.bottomLeft, rect.topRight, Paint()..color = accent..strokeWidth = 2);
      case NonogramStyle.pixel:
        canvas.drawRect(rect, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_MiniCellChipPainter old) => old.style != style || old.accent != accent;
}
