// ignore_for_file: sort_child_properties_last
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/game/how_to_launcher.dart';
import '../../../../core/game/session_recorder.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/services/haptics.dart';
import '../../../../core/storage/game_session.dart';
import '../../../../core/theme/dally_tokens.dart';
import '../../../../core/theme/motion.dart';
import '../../../../core/theme/spacing.dart';
import '../../../../core/widgets/fields.dart';
import '../../../../core/theme/type_scale.dart';
import '../../../../core/widgets/game_exit.dart';
import '../../../../core/widgets/pause_sheet.dart';
import '../../../../core/widgets/primary_pill.dart';
import '../logic/undercover_game.dart';
import '../undercover_config.dart';
import '../undercover_providers.dart';

/// The whole Undercover flow, sequenced by [_Phase].
///
/// The deal is the phone-passing peek-guard: nothing secret appears without a
/// deliberate tap by a named person, the word never shares a screen with
/// another player's name, and the card hides again on a tap.
///
/// After the deal the phone stops being private and becomes the table's clock:
/// **describe → vote → reveal**, repeated. There is no night phase.
enum _Phase {
  pass,
  covered,
  revealed,
  hidden,
  ready,
  describe,
  vote,
  privateVote,
  result,
  whiteGuess,
  over,
}

class PlayUndercoverScreen extends ConsumerStatefulWidget {
  const PlayUndercoverScreen({super.key, required this.moduleId, required this.config});
  final String moduleId;
  final UndercoverConfig config;

  @override
  ConsumerState<PlayUndercoverScreen> createState() => _PlayUndercoverScreenState();
}

class _PlayUndercoverScreenState extends ConsumerState<PlayUndercoverScreen>
    with TickerProviderStateMixin, MotionRunner {
  final _back = GlobalKey<GameBackScopeState>();
  final _guess = TextEditingController();

  @override
  bool get motionReduced => _reduceMotion;
  bool _reduceMotion = false;

  late UndercoverGame _game;
  _Phase _phase = _Phase.pass;

  /// The deal queue: who still has to look, in order. "Not me" pushes a player
  /// to the back of it rather than skipping them.
  late List<int> _dealQueue;

  /// Describe round: how far down the speaking order the table has got.
  int _speaker = 0;

  /// Voting.
  List<int> _voters = const [];
  int _voterCursor = 0;
  int? _selected;

  /// The candidate whose dot is popping in, so only the newest one animates.
  int? _lastVoted;

  int? _eliminated;
  UndercoverRole? _eliminatedRole;
  bool _tiedRound = false;
  bool _whiteWasRight = false;

  DateTime _startedAt = DateTime.now();
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = readReduceMotion(context, ref);
  }

  @override
  void dispose() {
    _guess.dispose();
    super.dispose();
  }

  void _deal() {
    final config = widget.config.normalised();
    _game = UndercoverGame.deal(
      names: config.names,
      undercover: config.undercover,
      mrWhite: config.mrWhite,
      pair: ref.read(undercoverDeckProvider).draw(difficulty: config.difficulty),
      rng: ref.read(randomProvider),
    );
    _dealQueue = List<int>.generate(config.names.length, (i) => i);
    _phase = _Phase.pass;
    _speaker = 0;
    _selected = null;
    _lastVoted = null;
    _eliminated = null;
    _eliminatedRole = null;
    _tiedRound = false;
    _whiteWasRight = false;
    _recorded = false;
    _guess.clear();
    _startedAt = DateTime.now();
  }

  // ── The deal ──────────────────────────────────────────────────────────────

  int get _dealIndex => _dealQueue.first;
  int get _dealtSoFar => _game.players.length - _dealQueue.length;

  /// "Not me" pushes that player to the back of the queue rather than skipping
  /// them: everyone still has to look before the game starts.
  void _notMe() {
    if (_dealQueue.length < 2) return;
    setState(() => _dealQueue.add(_dealQueue.removeAt(0)));
  }

  void _advanceDeal() {
    setState(() {
      _dealQueue.removeAt(0);
      _phase = _dealQueue.isEmpty ? _Phase.ready : _Phase.pass;
    });
  }

  // ── Describe ──────────────────────────────────────────────────────────────

  void _nextSpeaker() {
    final order = _game.speakingOrder;
    if (_speaker + 1 < order.length) {
      setState(() => _speaker++);
    } else {
      _startVote();
    }
  }

  // ── Vote ──────────────────────────────────────────────────────────────────

  void _startVote() {
    setState(() {
      _selected = null;
      _lastVoted = null;
      _voters = _game.aliveIndexes;
      _voterCursor = 0;
      _phase = widget.config.voting == UndercoverVoting.private
          ? _Phase.privateVote
          : _Phase.vote;
    });
  }

  /// Open ballot: **one tap is one vote**, from whoever is holding the phone.
  ///
  /// Several people voting for the same suspect is the normal case — three
  /// votes on one name is what the screen is for — so a tap always adds until
  /// every living player has had their say. The phone is on the table and taps
  /// are anonymous, so no row is ever tied to a particular voter.
  void _openBallotTap(int candidate) {
    if (!_game.castOpenVote(candidate)) return;
    Haptics.selection(ref);
    // The newest dot pops in.
    play(MotionPreset.pop);
    setState(() => _lastVoted = candidate);
  }

  /// Takes back the last vote cast *for this name*. A tap on a name with no
  /// votes takes nothing, so it can never remove somebody else's.
  void _retractVoteFor(int candidate) {
    if (!_game.retractVoteFor(candidate)) return;
    Haptics.light(ref);
    setState(() => _lastVoted = null);
  }

  void _submitPrivateVote() {
    if (_selected == null) return;
    _game.castVote(voter: _voters[_voterCursor], candidate: _selected!);
    Haptics.selection(ref);
    if (_voterCursor + 1 < _voters.length) {
      setState(() {
        _voterCursor++;
        _selected = null;
      });
    } else {
      _resolve();
    }
  }

  void _resolve() {
    final result = _game.resolve();
    if (result.tied) {
      setState(() {
        _tiedRound = true;
        _eliminated = null;
        _eliminatedRole = null;
        _phase = _Phase.result;
      });
      return;
    }
    _applyElimination(result.eliminated!);
  }

  void _applyElimination(int index) {
    final role = _game.eliminate(index);
    Haptics.medium(ref);
    play(MotionPreset.appear);
    setState(() {
      _tiedRound = false;
      _eliminated = index;
      _eliminatedRole = role;
      _phase = _game.awaitingWhiteGuess ? _Phase.whiteGuess : _Phase.result;
    });
  }

  void _lockInGuess() {
    final right = _game.guessWord(_guess.text);
    Haptics.medium(ref);
    setState(() {
      _whiteWasRight = right;
      _phase = _game.isOver ? _Phase.over : _Phase.result;
    });
    if (_game.isOver) _record();
  }

  void _giveUpGuess() {
    _game.declineGuess();
    setState(() => _phase = _game.isOver ? _Phase.over : _Phase.result);
    if (_game.isOver) _record();
  }

  void _afterResult() {
    if (_game.isOver) {
      _record();
      setState(() => _phase = _Phase.over);
      return;
    }
    _game.nextRound();
    setState(() {
      _speaker = 0;
      _phase = _Phase.describe;
    });
  }

  void _record() {
    if (_recorded) return;
    _recorded = true;
    final outcome = _game.outcome;
    recordSession(
      ref,
      gameId: widget.moduleId,
      startedAt: _startedAt,
      durationSeconds: DateTime.now().difference(_startedAt).inSeconds,
      outcome: outcome == UndercoverOutcome.civilians
          ? SessionOutcome.won
          : SessionOutcome.lost,
      configLabel: widget.config.configLabel,
      extras: {
        'players': widget.config.playerCount,
        'rounds': _game.round,
        // Wins split by role — the three numbers the stats page shows.
        'civilianWins': outcome == UndercoverOutcome.civilians ? 1 : 0,
        'undercoverWins': outcome == UndercoverOutcome.undercover ? 1 : 0,
        'mrWhiteWins': outcome == UndercoverOutcome.mrWhite ? 1 : 0,
        if (_game.whiteGuess != null) 'whiteGuesses': 1,
        if (_game.whiteGuess != null)
          'whiteGuessLanded': outcome == UndercoverOutcome.mrWhite ? 1 : 0,
      },
    );
  }

  // ── Chrome ────────────────────────────────────────────────────────────────

  Future<void> _openPause() async {
    _back.currentState?.notePauseSeen();
    final result = await showPauseSheet(
      context,
      ref,
      title: 'Undercover',
      configLine: widget.config.label,
      timeLabel: '',
      onHowToPlay: () => openHowTo(context, ref,
          moduleId: widget.moduleId, subtitle: 'Undercover · ${widget.config.label}'),
    );
    if (!mounted) return;
    switch (result) {
      case PauseResult.restart:
        setState(_deal);
      case PauseResult.exit:
        await leaveGame(context, ended: _phase == _Phase.over);
      case PauseResult.resume:
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GameBackScope(
      key: _back,
      onPause: _openPause,
      ended: _phase == _Phase.over,
      child: Scaffold(
        backgroundColor: t.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Insets.s5, Insets.s4, Insets.s5, Insets.s5),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: OverflowButton(onTap: _openPause),
                ),
                Expanded(child: _body(t)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(DallyTokens t) => switch (_phase) {
        _Phase.pass => _passStage(t),
        _Phase.covered => _coveredStage(t),
        _Phase.revealed => _revealedStage(t),
        _Phase.hidden => _hiddenStage(t),
        _Phase.ready => _readyStage(t),
        _Phase.describe => _describeStage(t),
        _Phase.vote => _openVoteStage(t),
        _Phase.privateVote => _privateVoteStage(t),
        _Phase.result => _resultStage(t),
        _Phase.whiteGuess => _whiteGuessStage(t),
        _Phase.over => _overStage(t),
      };

  // ── Deal stages ───────────────────────────────────────────────────────────

  String get _dealCaption =>
      '${_dealtSoFar + 1} / ${_game.players.length}';

  Widget _passStage(DallyTokens t) {
    final p = _game.players[_dealIndex];
    return _Stage(
      caption: _dealCaption,
      children: [
        Text('Pass the phone to',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 16, color: t.textMuted)),
        const Gap(Insets.s3),
        Text(p.name,
            style: DallyType.displayLg.copyWith(fontSize: 40, color: t.textPrimary),
            textAlign: TextAlign.center),
        const Gap(Insets.s5),
        Text('Hold it so nobody else can see, then tap to look at your word.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 14, height: 1.5, color: t.textFaint)),
      ],
      primaryLabel: "I'm ${p.name}",
      onPrimary: () => setState(() => _phase = _Phase.covered),
      secondaryLabel: _dealQueue.length > 1 ? 'Not me' : null,
      onSecondary: _notMe,
    );
  }

  Widget _coveredStage(DallyTokens t) {
    final p = _game.players[_dealIndex];
    return _Stage(
      caption: '${p.name.toUpperCase()} · $_dealCaption',
      children: [
        Semantics(
          button: true,
          label: 'Reveal word card',
          child: Pressable(
            kind: PressKind.card,
            child: Material(
              color: t.surfaceAlt,
              shape: RoundedRectangleBorder(
                borderRadius: Radii.containerBR,
                side: BorderSide(color: t.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _phase = _Phase.revealed),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
                    child: Column(
                      children: [
                        Icon(Icons.visibility_off_rounded, size: 34, color: t.textFaint),
                        const Gap(Insets.s4),
                        Text('Your word is under here',
                            textAlign: TextAlign.center,
                            style: DallyType.bodyStrong.copyWith(fontSize: 20, color: t.textPrimary)),
                        const Gap(Insets.s2),
                        Text('Tap the card to reveal',
                            textAlign: TextAlign.center,
                            style: DallyType.body.copyWith(fontSize: 14, height: 1.5, color: t.textFaint)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _revealedStage(DallyTokens t) {
    final index = _dealIndex;
    final p = _game.players[index];
    final word = _game.wordFor(index);
    return _Stage(
      caption: '${p.name.toUpperCase()} · $_dealCaption',
      children: [
        Semantics(
          button: true,
          label: 'Hide word card',
          child: Pressable(
            kind: PressKind.card,
            child: Material(
              color: t.surfaceAlt,
              shape: RoundedRectangleBorder(
                borderRadius: Radii.containerBR,
                side: BorderSide(
                  color: word == null ? t.accent : t.border,
                  width: word == null ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _phase = _Phase.covered),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.all(Insets.s5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(t, 'Your word'),
                        const Gap(Insets.s2),
                        if (word != null) ...[
                          Text(word,
                              style: DallyType.monoLg
                          .copyWith(fontSize: 34, letterSpacing: -0.5, color: t.accent)),
                  const Gap(Insets.s3),
                  Text('Describe it in one word when your turn comes. Do not say the word itself.',
                      style: DallyType.body
                          .copyWith(fontSize: 14, height: 1.5, color: t.textMuted)),
                ] else ...[
                  Text('You have no word.',
                      style: DallyType.displayLg.copyWith(fontSize: 26, color: t.accent)),
                  const Gap(Insets.s3),
                  Text('Listen, blend in, and work out what everyone else is describing.',
                      style: DallyType.body
                          .copyWith(fontSize: 14, height: 1.5, color: t.textMuted)),
                ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Gap(Insets.s4),
        Text('Tap again to hide.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 13, color: t.textFaint)),
      ],
      primaryLabel: 'Hide and pass on',
      onPrimary: () => setState(() => _phase = _Phase.hidden),
    );
  }

  Widget _hiddenStage(DallyTokens t) {
    final last = _dealQueue.length == 1;
    final next = last ? null : _game.players[_dealQueue[1]];
    return _Stage(
      caption: 'CARD HIDDEN',
      children: [
        Icon(Icons.check_circle_outline_rounded, size: 40, color: t.success),
        const Gap(Insets.s4),
        Text('Card hidden',
            textAlign: TextAlign.center,
            style: DallyType.bodyStrong.copyWith(fontSize: 20, color: t.textMuted)),
        if (next != null) ...[
          const Gap(Insets.s2),
          Text('Pass the phone to',
              textAlign: TextAlign.center,
              style: DallyType.body.copyWith(fontSize: 15, color: t.textFaint)),
          const Gap(Insets.s1),
          Text(next.name,
              textAlign: TextAlign.center,
              style: DallyType.title.copyWith(fontSize: 22, color: t.textPrimary)),
        ],
      ],
      primaryLabel: last ? 'Everyone is ready' : 'Continue',
      onPrimary: _advanceDeal,
    );
  }

  Widget _readyStage(DallyTokens t) => _Stage(
        children: [
          Text('Everyone has\nlooked.',
              textAlign: TextAlign.center,
              style: DallyType.displayLg
                  .copyWith(fontSize: 38, height: 1.05, color: t.textPrimary)),
          const Gap(Insets.s4),
          Text('Put the phone on the table. One word each, out loud, in the order it shows.',
              textAlign: TextAlign.center,
              style: DallyType.body.copyWith(fontSize: 16, height: 1.5, color: t.textMuted)),
        ],
        primaryLabel: 'Start round 1',
        onPrimary: () => setState(() => _phase = _Phase.describe),
      );

  // ── Describe ──────────────────────────────────────────────────────────────

  Widget _describeStage(DallyTokens t) {
    final order = _game.speakingOrder;
    final current = order[_speaker.clamp(0, order.length - 1)];
    return _Stage(
      caption: 'ROUND ${_game.round} · DESCRIBING',
      scroll: true,
      children: [
        Text('Now describing',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 14, color: t.textMuted)),
        const Gap(Insets.s2),
        Text(_game.players[current].name,
            textAlign: TextAlign.center,
            style: DallyType.displayLg.copyWith(fontSize: 34, color: t.textPrimary)),
        const Gap(Insets.s3),
        Text('One word about your own word. Say it out loud.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 15, height: 1.5, color: t.textMuted)),
        const Gap(Insets.s6),
        _label(t, 'Speaking order'),
        const Gap(Insets.s2),
        for (var i = 0; i < order.length; i++)
          _OrderRow(
            position: '${i + 1}',
            name: _game.players[order[i]].name,
            state: i < _speaker
                ? _SpeakerState.done
                : (i == _speaker ? _SpeakerState.current : _SpeakerState.waiting),
          ),
        for (final i in _game.players.asMap().keys)
          if (!_game.players[i].alive)
            _OrderRow(
              position: '—',
              name: _game.players[i].name,
              state: _SpeakerState.out,
            ),
      ],
      primaryLabel: _speaker + 1 < order.length
          ? '${_game.players[current].name} has spoken'
          : 'Everyone has spoken — vote',
      onPrimary: _nextSpeaker,
    );
  }

  // ── Vote ──────────────────────────────────────────────────────────────────

  Widget _openVoteStage(DallyTokens t) {
    final complete = _game.ballotComplete;
    final leaders = _game.leaders;
    final leaderName = leaders.length == 1 ? _game.players[leaders.first].name : null;
    final tally = _game.tally;
    final pop = motionPreset == MotionPreset.pop ? motionEased.popScale() : 1.0;
    return _Stage(
      caption: 'ROUND ${_game.round} · VOTING',
      scroll: true,
      children: [
        Text('Who is out?',
            textAlign: TextAlign.center,
            style: DallyType.displayLg.copyWith(fontSize: 30, color: t.textPrimary)),
        const Gap(Insets.s2),
        Text('One tap each. Tap again to take a vote back.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 14, color: t.textMuted)),
        const Gap(Insets.s5),
        for (final i in _game.aliveIndexes)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.s2),
            child: _CandidateRow(
              name: _game.players[i].name,
              votes: tally[i] ?? 0,
              // The leader is the one the button under the ballot names.
              leading: leaders.contains(i) && (tally[i] ?? 0) > 0,
              // While the ballot is open a tap adds a vote; once it is full a
              // tap takes one back, which is how a mis-tap is corrected.
              onTap: complete ? () => _retractVoteFor(i) : () => _openBallotTap(i),
              popScale: _lastVoted == i ? pop : 1,
            ),
          ),
        const Gap(Insets.s3),
        _VotesCast(cast: _game.votesCast, of: _game.aliveCount),
      ],
      primaryLabel: leaderName == null ? 'Vote out' : 'Vote out $leaderName',
      primaryEnabled: complete && leaderName != null,
      onPrimary: _resolve,
    );
  }

  Widget _privateVoteStage(DallyTokens t) {
    final voter = _voters[_voterCursor];
    return _Stage(
      caption: 'ROUND ${_game.round} · PRIVATE VOTE',
      scroll: true,
      children: [
        Text('${_game.players[voter].name}, your vote',
            textAlign: TextAlign.center,
            style: DallyType.displayLg.copyWith(fontSize: 28, color: t.textPrimary)),
        const Gap(Insets.s2),
        Text('Everyone else, look away.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 14, color: t.textFaint)),
        const Gap(Insets.s5),
        for (final i in _game.candidatesFor(voter))
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.s2),
            child: _CandidateRow(
              name: _game.players[i].name,
              // A private ballot never shows a running tally.
              votes: null,
              leading: _selected == i,
              onTap: () => setState(() => _selected = i),
            ),
          ),
      ],
      primaryLabel: 'Submit and pass',
      primaryEnabled: _selected != null,
      onPrimary: _submitPrivateVote,
    );
  }

  // ── Reveal ────────────────────────────────────────────────────────────────

  Widget _resultStage(DallyTokens t) {
    if (_tiedRound) {
      return _Stage(
        caption: 'ROUND ${_game.round} · RESULT',
        children: [
          Text('Nobody is out',
              textAlign: TextAlign.center,
              style: DallyType.displayLg.copyWith(fontSize: 32, color: t.textPrimary)),
          const Gap(Insets.s4),
          Text('The vote tied. Straight on to the next round — the order rotates by one.',
              textAlign: TextAlign.center,
              style: DallyType.body.copyWith(fontSize: 15, height: 1.5, color: t.textMuted)),
        ],
        primaryLabel: 'Round ${_game.round + 1}',
        onPrimary: _afterResult,
      );
    }

    final index = _eliminated!;
    final role = _eliminatedRole!;
    final scale = motionPreset == MotionPreset.appear
        ? motionEased.popScale(peak: 1.1)
        : 1.0;
    return _Stage(
      caption: 'ROUND ${_game.round} · RESULT',
      children: [
        Text('Voted out',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 14, color: t.textMuted)),
        const Gap(Insets.s2),
        Text(_game.players[index].name,
            textAlign: TextAlign.center,
            style: DallyType.title.copyWith(fontSize: 22, color: t.textPrimary)),
        const Gap(Insets.s4),
        // The one overshoot on this screen.
        Transform.scale(
          scale: scale,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: role.isHiding ? t.accent : t.surfaceAlt,
                borderRadius: Radii.pillBR,
                border: Border.all(color: role.isHiding ? t.accent : t.border),
              ),
              child: Text(role.label,
                  style: DallyType.bodyStrong.copyWith(
                      fontSize: 20, color: role.isHiding ? t.onAccent : t.textPrimary)),
            ),
          ),
        ),
        if (_game.whiteGuess != null && !_whiteWasRight) ...[
          const Gap(Insets.s4),
          Text('Guessed "${_game.whiteGuess}" — not the word.',
              textAlign: TextAlign.center,
              style: DallyType.body.copyWith(fontSize: 14, color: t.textFaint)),
        ],
        const Gap(Insets.s6),
        // Two counts, each taking half the row: the labels are long enough to
        // overflow a 320px phone if they are laid out at their natural width.
        Row(
          children: [
            Expanded(
              child: _Count(value: '${_game.hidingLeft}', label: 'Still hiding'),
            ),
            Expanded(
              child: _Count(value: '${_game.civiliansLeft}', label: 'Civilians left'),
            ),
          ],
        ),
      ],
      primaryLabel: _game.isOver ? 'See who won' : 'Round ${_game.round + 1}',
      onPrimary: _afterResult,
    );
  }

  Widget _whiteGuessStage(DallyTokens t) {
    final name = _game.players[_eliminated!].name;
    return _Stage(
      caption: 'LAST CHANCE',
      scroll: true,
      children: [
        Text('$name was Mr. White',
            textAlign: TextAlign.center,
            style: DallyType.title.copyWith(fontSize: 20, color: t.textMuted)),
        const Gap(Insets.s3),
        Text('Name the word the others were describing',
            textAlign: TextAlign.center,
            style: DallyType.displayLg.copyWith(fontSize: 26, height: 1.15, color: t.textPrimary)),
        const Gap(Insets.s3),
        Text('Get it right and you win the whole game, on your own.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 14, height: 1.5, color: t.textMuted)),
        const Gap(Insets.s5),
        LabelledField(
          controller: _guess,
          autofocus: true,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _guess.text.trim().isEmpty ? null : _lockInGuess(),
          hintText: 'Your guess',
          style: DallyType.monoLg.copyWith(fontSize: 28, color: t.textPrimary),
        ),
        const Gap(Insets.s3),
        Text('Spelling is forgiven — near misses count.',
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 13, color: t.textFaint)),
      ],
      primaryLabel: 'Lock in the guess',
      primaryEnabled: _guess.text.trim().isNotEmpty,
      onPrimary: _lockInGuess,
      secondaryLabel: 'Give up',
      onSecondary: _giveUpGuess,
    );
  }

  // ── Game over ─────────────────────────────────────────────────────────────

  Widget _overStage(DallyTokens t) {
    final outcome = _game.outcome!;
    final white = outcome == UndercoverOutcome.mrWhite;
    final title = switch (outcome) {
      UndercoverOutcome.civilians => 'Civilians win',
      UndercoverOutcome.undercover => 'Undercover win',
      UndercoverOutcome.mrWhite => '${_game.players[_eliminated!].name} wins',
    };
    final line = switch (outcome) {
      UndercoverOutcome.civilians => 'Everyone hiding is out.',
      UndercoverOutcome.undercover =>
        'They reached the table. Nobody found them in time.',
      UndercoverOutcome.mrWhite => 'Voted out as Mr. White, then named the word.',
    };
    return _Stage(
      caption: 'ROUND ${_game.round} · GAME OVER',
      scroll: true,
      children: [
        Text(title,
            textAlign: TextAlign.center,
            style: DallyType.displayLg.copyWith(
                fontSize: 38, color: outcome == UndercoverOutcome.civilians ? t.textPrimary : t.accent)),
        const Gap(Insets.s3),
        Text(line,
            textAlign: TextAlign.center,
            style: DallyType.body.copyWith(fontSize: 16, height: 1.5, color: t.textMuted)),
        const Gap(Insets.s5),
        Container(
          padding: const EdgeInsets.all(Insets.s4),
          decoration: BoxDecoration(
            color: t.surfaceAlt,
            borderRadius: Radii.containerBR,
            border: Border.all(color: t.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (white) ...[
                _label(t, 'Guessed'),
                const Gap(Insets.s1),
                Text(_game.whiteGuess ?? '',
                    style: DallyType.monoLg.copyWith(fontSize: 26, color: t.accent)),
                const Gap(Insets.s1),
                Text("The civilians' word exactly.",
                    style: DallyType.body.copyWith(fontSize: 13, color: t.textFaint)),
                const Gap(Insets.s4),
              ],
              _label(t, 'The words'),
              const Gap(Insets.s2),
              _WordRow(label: 'Civilians', word: _game.pair.civilian, accent: false),
              const Gap(Insets.s2),
              _WordRow(label: 'Undercover', word: _game.pair.undercover, accent: true),
              const Gap(Insets.s5),
              _label(t, 'Roles'),
              const Gap(Insets.s2),
              for (final p in _game.roster)
                Padding(
                  padding: const EdgeInsets.only(bottom: Insets.s2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(p.name,
                            style: DallyType.body.copyWith(fontSize: 15, color: t.textPrimary)),
                      ),
                      Text(p.role.label,
                          style: DallyType.body.copyWith(
                              fontSize: 13,
                              color: p.role.isHiding ? t.accent : t.textMuted)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      primaryLabel: 'Play again, same group',
      onPrimary: () => setState(_deal),
      secondaryLabel: 'Back to games',
      onSecondary: () => leaveGame(context, ended: true),
    );
  }

  Widget _label(DallyTokens t, String text) => Text(text.toUpperCase(),
      style: DallyType.label.copyWith(fontSize: 10, letterSpacing: 1.6, color: t.textFaint));
}

// ── Shared pieces ───────────────────────────────────────────────────────────

class _Stage extends StatelessWidget {
  const _Stage({
    required this.children,
    this.caption,
    this.primaryLabel,
    this.onPrimary,
    this.primaryEnabled = true,
    this.secondaryLabel,
    this.onSecondary,
    this.scroll = false,
  });

  final List<Widget> children;
  final String? caption;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final bool primaryEnabled;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Column(
        mainAxisAlignment: scroll ? MainAxisAlignment.start : MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (caption != null) ...[
            Text(caption!,
                textAlign: TextAlign.center,
                style: DallyType.label
                    .copyWith(fontSize: 11, letterSpacing: 1.6, color: t.textFaint)),
            const Gap(Insets.s6),
          ],
          ...children,
        ],
      ),
    );
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Align(
                  alignment: scroll ? Alignment.topCenter : Alignment.center,
                  child: content,
                ),
              ),
            ),
          ),
        ),
        if (primaryLabel != null) ...[
          const Gap(Insets.s4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: PrimaryPill(
                label: primaryLabel!, enabled: primaryEnabled, onPressed: onPrimary),
          ),
        ],
        if (secondaryLabel != null) ...[
          const Gap(Insets.s2),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: PrimaryPill.secondary(label: secondaryLabel!, onPressed: onSecondary),
          ),
        ],
      ],
    );
  }
}

enum _SpeakerState { done, current, waiting, out }

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.position, required this.name, required this.state});

  final String position;
  final String name;
  final _SpeakerState state;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final colour = switch (state) {
      _SpeakerState.current => t.textPrimary,
      _SpeakerState.done => t.textFaint,
      _SpeakerState.waiting => t.textMuted,
      _SpeakerState.out => t.textFaint,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s2),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(position,
                style: DallyType.monoSm.copyWith(fontSize: 12, color: t.textFaint)),
          ),
          Expanded(
            child: Text(name,
                style: DallyType.body.copyWith(
                  fontSize: 15,
                  fontWeight: state == _SpeakerState.current
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: colour,
                  decoration:
                      state == _SpeakerState.out ? TextDecoration.lineThrough : null,
                )),
          ),
          if (state == _SpeakerState.out)
            Text('OUT',
                style: DallyType.label
                    .copyWith(fontSize: 9, letterSpacing: 1.2, color: t.textFaint)),
          if (state == _SpeakerState.current)
            Icon(Icons.chevron_left_rounded, size: 18, color: t.accent),
        ],
      ),
    );
  }
}

/// One name on the ballot: the name, a dot for every vote it has taken, and
/// the count.
///
/// The dots are the point — a table can read "three on Sam" across a room
/// without parsing a numeral, and the numeral is there for the exact figure.
/// The leader takes a surface fill and an accent outline, so the name the
/// button is about to act on is never in doubt.
class _CandidateRow extends StatelessWidget {
  const _CandidateRow({
    required this.name,
    required this.votes,
    required this.leading,
    required this.onTap,
    this.popScale = 1,
  });

  final String name;

  /// Null on a private ballot, which never shows a running tally.
  final int? votes;

  /// The current leader (open ballot) or the selected name (private ballot).
  final bool leading;

  final VoidCallback onTap;

  /// Scale for the newest dot, so only the vote just cast pops.
  final double popScale;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final n = votes ?? 0;
    return Semantics(
      button: true,
      label: votes == null ? name : '$name, $n vote${n == 1 ? '' : 's'}',
      child: Pressable(
        kind: PressKind.row,
        child: Material(
          color: leading ? t.surfaceAlt : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.containerBR,
            side: BorderSide(
              color: leading ? t.accent : t.border,
              width: leading ? 1.4 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
              Expanded(
                child: Text(name,
                    style: DallyType.body.copyWith(
                      fontSize: 16,
                      fontWeight: leading ? FontWeight.w600 : FontWeight.w400,
                      color: t.textPrimary,
                    )),
              ),
              if (votes == null)
                // The private ballot marks the one name this voter picked.
                Icon(leading ? Icons.check_circle_rounded : Icons.circle_outlined,
                    size: 20, color: leading ? t.accent : t.textFaint)
              else ...[
                _VoteDots(count: n, popScale: popScale),
                const Gap.h(Insets.s3),
                SizedBox(
                  width: 18,
                  child: Text('$n',
                      textAlign: TextAlign.right,
                      style: DallyType.monoChip.copyWith(
                        fontSize: 14,
                        color: n == 0
                            // A zero is quieter than faint: it is the absence
                            // of information, not information.
                            ? Color.lerp(t.textFaint, t.bg, 0.45)
                            : (leading ? t.textPrimary : t.textMuted),
                      )),
                ),
              ],
            ],
          ),
        ),
        ),
        ),
      ),
    );
  }
}

/// One 8px accent dot per vote, 5px apart. The newest one pops in; the rest
/// hold, so a row that already had votes does not re-animate on every tap.
class _VoteDots extends StatelessWidget {
  const _VoteDots({required this.count, required this.popScale});

  final int count;
  final double popScale;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (count == 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const Gap.h(5),
          Transform.scale(
            scale: i == count - 1 ? popScale : 1,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
            ),
          ),
        ],
      ],
    );
  }
}

/// The running total, on its own quiet panel under the ballot.
class _VotesCast extends StatelessWidget {
  const _VotesCast({required this.cast, required this.of});

  final int cast;
  final int of;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: t.surfaceAlt, borderRadius: Radii.cellBR),
      child: Row(
        children: [
          Expanded(
            child: Text('Votes cast',
                style: DallyType.body.copyWith(fontSize: 14, color: t.textMuted)),
          ),
          Text('$cast / $of',
              style: DallyType.monoChip.copyWith(fontSize: 14, color: t.textPrimary)),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      children: [
        Text(value, style: DallyType.monoLg.copyWith(fontSize: 28, color: t.textPrimary)),
        const Gap(Insets.s1),
        Text(label.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DallyType.label
                .copyWith(fontSize: 9, letterSpacing: 1.2, color: t.textFaint)),
      ],
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({required this.label, required this.word, required this.accent});

  final String label;
  final String word;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 92,
          child: Text(label,
              style: DallyType.body.copyWith(fontSize: 13, color: t.textFaint)),
        ),
        Expanded(
          child: Text(word,
              style: DallyType.monoLg
                  .copyWith(fontSize: 22, color: accent ? t.accent : t.textPrimary)),
        ),
      ],
    );
  }
}
