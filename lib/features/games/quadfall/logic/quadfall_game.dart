import 'dart:math' as math;

import '../../../../core/util/dally_random.dart';

enum PolyType { I, O, T, S, Z, J, L }

/// Pure Dart falling-polyomino engine (10×20 matrix, 7-bag shuffle, wall
/// kicks, hold slot, ghost projection).
class QuadfallGame {
  QuadfallGame({
    required this.rng,
    this.startLevel = 1,
    this.showGhost = true,
  }) : board = List<PolyType?>.filled(cols * rows, null) {
    level = startLevel;
    _refillBag();
    _refillBag();
    _spawnNext();
  }

  static const int cols = 10;
  static const int rows = 20;

  final DallyRandom rng;
  final int startLevel;
  final bool showGhost;

  final List<PolyType?> board;
  final List<PolyType> _queue = [];

  late PolyType activeType;
  int activeRot = 0;
  int activeCol = 3;
  int activeRow = 0;

  PolyType? holdType;
  bool _holdUsed = false;

  int score = 0;
  int lines = 0;
  late int level;
  bool gameOver = false;

  List<PolyType> get nextPreview => _queue.take(2).toList(growable: false);
  bool get canHold => !_holdUsed && !gameOver;

  /// Gravity step period in milliseconds, smoothly quickening as lines climb.
  int get tickMs => math.max(95, 760 - (level - 1) * 58);

  PolyType? at(int col, int row) => board[row * cols + col];

  void _refillBag() {
    final bag = List<PolyType>.from(PolyType.values);
    for (var i = bag.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = bag[i];
      bag[i] = bag[j];
      bag[j] = tmp;
    }
    _queue.addAll(bag);
  }

  bool _spawnNext() {
    if (_queue.length < 7) _refillBag();
    return _spawnPiece(_queue.removeAt(0));
  }

  bool _spawnPiece(PolyType type) {
    activeType = type;
    activeRot = 0;
    activeCol = 3;
    activeRow = 0;
    _holdUsed = false;
    if (!_fits(activeType, activeRot, activeCol, activeRow)) {
      gameOver = true;
      return false;
    }
    return true;
  }

  /// Relative `(dx, dy)` inside a 4×4 bounding box for [type] and [rotation].
  static List<(int, int)> shapeCells(PolyType type, int rotation) {
    final rot = ((rotation % 4) + 4) % 4;
    return _shapes[type]![rot];
  }

  List<(int, int)> get activeCells => shapeCells(activeType, activeRot)
      .map((p) => (activeCol + p.$1, activeRow + p.$2))
      .toList(growable: false);

  int get ghostRow {
    var r = activeRow;
    while (_fits(activeType, activeRot, activeCol, r + 1)) {
      r++;
    }
    return r;
  }

  List<(int, int)> get ghostCells {
    final gr = ghostRow;
    return shapeCells(activeType, activeRot)
        .map((p) => (activeCol + p.$1, gr + p.$2))
        .toList(growable: false);
  }

  bool _fits(PolyType type, int rot, int col, int row) {
    for (final (dx, dy) in shapeCells(type, rot)) {
      final c = col + dx;
      final r = row + dy;
      if (c < 0 || c >= cols || r < 0 || r >= rows) return false;
      if (board[r * cols + c] != null) return false;
    }
    return true;
  }

  bool moveLeft() {
    if (gameOver) return false;
    if (_fits(activeType, activeRot, activeCol - 1, activeRow)) {
      activeCol--;
      return true;
    }
    return false;
  }

  bool moveRight() {
    if (gameOver) return false;
    if (_fits(activeType, activeRot, activeCol + 1, activeRow)) {
      activeCol++;
      return true;
    }
    return false;
  }

  bool rotate({bool clockwise = true}) {
    if (gameOver || activeType == PolyType.O) return false;
    final nextRot = (activeRot + (clockwise ? 1 : 3)) % 4;
    const kicks = <(int, int)>[
      (0, 0),
      (-1, 0),
      (1, 0),
      (0, -1),
      (-2, 0),
      (2, 0),
      (-1, -1),
      (1, -1),
    ];
    for (final (kx, ky) in kicks) {
      if (_fits(activeType, nextRot, activeCol + kx, activeRow + ky)) {
        activeRot = nextRot;
        activeCol += kx;
        activeRow += ky;
        return true;
      }
    }
    return false;
  }

  bool hold() {
    if (!canHold) return false;
    final current = activeType;
    if (holdType == null) {
      holdType = current;
      _spawnNext();
    } else {
      final swapped = holdType!;
      holdType = current;
      _spawnPiece(swapped);
    }
    _holdUsed = true;
    return true;
  }

  /// Drops one row; returns locked/cleared info if resting on surface.
  ({bool moved, bool locked, List<int> cleared}) softDrop({bool userInitiated = false}) {
    if (gameOver) return (moved: false, locked: false, cleared: const []);
    if (_fits(activeType, activeRot, activeCol, activeRow + 1)) {
      activeRow++;
      if (userInitiated) score += 1;
      return (moved: true, locked: false, cleared: const []);
    }
    final cleared = _lockActive();
    return (moved: false, locked: true, cleared: cleared);
  }

  /// Drops immediately to the ghost landing row and locks. Returns cleared row indices.
  ({int distance, List<int> cleared}) hardDrop() {
    if (gameOver) return (distance: 0, cleared: const []);
    final target = ghostRow;
    final dist = target - activeRow;
    activeRow = target;
    score += dist * 2;
    final cleared = _lockActive();
    return (distance: dist, cleared: cleared);
  }

  List<int> _lockActive() {
    for (final (dx, dy) in shapeCells(activeType, activeRot)) {
      final c = activeCol + dx;
      final r = activeRow + dy;
      if (r >= 0 && r < rows && c >= 0 && c < cols) {
        board[r * cols + c] = activeType;
      }
    }

    final cleared = <int>[];
    for (var r = rows - 1; r >= 0; r--) {
      var full = true;
      for (var c = 0; c < cols; c++) {
        if (board[r * cols + c] == null) {
          full = false;
          break;
        }
      }
      if (full) cleared.add(r);
    }

    if (cleared.isNotEmpty) {
      // Compact non-cleared rows downwards cleanly.
      var writeRow = rows - 1;
      final clearedSet = cleared.toSet();
      for (var readRow = rows - 1; readRow >= 0; readRow--) {
        if (clearedSet.contains(readRow)) continue;
        if (writeRow != readRow) {
          for (var c = 0; c < cols; c++) {
            board[writeRow * cols + c] = board[readRow * cols + c];
          }
        }
        writeRow--;
      }
      for (var r = writeRow; r >= 0; r--) {
        for (var c = 0; c < cols; c++) {
          board[r * cols + c] = null;
        }
      }
      const lineBonus = [0, 100, 300, 500, 800];
      score += lineBonus[cleared.length.clamp(0, 4)] * level;
      lines += cleared.length;
      level = math.max(startLevel, startLevel + lines ~/ 10);
    }

    _spawnNext();
    return cleared;
  }

  void reset() {
    board.fillRange(0, board.length, null);
    _queue.clear();
    holdType = null;
    _holdUsed = false;
    score = 0;
    lines = 0;
    level = startLevel;
    gameOver = false;
    _refillBag();
    _refillBag();
    _spawnNext();
  }

  static final Map<PolyType, List<List<(int, int)>>> _shapes = {
    PolyType.I: const [
      [(0, 1), (1, 1), (2, 1), (3, 1)],
      [(2, 0), (2, 1), (2, 2), (2, 3)],
      [(0, 2), (1, 2), (2, 2), (3, 2)],
      [(1, 0), (1, 1), (1, 2), (1, 3)],
    ],
    PolyType.O: const [
      [(1, 0), (2, 0), (1, 1), (2, 1)],
      [(1, 0), (2, 0), (1, 1), (2, 1)],
      [(1, 0), (2, 0), (1, 1), (2, 1)],
      [(1, 0), (2, 0), (1, 1), (2, 1)],
    ],
    PolyType.T: const [
      [(1, 0), (0, 1), (1, 1), (2, 1)],
      [(1, 0), (1, 1), (2, 1), (1, 2)],
      [(0, 1), (1, 1), (2, 1), (1, 2)],
      [(1, 0), (0, 1), (1, 1), (1, 2)],
    ],
    PolyType.S: const [
      [(1, 0), (2, 0), (0, 1), (1, 1)],
      [(1, 0), (1, 1), (2, 1), (2, 2)],
      [(1, 1), (2, 1), (0, 2), (1, 2)],
      [(0, 0), (0, 1), (1, 1), (1, 2)],
    ],
    PolyType.Z: const [
      [(0, 0), (1, 0), (1, 1), (2, 1)],
      [(2, 0), (1, 1), (2, 1), (1, 2)],
      [(0, 1), (1, 1), (1, 2), (2, 2)],
      [(1, 0), (0, 1), (1, 1), (0, 2)],
    ],
    PolyType.J: const [
      [(0, 0), (0, 1), (1, 1), (2, 1)],
      [(1, 0), (2, 0), (1, 1), (1, 2)],
      [(0, 1), (1, 1), (2, 1), (2, 2)],
      [(1, 0), (1, 1), (0, 2), (1, 2)],
    ],
    PolyType.L: const [
      [(2, 0), (0, 1), (1, 1), (2, 1)],
      [(1, 0), (1, 1), (1, 2), (2, 2)],
      [(0, 1), (1, 1), (2, 1), (0, 2)],
      [(0, 0), (1, 0), (1, 1), (1, 2)],
    ],
  };
}
