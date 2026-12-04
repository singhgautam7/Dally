import '../../../../core/util/dally_random.dart';

enum NonogramMark { empty, filled, crossed }

class NonogramPuzzle {
  NonogramPuzzle({
    required this.size,
    required this.solution,
    required this.rowClues,
    required this.colClues,
  });

  final int size;
  final List<bool> solution;
  final List<List<int>> rowClues;
  final List<List<int>> colClues;

  bool solutionAt(int r, int c) => solution[r * size + c];
}

List<int> cluesForLine(List<bool> line) {
  final runs = <int>[];
  var run = 0;
  for (final v in line) {
    if (v) {
      run++;
    } else if (run > 0) {
      runs.add(run);
      run = 0;
    }
  }
  if (run > 0) runs.add(run);
  return runs.isEmpty ? const [0] : runs;
}

bool _listEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Fast line-intersection solver checking whether every cell can be deduced
/// iteratively without guessing.
bool isLineSolvable(
  List<List<int>> rowClues,
  List<List<int>> colClues,
  int size,
) {
  // Known state: -1 = unknown, 0 = empty, 1 = filled.
  final known = List<int>.filled(size * size, -1);
  final line = List<int>.filled(size, -1);

  bool solveLine(List<int> runs) {
    if (runs.length == 1 && runs[0] == 0) {
      for (var i = 0; i < size; i++) {
        if (line[i] == 1) return false;
        line[i] = 0;
      }
      return true;
    }

    var allFilled = (1 << size) - 1;
    var allEmpty = (1 << size) - 1;
    var count = 0;

    // Precompute suffix minimums so branches prune instantly.
    final minTail = List<int>.filled(runs.length + 1, 0);
    for (var k = runs.length - 1; k >= 0; k--) {
      minTail[k] = runs[k] + (k < runs.length - 1 ? 1 + minTail[k + 1] : 0);
    }

    void search(int runIdx, int pos, int mask) {
      if (runIdx == runs.length) {
        for (var i = pos; i < size; i++) {
          if (line[i] == 1) return;
        }
        allFilled &= mask;
        allEmpty &= ~mask;
        count++;
        return;
      }
      final len = runs[runIdx];
      final maxStart = size - minTail[runIdx];
      for (var start = pos; start <= maxStart; start++) {
        // Gaps before start must allow 0.
        var ok = true;
        for (var g = pos; g < start; g++) {
          if (line[g] == 1) {
            ok = false;
            break;
          }
        }
        if (!ok) break; // Earlier forced 1 can never be skipped.
        for (var x = start; x < start + len; x++) {
          if (line[x] == 0) {
            ok = false;
            break;
          }
        }
        if (!ok) continue;
        final after = start + len;
        if (after < size && line[after] == 1) continue;
        var nextMask = mask;
        for (var x = start; x < after; x++) {
          nextMask |= (1 << x);
        }
        search(runIdx + 1, after + 1, nextMask);
      }
    }

    search(0, 0, 0);
    if (count == 0) return false;
    for (var i = 0; i < size; i++) {
      if ((allFilled & (1 << i)) != 0) line[i] = 1;
      if ((allEmpty & (1 << i)) != 0) line[i] = 0;
    }
    return true;
  }

  var changed = true;
  while (changed) {
    changed = false;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        line[c] = known[r * size + c];
      }
      if (!solveLine(rowClues[r])) return false;
      for (var c = 0; c < size; c++) {
        if (known[r * size + c] != line[c]) {
          known[r * size + c] = line[c];
          changed = true;
        }
      }
    }
    for (var c = 0; c < size; c++) {
      for (var r = 0; r < size; r++) {
        line[r] = known[r * size + c];
      }
      if (!solveLine(colClues[c])) return false;
      for (var r = 0; r < size; r++) {
        if (known[r * size + c] != line[r]) {
          known[r * size + c] = line[r];
          changed = true;
        }
      }
    }
  }
  return !known.contains(-1);
}

/// Generates a non-trivial, 100%-logically-deducible Nonogram puzzle.
NonogramPuzzle generateNonogram(DallyRandom rng, int size) {
  final density = size == 5 ? 0.56 : (size == 10 ? 0.60 : 0.64);
  for (var attempt = 0; attempt < 48; attempt++) {
    final sol = List<bool>.generate(size * size, (_) => rng.nextDouble() < density);
    // Avoid degenerate all-empty or all-full rows/cols.
    var filledCount = 0;
    for (final b in sol) {
      if (b) filledCount++;
    }
    if (filledCount < size || filledCount > size * size - size) continue;

    final rows = [
      for (var r = 0; r < size; r++)
        cluesForLine([for (var c = 0; c < size; c++) sol[r * size + c]]),
    ];
    final cols = [
      for (var c = 0; c < size; c++)
        cluesForLine([for (var r = 0; r < size; r++) sol[r * size + c]]),
    ];
    if (rows.any((l) => l.length == 1 && l[0] == 0) ||
        cols.any((l) => l.length == 1 && l[0] == 0)) {
      continue;
    }
    if (isLineSolvable(rows, cols, size)) {
      return NonogramPuzzle(
        size: size,
        solution: sol,
        rowClues: rows,
        colClues: cols,
      );
    }
  }

  // Uniquely line-solvable triangular fallback for any grid size.
  final sol = List<bool>.generate(size * size, (i) {
    final r = i ~/ size, c = i % size;
    return c <= r;
  });
  return NonogramPuzzle(
    size: size,
    solution: sol,
    rowClues: [
      for (var r = 0; r < size; r++)
        cluesForLine([for (var c = 0; c < size; c++) sol[r * size + c]]),
    ],
    colClues: [
      for (var c = 0; c < size; c++)
        cluesForLine([for (var r = 0; r < size; r++) sol[r * size + c]]),
    ],
  );
}

class NonogramGame {
  NonogramGame({required this.puzzle, required this.checkMistakes})
      : marks = List<NonogramMark>.filled(puzzle.size * puzzle.size, NonogramMark.empty);

  final NonogramPuzzle puzzle;
  final bool checkMistakes;
  final List<NonogramMark> marks;
  int mistakes = 0;

  int get size => puzzle.size;
  NonogramMark at(int r, int c) => marks[r * size + c];

  List<NonogramMark> snapshot() => List<NonogramMark>.from(marks);
  void restore(List<NonogramMark> snap) => marks.setAll(0, snap);

  bool isRowSolved(int r) => _listEquals(
        cluesForLine([
          for (var c = 0; c < size; c++) at(r, c) == NonogramMark.filled,
        ]),
        puzzle.rowClues[r],
      );

  bool isColSolved(int c) => _listEquals(
        cluesForLine([
          for (var r = 0; r < size; r++) at(r, c) == NonogramMark.filled,
        ]),
        puzzle.colClues[c],
      );

  bool get isSolved {
    for (var i = 0; i < size; i++) {
      if (!isRowSolved(i) || !isColSolved(i)) return false;
    }
    return true;
  }

  int get targetFilled {
    var n = 0;
    for (final v in puzzle.solution) {
      if (v) n++;
    }
    return n;
  }

  int get currentFilled {
    var n = 0;
    for (final m in marks) {
      if (m == NonogramMark.filled) n++;
    }
    return n;
  }

  /// Applies [tool] to `(r, c)`. Returns `(changed, mistake)` flags.
  ({bool changed, bool mistake}) apply(int r, int c, NonogramMark tool) {
    final idx = r * size + c;
    final current = marks[idx];
    if (tool == NonogramMark.filled) {
      if (current == NonogramMark.filled) return (changed: false, mistake: false);
      if (checkMistakes && !puzzle.solutionAt(r, c)) {
        mistakes++;
        marks[idx] = NonogramMark.crossed;
        return (changed: true, mistake: true);
      }
      marks[idx] = NonogramMark.filled;
      return (changed: true, mistake: false);
    }
    if (tool == NonogramMark.crossed) {
      final next = current == NonogramMark.crossed ? NonogramMark.empty : NonogramMark.crossed;
      marks[idx] = next;
      return (changed: true, mistake: false);
    }
    if (current == NonogramMark.empty) return (changed: false, mistake: false);
    marks[idx] = NonogramMark.empty;
    return (changed: true, mistake: false);
  }
}
