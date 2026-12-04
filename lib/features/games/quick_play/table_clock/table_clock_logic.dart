/// Pure state machine for the multi-player Table Clock quick tool.
class TableClockModel {
  TableClockModel({
    this.playerCount = 2,
    this.baseSeconds = 180,
  })  : remainingMs = List<int>.filled(playerCount, baseSeconds * 1000),
        activeSeat = -1,
        _resumeSeat = 0,
        flaggedSeat = null,
        turnsPassed = 0;

  static const List<int> presetSeconds = [60, 180, 300, 600, 900];

  int playerCount;
  int baseSeconds;
  List<int> remainingMs;

  /// Currently ticking seat index (`0..playerCount-1`), or `-1` when idle/paused.
  int activeSeat;
  int _resumeSeat;
  int? flaggedSeat;
  int turnsPassed;

  bool get running => activeSeat >= 0 && !ended;
  bool get ended => flaggedSeat != null;
  bool get isPristine =>
      !running &&
      !ended &&
      turnsPassed == 0 &&
      remainingMs.every((ms) => ms == baseSeconds * 1000);

  /// Handles a tap on [seat].
  ///
  /// In 1P mode, tapping toggles countdown vs paused. In 2–4P mode, tapping
  /// starts the next player's clock when idle or hands the turn forward when it
  /// is currently [seat]'s own active clock.
  bool tapSeat(int seat) {
    if (ended || seat < 0 || seat >= playerCount) return false;
    if (playerCount == 1) {
      if (activeSeat == 0) {
        activeSeat = -1;
        _resumeSeat = 0;
      } else {
        activeSeat = 0;
        turnsPassed++;
      }
      return true;
    }
    if (activeSeat < 0) {
      activeSeat = (seat + 1) % playerCount;
      _resumeSeat = activeSeat;
      turnsPassed++;
      return true;
    }
    if (activeSeat == seat) {
      activeSeat = (seat + 1) % playerCount;
      _resumeSeat = activeSeat;
      turnsPassed++;
      return true;
    }
    return false;
  }

  /// Pauses any running clock while preserving which seat will resume.
  void pause() {
    if (activeSeat >= 0) {
      _resumeSeat = activeSeat;
      activeSeat = -1;
    }
  }

  /// Resumes the previously active seat (or seat 0 if untouched).
  void resume() {
    if (ended || running) return;
    activeSeat = _resumeSeat.clamp(0, playerCount - 1);
  }

  /// Advances active countdown by [dtMs]. Returns true on state transition.
  bool tick(int dtMs) {
    if (!running || dtMs <= 0) return false;
    final seat = activeSeat;
    final next = remainingMs[seat] - dtMs;
    if (next <= 0) {
      remainingMs[seat] = 0;
      flaggedSeat = seat;
      activeSeat = -1;
      return true;
    }
    remainingMs[seat] = next;
    return true;
  }

  void reset({int? players, int? seconds}) {
    if (players != null) playerCount = players.clamp(1, 4);
    if (seconds != null) baseSeconds = seconds;
    remainingMs = List<int>.filled(playerCount, baseSeconds * 1000);
    activeSeat = -1;
    _resumeSeat = 0;
    flaggedSeat = null;
    turnsPassed = 0;
  }
}
