import 'dart:math' as math;
import 'dart:typed_data';

import '../../../../core/util/dally_random.dart';

enum LifePattern {
  glider,
  spinner,
  runner,
}

/// Conway B3/S23 cellular automaton in flat byte buffers.
///
/// Pure Dart and zero heap allocations on each simulation step.
class LifeSim {
  LifeSim({
    required this.cols,
    required this.rows,
    required this.rng,
    this.wrap = true,
  })  : cells = Uint8List(cols * rows),
        age = Uint8List(cols * rows),
        _next = Uint8List(cols * rows),
        _nextAge = Uint8List(cols * rows);

  final int cols;
  final int rows;
  final DallyRandom rng;
  bool wrap;

  Uint8List cells;
  Uint8List age;
  Uint8List _next;
  Uint8List _nextAge;

  int generation = 0;

  bool inside(int c, int r) => c >= 0 && c < cols && r >= 0 && r < rows;
  int index(int c, int r) => r * cols + c;

  double get fillRatio {
    var alive = 0;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] != 0) alive++;
    }
    return alive / cells.length;
  }

  void setCell(int c, int r, bool alive) {
    if (!inside(c, r)) return;
    final i = index(c, r);
    cells[i] = alive ? 1 : 0;
    age[i] = alive ? 1 : 0;
  }

  void paintLine(int c0, int r0, int c1, int r1, bool alive) {
    var x = c0, y = r0;
    final dx = (c1 - c0).abs(), dy = -(r1 - r0).abs();
    final sx = c0 < c1 ? 1 : -1, sy = r0 < r1 ? 1 : -1;
    var err = dx + dy;
    final steps = math.max(dx, -dy) + 1;
    for (var s = 0; s < steps; s++) {
      setCell(x, y, alive);
      if (x == c1 && y == r1) return;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        x += sx;
      }
      if (e2 <= dx) {
        err += dx;
        y += sy;
      }
    }
  }

  void stamp(int c, int r, LifePattern pattern) {
    final offsets = switch (pattern) {
      LifePattern.glider => const [(0, -1), (1, 0), (-1, 1), (0, 1), (1, 1)],
      LifePattern.spinner => const [
          (-2, 0),
          (-1, 0),
          (0, 0),
          (1, 0),
          (2, 0),
          (0, -1),
          (0, 1),
        ],
      LifePattern.runner => const [
          (-1, -1),
          (2, -1),
          (-2, 0),
          (-2, 1),
          (2, 1),
          (-2, 2),
          (-1, 2),
          (0, 2),
          (1, 2),
        ],
    };
    for (final (dx, dy) in offsets) {
      final rawC = c + dx;
      final rawR = r + dy;
      if (!wrap && (rawC < 0 || rawC >= cols || rawR < 0 || rawR >= rows)) {
        continue;
      }
      final cc = rawC % cols;
      final rr = rawR % rows;
      setCell(cc < 0 ? cc + cols : cc, rr < 0 ? rr + rows : rr, true);
    }
  }

  void seedRandom({double density = 0.24}) {
    for (var i = 0; i < cells.length; i++) {
      final alive = rng.nextDouble() < density;
      cells[i] = alive ? 1 : 0;
      age[i] = alive ? 1 : 0;
    }
    generation = 0;
  }

  void clear() {
    cells.fillRange(0, cells.length, 0);
    age.fillRange(0, age.length, 0);
    generation = 0;
  }

  Uint8List snapshot() => Uint8List.fromList(cells);
  Uint8List ageSnapshot() => Uint8List.fromList(age);

  void restore(Uint8List savedCells, Uint8List savedAges) {
    cells.setAll(0, savedCells);
    age.setAll(0, savedAges);
  }

  void copyFrom(LifeSim other) {
    final copyCols = math.min(cols, other.cols);
    final copyRows = math.min(rows, other.rows);
    for (var r = 0; r < copyRows; r++) {
      for (var c = 0; c < copyCols; c++) {
        final si = other.index(c, r);
        final di = index(c, r);
        cells[di] = other.cells[si];
        age[di] = other.age[si];
      }
    }
    generation = other.generation;
  }

  int _cellAt(int c, int r) {
    if (wrap) {
      final wc = c < 0 ? c + cols : (c >= cols ? c - cols : c);
      final wr = r < 0 ? r + rows : (r >= rows ? r - rows : r);
      return cells[wr * cols + wc];
    }
    if (!inside(c, r)) return 0;
    return cells[r * cols + c];
  }

  void step() {
    for (var r = 0; r < rows; r++) {
      final rowOff = r * cols;
      for (var c = 0; c < cols; c++) {
        final i = rowOff + c;
        final n = _cellAt(c - 1, r - 1) +
            _cellAt(c, r - 1) +
            _cellAt(c + 1, r - 1) +
            _cellAt(c - 1, r) +
            _cellAt(c + 1, r) +
            _cellAt(c - 1, r + 1) +
            _cellAt(c, r + 1) +
            _cellAt(c + 1, r + 1);
        final alive = cells[i] != 0;
        final nextAlive = alive ? (n == 2 || n == 3) : n == 3;
        _next[i] = nextAlive ? 1 : 0;
        _nextAge[i] = nextAlive ? math.min(255, age[i] + 1) : 0;
      }
    }
    final tmpC = cells;
    cells = _next;
    _next = tmpC;
    final tmpA = age;
    age = _nextAge;
    _nextAge = tmpA;
    generation++;
  }
}
