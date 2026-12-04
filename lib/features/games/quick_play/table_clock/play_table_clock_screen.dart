import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/game/game_module.dart';
import '../../../../core/game/session_recorder.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/services/haptics.dart';
import '../../../../core/storage/game_session.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/theme/type_scale.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_stepper.dart';
import '../../../../core/widgets/segmented_selector.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../ui/quick_play_scaffold.dart';
import 'table_clock_logic.dart';

enum TableClockStyle { digital, bar, minimal }

TableClockStyle tableClockStyleFromId(String id) => switch (id) {
      'bar' => TableClockStyle.bar,
      'minimal' => TableClockStyle.minimal,
      _ => TableClockStyle.digital,
    };

class PlayTableClockScreen extends ConsumerStatefulWidget {
  const PlayTableClockScreen({super.key, required this.module});
  final GameModule module;

  @override
  ConsumerState<PlayTableClockScreen> createState() => _PlayTableClockScreenState();
}

class _PlayTableClockScreenState extends ConsumerState<PlayTableClockScreen>
    with WidgetsBindingObserver {
  final TableClockModel _clock = TableClockModel(playerCount: 2, baseSeconds: 180);
  final DateTime _openedAt = DateTime.now();
  Timer? _timer;
  int _lastTickMs = 0;
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void deactivate() {
    if (!_recorded && _clock.turnsPassed > 0) {
      _recorded = true;
      recordSession(
        ref,
        gameId: widget.module.id,
        startedAt: _openedAt,
        durationSeconds: DateTime.now().difference(_openedAt).inSeconds,
        outcome: SessionOutcome.completed,
        extras: {'turns': _clock.turnsPassed, 'players': _clock.playerCount},
      );
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _clock.running) {
      _pause();
    }
    super.didChangeAppLifecycleState(state);
  }

  void _syncTicker() {
    if (_clock.running) {
      _timer ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final dt = _lastTickMs == 0 ? 100 : (now - _lastTickMs).clamp(0, 500);
        _lastTickMs = now;
        final changed = _clock.tick(dt);
        if (!changed || !mounted) return;
        if (_clock.ended) {
          _timer?.cancel();
          _timer = null;
          Haptics.heavy(ref);
        }
        setState(() {});
      });
    } else {
      _timer?.cancel();
      _timer = null;
      _lastTickMs = 0;
    }
  }

  void _tapSeat(int seat) {
    final beforeRunning = _clock.running;
    final acted = _clock.tapSeat(seat);
    if (!acted) return;
    _lastTickMs = DateTime.now().millisecondsSinceEpoch;
    Haptics.selection(ref);
    setState(() {});
    if (_clock.running != beforeRunning) _syncTicker();
  }

  void _pause() {
    _clock.pause();
    _syncTicker();
    setState(() {});
  }

  void _togglePause() {
    if (_clock.running) {
      _pause();
    } else if (!_clock.ended) {
      _clock.resume();
      _lastTickMs = DateTime.now().millisecondsSinceEpoch;
      _syncTicker();
      setState(() {});
    }
  }

  void _reset({int? players, int? seconds}) {
    _clock.reset(players: players, seconds: seconds);
    _syncTicker();
    setState(() {});
  }

  String _formatMs(int ms) {
    final totalTenths = (ms + 99) ~/ 100;
    final secs = totalTenths ~/ 10;
    final mins = secs ~/ 60;
    final remSecs = secs % 60;
    if (secs < 10 && ms > 0) {
      return '$secs.${totalTenths % 10}';
    }
    return '${mins.toString().padLeft(2, '0')}:${remSecs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = tableClockStyleFromId(styleIdFor(ref, widget.module));
    final count = _clock.playerCount;
    final canTogglePause = !_clock.ended && (_clock.running || !_clock.isPristine);

    return QuickPlayScaffold(
      module: widget.module,
      busy: _clock.running,
      clearLabel: 'Reset',
      subtitle: '$count ${count == 1 ? 'player' : 'players'} · ${_clock.baseSeconds ~/ 60} min',
      onClear: _reset,
      stylePreviewBuilder: (context, _, id) => _ClockPreview(
        style: tableClockStyleFromId(id),
      ),
      result: LayoutBuilder(
        builder: (context, constraints) {
          final landscape = constraints.maxWidth > constraints.maxHeight * 1.1;
          Widget pad(int seat, {bool rotate180 = false}) {
            final ms = _clock.remainingMs[seat];
            final active = _clock.activeSeat == seat;
            final flagged = _clock.flaggedSeat == seat;
            final progress = _clock.baseSeconds > 0
                ? (ms / (_clock.baseSeconds * 1000)).clamp(0.0, 1.0)
                : 0.0;
            final widgetPad = _ClockPad(
              label: count == 1 ? (_clock.running ? 'Tap to pause' : 'Tap to start') : 'Player ${seat + 1}',
              timeText: _formatMs(ms),
              active: active,
              flagged: flagged,
              lowTime: ms > 0 && ms <= 10000,
              progress: progress,
              style: style,
              onTap: () => _tapSeat(seat),
            );
            return rotate180 ? RotatedBox(quarterTurns: 2, child: widgetPad) : widgetPad;
          }

          if (count == 1) {
            return SizedBox(
              width: double.infinity,
              height: constraints.maxHeight,
              child: pad(0),
            );
          }

          if (count == 2) {
            final children = [
              Expanded(child: pad(0, rotate180: !landscape)),
              Padding(
                padding: EdgeInsets.all(landscape ? Insets.s2 : Insets.s2),
                child: _MidBar(
                  running: _clock.running,
                  canTogglePause: canTogglePause,
                  ended: _clock.ended,
                  onTogglePause: _togglePause,
                  onReset: _reset,
                  vertical: landscape,
                ),
              ),
              Expanded(child: pad(1)),
            ];
            return SizedBox(
              width: double.infinity,
              height: constraints.maxHeight,
              child: landscape ? Row(children: children) : Column(children: children),
            );
          }

          // 3 or 4 players: clean 2×2 tabletop grid with centre pause bar.
          return SizedBox(
            width: double.infinity,
            height: constraints.maxHeight,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: pad(0, rotate180: !landscape)),
                      const Gap.h(Insets.s2),
                      Expanded(child: pad(1, rotate180: !landscape)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Insets.s2),
                  child: _MidBar(
                    running: _clock.running,
                    canTogglePause: canTogglePause,
                    ended: _clock.ended,
                    onTogglePause: _togglePause,
                    onReset: _reset,
                    vertical: false,
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: pad(2)),
                      const Gap.h(Insets.s2),
                      Expanded(
                        child: count == 4 ? pad(3) : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      controls: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('SEATS',
                  style: DallyType.label
                      .copyWith(fontSize: 10, letterSpacing: 1.4, color: t.textFaint)),
              const Spacer(),
              InlineStepper(
                value: '$count',
                onPrev: count > 1 ? () => _reset(players: count - 1) : null,
                onNext: count < 4 ? () => _reset(players: count + 1) : null,
              ),
            ],
          ),
          const Gap(Insets.s3),
          SegmentedSelector<int>(
            options: TableClockModel.presetSeconds,
            selected: _clock.baseSeconds,
            labelOf: (s) => '${s ~/ 60}m',
            onSelect: (s) => _reset(seconds: s),
          ),
        ],
      ),
    );
  }
}

class _ClockPad extends StatelessWidget {
  const _ClockPad({
    required this.label,
    required this.timeText,
    required this.active,
    required this.flagged,
    required this.lowTime,
    required this.progress,
    required this.style,
    required this.onTap,
  });

  final String label;
  final String timeText;
  final bool active;
  final bool flagged;
  final bool lowTime;
  final double progress;
  final TableClockStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = flagged
        ? t.danger.withValues(alpha: 0.16)
        : active
            ? t.accent
            : t.surface;
    final fg = flagged
        ? t.danger
        : active
            ? t.onAccent
            : t.textPrimary;
    final sub = flagged
        ? t.danger
        : active
            ? t.onAccent.withValues(alpha: 0.78)
            : t.textFaint;

    return Pressable(
      kind: PressKind.card,
      restRadius: Radii.container,
      pressedRadius: 10,
      builder: (context, radius, _) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: style == TableClockStyle.minimal && !active && !flagged
                  ? null
                  : Border.all(
                      color: flagged
                          ? t.danger
                          : (active ? t.accent : t.border),
                      width: lowTime && active ? 2 : 1,
                    ),
            ),
            child: Stack(
              children: [
                if (style == TableClockStyle.bar)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        widthFactor: 1,
                        heightFactor: progress,
                        child: ColoredBox(
                          color: (active ? t.onAccent : t.accent).withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Insets.s2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            flagged ? 'TIME UP' : label.toUpperCase(),
                            style: DallyType.label.copyWith(
                              fontSize: 10,
                              letterSpacing: 1.4,
                              color: sub,
                            ),
                          ),
                          const Gap(Insets.s2),
                          Text(
                            timeText,
                            style: DallyType.monoLg.copyWith(
                              fontSize: 52,
                              height: 1.05,
                              fontWeight: FontWeight.w600,
                              color: fg,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _MidBar extends StatelessWidget {
  const _MidBar({
    required this.running,
    required this.canTogglePause,
    required this.ended,
    required this.onTogglePause,
    required this.onReset,
    required this.vertical,
  });

  final bool running;
  final bool canTogglePause;
  final bool ended;
  final VoidCallback onTogglePause;
  final VoidCallback onReset;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final pauseBtn = AppButton(
      label: ended ? 'Reset' : (running ? 'Pause' : 'Resume'),
      leading: Icon(
        ended
            ? Icons.refresh_rounded
            : (running ? Icons.pause_rounded : Icons.play_arrow_rounded),
        size: 18,
      ),
      kind: AppButtonKind.tonal,
      compact: true,
      fullWidth: false,
      onPressed: ended ? onReset : (canTogglePause ? onTogglePause : null),
    );
    return vertical ? Center(child: pauseBtn) : Center(child: pauseBtn);
  }
}

class _ClockPreview extends StatelessWidget {
  const _ClockPreview({required this.style});
  final TableClockStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: 68,
      height: 36,
      decoration: BoxDecoration(
        color: t.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: style == TableClockStyle.minimal ? null : Border.all(color: t.border),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (style == TableClockStyle.bar)
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                widthFactor: 1,
                heightFactor: 0.55,
                child: ColoredBox(color: t.accent.withValues(alpha: 0.22)),
              ),
            ),
          Text(
            '03:00',
            style: DallyType.monoSm.copyWith(fontSize: 13, color: t.textPrimary),
          ),
        ],
      ),
    );
  }
}
