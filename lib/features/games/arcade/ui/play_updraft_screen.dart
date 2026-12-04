import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/game/game_loop.dart';
import '../../../../core/game/game_module.dart';
import '../../../../core/game/session_recorder.dart';
import '../../../../core/services/haptics.dart';
import '../../../../core/storage/game_session.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/motion.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../logic/updraft_core.dart';
import 'arcade_painters.dart';
import 'arcade_scaffold.dart';

/// Updraft — gravity pulls the token down, every tap gives it one upward
/// beat, and the pillars come in pairs with a gap between them.
///
/// It runs on the shared real-time foundation, so the sim owns the frame loop
/// and only the chrome uses motion tokens: Reduce Motion leaves the run
/// untouched and calms the card.
class PlayUpdraftScreen extends ConsumerStatefulWidget {
  const PlayUpdraftScreen({super.key, required this.module});
  final GameModule module;

  @override
  ConsumerState<PlayUpdraftScreen> createState() => _PlayUpdraftScreenState();
}

class _PlayUpdraftScreenState extends ConsumerState<PlayUpdraftScreen>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        RealTimeGameMixin,
        MotionRunner {
  @override
  bool get motionReduced => _reduceMotion;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = readReduceMotion(context, ref);
  }

  UpdraftCore? _core;
  Size _arena = Size.zero;
  ArcadeRunState _state = ArcadeRunState.ready;
  DateTime _startedAt = DateTime.now();
  double _best = 0;

  /// The beat the two round styles read instead of a tilt, and the single
  /// danger pass the arena edge takes on a crash.
  double _pulse = 0;
  double _edgeFlash = 0;
  bool _dying = false;
  int _runGen = 0;
  int _lastScore = 0;
  final ValueNotifier<int> _repaint = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _best = ref
            .read(historyRepositoryProvider)
            .aggregateFor(widget.module.id)
            .metric('score')
            .best(higherIsBetter: true)
            ?.toDouble() ??
        0;
  }

  @override
  void dispose() {
    _runGen++;
    WidgetsBinding.instance.removeObserver(this);
    _repaint.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Backgrounding pauses the simulation; it resumes exactly where it stopped.
    handleLifecycle(state);
    super.didChangeAppLifecycleState(state);
  }

  void _ensureCore(Size size, UpdraftToken token) {
    if (_core != null && _arena == size) {
      // Collision follows the visible silhouette, so a style picked from the
      // pause sheet has to reach the core. It never touches generation.
      _core!.token = token;
      return;
    }
    _arena = size;
    if (_core != null && (_state == ArcadeRunState.running || _dying)) {
      _core!
        ..token = token
        ..resize(size.width, size.height);
      return;
    }
    _core = UpdraftCore(
      rng: ref.read(randomProvider),
      arenaWidth: size.width,
      arenaHeight: size.height,
      token: token,
    );
    _lastScore = 0;
  }

  @override
  void onFixedUpdate(double dt) {
    final core = _core;
    if (core == null || _state != ArcadeRunState.running || _dying) return;
    core.step(dt);
    if (_pulse > 0) _pulse = (_pulse - dt * 8).clamp(0.0, 1.0);
    if (core.dead) _end();
  }

  @override
  void onLoopFrame() {
    if (!mounted) return;
    _repaint.value++;
    final s = _core?.score ?? 0;
    if (s != _lastScore) {
      _lastScore = s;
      setState(() {});
    }
  }

  Future<void> _end() async {
    if (_dying) return;
    _dying = true;
    final gen = _runGen;
    stopLoop();
    final core = _core!;
    Haptics.heavy(ref);
    recordSession(
      ref,
      gameId: widget.module.id,
      startedAt: _startedAt,
      durationSeconds: loopElapsedSeconds.round(),
      outcome: SessionOutcome.completed,
      score: core.score,
      extras: {'pillars': core.score},
    );
    if (core.score > _best) _best = core.score.toDouble();
    // Hold the token where it hit, take one danger pass along the arena edge,
    // then raise the card. Reduce Motion skips the flash cleanly.
    if (!_reduceMotion) {
      await play(MotionPreset.pulse, onTick: () {
        if (!mounted || _runGen != gen) return;
        _edgeFlash = motionEased.pulseAlpha;
        _repaint.value++;
      });
    }
    if (!mounted || _runGen != gen) return;
    setState(() {
      _edgeFlash = 0;
      _dying = false;
      _state = ArcadeRunState.over;
    });
  }

  void _startRun() {
    _runGen++;
    _dying = false;
    _lastScore = 0;
    _core!.reset();
    resetLoop();
    _startedAt = DateTime.now();
    _edgeFlash = 0;
    setState(() => _state = ArcadeRunState.running);
    startLoop();
    _beat();
  }

  /// Opening the game is starting it, held at frame zero until the first touch.
  void _tap() {
    if (_dying) return;
    switch (_state) {
      case ArcadeRunState.ready:
        _startRun();
      case ArcadeRunState.running:
        _beat();
      case ArcadeRunState.over:
        break; // The card owns the tap: instant restart.
    }
  }

  void _beat() {
    _core?.beat();
    _pulse = _reduceMotion ? 0 : 1;
    Haptics.light(ref);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final token = updraftTokenFromId(styleIdFor(ref, widget.module));
    final core = _core;

    return ArcadeScaffold(
      module: widget.module,
      state: _state,
      score: core == null ? '0' : '${core.score}',
      best: _best > 0 ? '${_best.round()}' : null,
      isNewBest: core != null && core.score >= _best && core.score > 0,
      readyHint: 'Tap to rise',
      onPause: pauseForUi,
      onResume: () {
        if (_state == ArcadeRunState.running) resumeFromUi();
      },
      onRestart: () {
        resumeFromUi();
        _startRun();
      },
      stylePreviewBuilder: (context, _, id) =>
          _TokenPreview(token: updraftTokenFromId(id)),
      arena: (context, size) {
        _ensureCore(size, token);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _tap(),
          child: ValueListenableBuilder<int>(
            valueListenable: _repaint,
            builder: (_, _, _) => CustomPaint(
              painter: UpdraftPainter(
                core: _core!,
                token: token,
                accent: t.accent,
                border: t.border,
                danger: t.danger,
                pulse: _pulse,
                edgeFlash: _edgeFlash,
                reduceMotion: _reduceMotion,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The token preview: the silhouette alone, in the live theme, at the size it
/// is drawn in the arena.
class _TokenPreview extends StatelessWidget {
  const _TokenPreview({required this.token});
  final UpdraftToken token;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 34,
        height: 34,
        child: CustomPaint(painter: _TokenPainter(token, context.tokens.accent)),
      );
}

class _TokenPainter extends CustomPainter {
  const _TokenPainter(this.token, this.colour);
  final UpdraftToken token;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) => paintUpdraftToken(
        canvas,
        token,
        Rect.fromCenter(
            center: size.center(Offset.zero),
            width: UpdraftCore.tokenSize,
            height: UpdraftCore.tokenSize),
        colour,
      );

  @override
  bool shouldRepaint(_TokenPainter old) =>
      old.token != token || old.colour != colour;
}
