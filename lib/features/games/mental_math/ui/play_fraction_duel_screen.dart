import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/game/game_module.dart';
import '../../../../core/game/session_recorder.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/services/haptics.dart';
import '../../../../core/storage/game_session.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/theme/type_scale.dart';
import '../../../../core/util/game_clock.dart';
import '../../../../core/widgets/game_exit.dart';
import '../../../../core/widgets/style_picker_sheet.dart';
import '../logic/fraction_generator.dart';
import '../logic/math_session.dart';
import '../math_difficulty.dart';
import 'math_summary_screen.dart';
import 'mental_math_scaffold.dart';

enum FractionCardStyle { stacked, slash, framed }

FractionCardStyle fractionCardStyleFromId(String id) => switch (id) {
      'slash' => FractionCardStyle.slash,
      'framed' => FractionCardStyle.framed,
      _ => FractionCardStyle.stacked,
    };

/// Fraction Duel — 20 rapid fraction & percentage comparisons (<, =, >).
class PlayFractionDuelScreen extends ConsumerStatefulWidget {
  const PlayFractionDuelScreen({super.key, required this.module});
  final GameModule module;

  @override
  ConsumerState<PlayFractionDuelScreen> createState() =>
      _PlayFractionDuelScreenState();
}

class _PlayFractionDuelScreenState extends ConsumerState<PlayFractionDuelScreen>
    with WidgetsBindingObserver, GameClock {
  static const int _questions = 20;

  late MathSession _session;
  late FractionQuestion _question;
  late DateTime _startedAt;
  late DateTime _questionAt;
  final List<bool> _history = [];
  Color? _feedback;
  bool _finished = false;
  bool _locking = false;
  int _sessionGen = 0;
  Timer? _advanceTimer;

  MathDifficulty get _difficulty => ref.read(mathDifficultyProvider);

  @override
  void initState() {
    super.initState();
    initClock();
    _start();
  }

  @override
  void dispose() {
    _sessionGen++;
    _advanceTimer?.cancel();
    disposeClock();
    super.dispose();
  }

  void _start() {
    _sessionGen++;
    _advanceTimer?.cancel();
    _locking = false;
    _session = MathSession(limit: const QuestionLimit(_questions));
    _startedAt = DateTime.now();
    _history.clear();
    _finished = false;
    _next();
    resetClock();
    startClock();
  }

  void _next() {
    _question = generateFractionQuestion(ref.read(randomProvider), _difficulty);
    _questionAt = DateTime.now();
  }

  void _pick(FractionRel rel) {
    if (_finished || _locking) return;
    _locking = true;
    final right = rel == _question.answer;
    final t = context.tokens;
    _session.answer(
      wasCorrect: right,
      responseMillis: DateTime.now().difference(_questionAt).inMilliseconds,
      miss: right
          ? null
          : MissedQuestion(
              prompt: _question.prompt,
              given: rel.symbol,
              correct: _question.answer.symbol,
              note:
                  '${(_question.left.value * 100).toStringAsFixed(0)}% vs ${(_question.right.value * 100).toStringAsFixed(0)}%'),
    );
    right ? Haptics.light(ref) : Haptics.heavy(ref);
    setState(() {
      _history.add(right);
      _feedback = right ? t.success : t.danger;
    });
    final gen = _sessionGen;
    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 140), () {
      if (!mounted || _sessionGen != gen) return;
      _locking = false;
      setState(() => _feedback = null);
      if (_session.isOver) {
        _finish();
      } else {
        setState(_next);
      }
    });
  }

  void _finish() {
    stopClock();
    setState(() => _finished = true);
    recordSession(
      ref,
      gameId: widget.module.id,
      startedAt: _startedAt,
      durationSeconds: elapsedSeconds,
      outcome: SessionOutcome.completed,
      configLabel: _difficulty.label,
      score: _session.correct,
      extras: {
        'questions': _session.asked,
        'accuracy': _session.accuracy ?? 0,
        'bestStreak': _session.bestStreak,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = fractionCardStyleFromId(styleIdFor(ref, widget.module));
    _session.setElapsed(elapsedSeconds);

    if (_finished) {
      final previous = ref
          .read(historyRepositoryProvider)
          .aggregateFor(widget.module.id)
          .config(_difficulty.label)
          .metric('bestStreak')
          .best(higherIsBetter: true);
      return MathSummary(
        headline: '${_session.correct}/${_session.asked}',
        headlineLabel: 'right · ${_difficulty.label}',
        isNewBest: previous == null || _session.bestStreak > previous,
        previousBest: previous == null ? null : '${previous.round()} streak',
        cells: [
          ('Best streak', _session.bestStreak > 0 ? '${_session.bestStreak}' : null),
          ('Accuracy', _session.accuracy == null
              ? null
              : '${(_session.accuracy! * 100).round()}%'),
          ('Missed', '${_session.wrong}'),
          ('Time', '${elapsedSeconds}s'),
        ],
        session: _session,
        onPlayAgain: () => setState(_start),
        onBack: () => leaveGame(context, ended: true),
      );
    }

    return MentalMathScaffold(
      module: widget.module,
      difficulty: _difficulty,
      progress: _session.progress,
      feedback: _feedback,
      onRestart: () => setState(_start),
      stylePreviewBuilder: (context, _, id) => _FractionPreviewChip(
        style: fractionCardStyleFromId(id),
      ),
      stats: [MathStat('streak', _session.streak > 0 ? '${_session.streak}' : null)],
      prompt: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: _TermView(term: _question.left, style: style)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Insets.s3),
              child: Text(
                '?',
                style: DallyType.monoLg.copyWith(fontSize: 32, color: t.accent),
              ),
            ),
            Expanded(child: _TermView(term: _question.right, style: style)),
          ],
        ),
      ),
      answerSurface: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final ok in _history.reversed.take(12).toList().reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    width: 12,
                    height: 3,
                    decoration: BoxDecoration(
                      color: ok ? t.accent : t.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const Gap(Insets.s4),
          Row(
            children: [
              for (var i = 0; i < FractionRel.values.length; i++) ...[
                if (i > 0) const Gap.h(Insets.s3),
                Expanded(
                  child: _ChoiceKey(
                    symbol: FractionRel.values[i].symbol,
                    semanticLabel: FractionRel.values[i].name,
                    onTap: () => _pick(FractionRel.values[i]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TermView extends StatelessWidget {
  const _TermView({required this.term, required this.style});
  final FractionTerm term;
  final FractionCardStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget inner;
    if (term.isPercent || style == FractionCardStyle.slash) {
      inner = Text(
        term.inlineLabel,
        textAlign: TextAlign.center,
        style: DallyType.monoLg.copyWith(fontSize: 38, color: t.textPrimary),
      );
    } else {
      inner = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${term.numerator}',
            style: DallyType.monoLg.copyWith(fontSize: 34, height: 1.05, color: t.textPrimary),
          ),
          Container(
            width: 44,
            height: 2.5,
            margin: const EdgeInsets.symmetric(vertical: 4),
            color: t.textMuted,
          ),
          Text(
            '${term.denominator}',
            style: DallyType.monoLg.copyWith(fontSize: 34, height: 1.05, color: t.textPrimary),
          ),
        ],
      );
    }

    if (style != FractionCardStyle.framed) return Center(child: inner);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Insets.s3, vertical: Insets.s4),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: Radii.containerBR,
        border: Border.all(color: t.border),
      ),
      child: Center(child: inner),
    );
  }
}

class _ChoiceKey extends StatelessWidget {
  const _ChoiceKey({
    required this.symbol,
    required this.semanticLabel,
    required this.onTap,
  });

  final String symbol;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Pressable(
        kind: PressKind.button,
        restRadius: Radii.container,
        pressedRadius: 10,
        builder: (context, radius, _) => Material(
          color: t.surface,
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: t.border),
              ),
              child: Center(
                child: Text(symbol,
                    style: DallyType.monoLg.copyWith(fontSize: 28, color: t.textPrimary)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FractionPreviewChip extends StatelessWidget {
  const _FractionPreviewChip({required this.style});
  final FractionCardStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: style == FractionCardStyle.framed ? t.surfaceAlt : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: style == FractionCardStyle.framed ? Border.all(color: t.border) : null,
      ),
      child: style == FractionCardStyle.slash
          ? Text('3/4', style: DallyType.monoSm.copyWith(fontSize: 13, color: t.textPrimary))
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('3', style: DallyType.monoSm.copyWith(fontSize: 11, height: 1, color: t.textPrimary)),
                Container(width: 14, height: 1.5, margin: const EdgeInsets.symmetric(vertical: 2), color: t.textMuted),
                Text('4', style: DallyType.monoSm.copyWith(fontSize: 11, height: 1, color: t.textPrimary)),
              ],
            ),
    );
  }
}
