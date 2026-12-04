import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/game/game_registry.dart';
import '../../../../core/game/how_to_launcher.dart';
import '../../../../core/game/session_recorder.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/services/haptics.dart';
import '../../../../core/storage/game_session.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/motion.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/theme/type_scale.dart';
import '../../../../core/util/format.dart';
import '../../../../core/util/game_clock.dart';
import '../../../../core/widgets/board_chip.dart';
import '../../../../core/widgets/game_exit.dart';
import '../../../../core/widgets/game_over_strip.dart';
import '../../../../core/widgets/game_scaffold.dart';
import '../../../../core/widgets/pause_sheet.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../logic/quadfall_game.dart';
import '../quadfall_config.dart';
import 'quadfall_painter.dart';

class PlayQuadfallScreen extends ConsumerStatefulWidget {
  const PlayQuadfallScreen({
    super.key,
    required this.moduleId,
    required this.config,
  });

  final String moduleId;
  final QuadfallConfig config;

  @override
  ConsumerState<PlayQuadfallScreen> createState() => _PlayQuadfallScreenState();
}

class _PlayQuadfallScreenState extends ConsumerState<PlayQuadfallScreen>
    with WidgetsBindingObserver, GameClock<PlayQuadfallScreen> {
  late QuadfallGame _game;
  final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  Timer? _gravityTimer;
  Timer? _flashTimer;
  double _clearFlash = 0;
  DateTime _startedAt = DateTime.now();
  bool _recorded = false;
  bool _paused = false;
  bool _reduceMotion = false;
  double _dragAccumX = 0;
  double _dragAccumY = 0;

  @override
  bool get notifyEachSecond => false;

  @override
  void initState() {
    super.initState();
    initClock();
    _game = QuadfallGame(
      rng: ref.read(randomProvider),
      startLevel: widget.config.speed.startLevel,
      showGhost: widget.config.showGhost,
    );
    ref.read(statsRepositoryProvider).increment('${widget.moduleId}.played');
    startClock();
    _scheduleGravity();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = readReduceMotion(context, ref);
  }

  @override
  void dispose() {
    _gravityTimer?.cancel();
    _flashTimer?.cancel();
    _revision.dispose();
    disposeClock();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _gravityTimer?.cancel();
    } else if (!_paused && !_game.gameOver) {
      _scheduleGravity();
    }
    super.didChangeAppLifecycleState(state);
  }

  void _scheduleGravity() {
    _gravityTimer?.cancel();
    if (_paused || _game.gameOver) return;
    _gravityTimer = Timer(Duration(milliseconds: _game.tickMs), () {
      if (!mounted || _paused || _game.gameOver) return;
      final res = _game.softDrop();
      _handleDropOutcome(res.locked, res.cleared);
      _revision.value++;
      if (!_game.gameOver) _scheduleGravity();
    });
  }

  void _handleDropOutcome(bool locked, List<int> cleared) {
    if (cleared.isNotEmpty) {
      Haptics.medium(ref);
      if (!_reduceMotion) {
        _flashTimer?.cancel();
        _clearFlash = 1.0;
        _flashTimer = Timer(const Duration(milliseconds: 140), () {
          if (!mounted) return;
          setState(() => _clearFlash = 0);
        });
      }
      setState(() {});
    } else if (locked) {
      Haptics.light(ref);
      setState(() {});
    }
    if (_game.gameOver) {
      _onGameOver();
    }
  }

  void _onGameOver() {
    _gravityTimer?.cancel();
    stopClock();
    Haptics.heavy(ref);
    if (!_recorded) {
      _recorded = true;
      final stats = ref.read(statsRepositoryProvider);
      stats.recordBest('${widget.moduleId}.bestScore', _game.score.toDouble(),
          higherIsBetter: true);
      stats.recordBest('${widget.moduleId}.bestLines', _game.lines.toDouble(),
          higherIsBetter: true);
      recordSession(
        ref,
        gameId: widget.moduleId,
        startedAt: _startedAt,
        durationSeconds: elapsedSeconds,
        outcome: SessionOutcome.completed,
        configLabel: widget.config.configLabel,
        score: _game.score,
        extras: {'lines': _game.lines, 'level': _game.level},
      );
    }
    setState(() {});
  }

  void _restart() {
    _gravityTimer?.cancel();
    _flashTimer?.cancel();
    _clearFlash = 0;
    _recorded = false;
    _paused = false;
    _startedAt = DateTime.now();
    resetClock();
    startClock();
    _game.reset();
    _revision.value++;
    setState(() {});
    _scheduleGravity();
  }

  void _left() {
    if (_paused || _game.gameOver) return;
    if (_game.moveLeft()) {
      Haptics.selection(ref);
      _revision.value++;
    }
  }

  void _right() {
    if (_paused || _game.gameOver) return;
    if (_game.moveRight()) {
      Haptics.selection(ref);
      _revision.value++;
    }
  }

  void _rotate() {
    if (_paused || _game.gameOver) return;
    if (_game.rotate()) {
      Haptics.selection(ref);
      _revision.value++;
    }
  }

  void _softDropStep() {
    if (_paused || _game.gameOver) return;
    final res = _game.softDrop(userInitiated: true);
    _handleDropOutcome(res.locked, res.cleared);
    _revision.value++;
    setState(() {});
    if (!_game.gameOver) _scheduleGravity();
  }

  void _hardDrop() {
    if (_paused || _game.gameOver) return;
    final res = _game.hardDrop();
    _handleDropOutcome(true, res.cleared);
    _revision.value++;
    setState(() {});
    if (!_game.gameOver) _scheduleGravity();
  }

  void _hold() {
    if (_paused || _game.gameOver) return;
    if (_game.hold()) {
      Haptics.selection(ref);
      _revision.value++;
      setState(() {});
    }
  }

  Future<void> _openPause() async {
    final wasRunning = clockRunning;
    stopClock();
    _paused = true;
    _gravityTimer?.cancel();
    final module = ref.read(gameByIdProvider(widget.moduleId))!;
    final result = await showPauseSheet(
      context,
      ref,
      title: module.title,
      configLine: widget.config.configLabel,
      timeLabel: '${_game.lines} lines · Lv ${_game.level}',
      onHowToPlay: () => openHowTo(context, ref,
          moduleId: widget.moduleId, subtitle: widget.config.configLabel),
      extraRows: [
        ?stylePickerRow(
          context,
          ref,
          module: module,
          previewBuilder: (context, _, id) => MiniPolyomino(
            type: PolyType.T,
            style: quadfallStyleFromId(id),
            size: 40,
          ),
        ),
      ],
    );
    if (!mounted) return;
    _paused = false;
    switch (result) {
      case PauseResult.restart:
        _restart();
      case PauseResult.exit:
        await leaveGame(context, ended: _game.gameOver);
      case PauseResult.resume:
      case null:
        if (wasRunning && !_game.gameOver) startClock();
        if (!_game.gameOver) _scheduleGravity();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final module = ref.read(gameByIdProvider(widget.moduleId))!;
    final style = quadfallStyleFromId(styleIdFor(ref, module));
    final over = _game.gameOver;

    return GameScaffold(
      onOverflow: _openPause,
      ended: over,
      progressSaved: false,
      statusBar: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoardChip(label: 'score', value: formatGrouped(_game.score)),
            const Gap.h(Insets.s2),
            BoardChip(label: 'lines', value: '${_game.lines}'),
            const Gap.h(Insets.s2),
            BoardChip(label: 'lvl', value: '${_game.level}'),
          ],
        ),
      ),
      board: LayoutBuilder(
        builder: (context, c) {
          final landscape = c.maxWidth > c.maxHeight * 1.15;
          final sideW = landscape ? 110.0 : 76.0;
          final maxBoardW = math.max(120.0, c.maxWidth - (landscape ? sideW * 2 + 24 : sideW + 14));
          final cell = math.min(maxBoardW / QuadfallGame.cols, c.maxHeight / QuadfallGame.rows);
          final boardW = cell * QuadfallGame.cols;
          final boardH = cell * QuadfallGame.rows;

          final boardWidget = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _rotate,
            onPanStart: (_) {
              _dragAccumX = 0;
              _dragAccumY = 0;
            },
            onPanUpdate: (d) {
              _dragAccumX += d.delta.dx;
              _dragAccumY += d.delta.dy;
              final stepX = math.max(16.0, cell * 0.9);
              while (_dragAccumX >= stepX) {
                _dragAccumX -= stepX;
                _right();
              }
              while (_dragAccumX <= -stepX) {
                _dragAccumX += stepX;
                _left();
              }
              final stepY = math.max(20.0, cell * 1.0);
              while (_dragAccumY >= stepY) {
                _dragAccumY -= stepY;
                _softDropStep();
              }
            },
            onPanEnd: (d) {
              final v = d.velocity.pixelsPerSecond;
              if (v.dy > 560 && v.dy > v.dx.abs() * 1.4) {
                _hardDrop();
              }
            },
            child: Container(
              width: boardW,
              height: boardH,
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: t.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: ValueListenableBuilder<int>(
                  valueListenable: _revision,
                  builder: (_, rev, _) => CustomPaint(
                    painter: QuadfallPainter(
                      game: _game,
                      style: style,
                      tokens: t,
                      clearFlash: _clearFlash,
                      revision: rev,
                    ),
                  ),
                ),
              ),
            ),
          );

          final holdBox = _SideBox(
            label: 'HOLD',
            onTap: _hold,
            child: MiniPolyomino(
              type: _game.holdType,
              style: style,
              size: landscape ? 56 : 44,
              dimmed: !_game.canHold,
            ),
          );

          final nextBox = _SideBox(
            label: 'NEXT',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _game.nextPreview.length; i++) ...[
                  if (i > 0) const Gap(Insets.s2),
                  MiniPolyomino(
                    type: _game.nextPreview[i],
                    style: style,
                    size: landscape ? 56 : 42,
                  ),
                ],
              ],
            ),
          );

          if (landscape) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(width: sideW, child: holdBox),
                const Gap.h(Insets.s3),
                boardWidget,
                const Gap.h(Insets.s3),
                SizedBox(width: sideW, child: nextBox),
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              boardWidget,
              const Gap.h(Insets.s3),
              SizedBox(
                width: sideW,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    holdBox,
                    const Gap(Insets.s3),
                    nextBox,
                  ],
                ),
              ),
            ],
          );
        },
      ),
      controls: over
          ? Padding(
              padding: const EdgeInsets.only(top: Insets.s3),
              child: GameOverStrip(
                title: 'Stacked to the top',
                subtitle: '${formatGrouped(_game.score)} pts · ${_game.lines} lines.',
                primaryLabel: 'Play again',
                onPrimary: _restart,
                secondaryLabel: 'Change pace',
                onSecondary: () => leaveGame(context, ended: true),
              ),
            )
          : Padding(
              padding: const EdgeInsets.only(top: Insets.s3),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Row(
                    children: [
                      Expanded(
                        child: _PadKey(
                          icon: Icons.keyboard_arrow_left_rounded,
                          label: 'Move left',
                          onTap: _left,
                        ),
                      ),
                      const Gap.h(Insets.s2),
                      Expanded(
                        child: _PadKey(
                          icon: Icons.rotate_right_rounded,
                          label: 'Rotate',
                          onTap: _rotate,
                        ),
                      ),
                      const Gap.h(Insets.s2),
                      Expanded(
                        child: _PadKey(
                          icon: Icons.keyboard_double_arrow_down_rounded,
                          label: 'Hard drop',
                          accent: true,
                          onTap: _hardDrop,
                        ),
                      ),
                      const Gap.h(Insets.s2),
                      Expanded(
                        child: _PadKey(
                          icon: Icons.keyboard_arrow_down_rounded,
                          label: 'Soft drop',
                          onTap: _softDropStep,
                        ),
                      ),
                      const Gap.h(Insets.s2),
                      Expanded(
                        child: _PadKey(
                          icon: Icons.keyboard_arrow_right_rounded,
                          label: 'Move right',
                          onTap: _right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _SideBox extends StatelessWidget {
  const _SideBox({required this.label, required this.child, this.onTap});
  final String label;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = Container(
      padding: const EdgeInsets.symmetric(vertical: Insets.s3, horizontal: Insets.s2),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: Radii.containerBR,
        border: Border.all(color: t.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: DallyType.label.copyWith(fontSize: 9.5, letterSpacing: 1.3, color: t.textFaint),
          ),
          const Gap(Insets.s2),
          child,
        ],
      ),
    );
    if (onTap == null) return card;
    return Pressable(
      kind: PressKind.button,
      restRadius: Radii.container,
      pressedRadius: 10,
      builder: (_, radius, _) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: Insets.s3, horizontal: Insets.s2),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: t.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: DallyType.label.copyWith(fontSize: 9.5, letterSpacing: 1.3, color: t.textFaint),
              ),
              const Gap(Insets.s2),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        kind: PressKind.button,
        restRadius: Radii.cell,
        pressedRadius: 6,
        builder: (context, radius, _) => Material(
          color: accent ? t.accent : t.surface,
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: accent ? t.accent : t.border),
              ),
              child: Icon(icon, size: 22, color: accent ? t.onAccent : t.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
