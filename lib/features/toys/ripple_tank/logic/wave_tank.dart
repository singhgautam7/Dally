import 'dart:math' as math;
import 'dart:typed_data';

/// 2D damped scalar wave heightfield for Ripple Tank.
///
/// Pure numerical integration in flat typed buffers so 60Hz ticks perform
/// zero heap allocations.
class WaveTank {
  WaveTank({required this.cols, required this.rows})
      : _a = Float32List(cols * rows),
        _b = Float32List(cols * rows),
        walls = Uint8List(cols * rows);

  final int cols;
  final int rows;

  Float32List _a;
  Float32List _b;
  final Uint8List walls;

  /// Current wave heights in row-major order.
  Float32List get heights => _a;

  bool inside(int c, int r) => c >= 0 && c < cols && r >= 0 && r < rows;
  int index(int c, int r) => r * cols + c;

  /// Adds a smooth cosine droplet pulse centred at `(c, r)`.
  void drop(int c, int r, {int radius = 2, double impulse = 1.0}) {
    final rr = radius * radius;
    for (var dy = -radius; dy <= radius; dy++) {
      for (var dx = -radius; dx <= radius; dx++) {
        final d2 = dx * dx + dy * dy;
        if (d2 > rr) continue;
        final x = c + dx, y = r + dy;
        if (!inside(x, y)) continue;
        final i = index(x, y);
        if (walls[i] != 0) continue;
        final dist = math.sqrt(d2);
        final w = 0.5 * (1 + math.cos(math.pi * dist / (radius + 0.5)));
        _a[i] = (_a[i] + impulse * w).clamp(-2.0, 2.0);
      }
    }
  }

  /// Paints or clears reflective barrier cells across `[radius]`.
  void paintWall(int c, int r, {required bool wall, int radius = 1}) {
    final rr = radius * radius;
    for (var dy = -radius; dy <= radius; dy++) {
      for (var dx = -radius; dx <= radius; dx++) {
        if (dx * dx + dy * dy > rr) continue;
        final x = c + dx, y = r + dy;
        if (!inside(x, y)) continue;
        final i = index(x, y);
        walls[i] = wall ? 1 : 0;
        if (wall) {
          _a[i] = 0;
          _b[i] = 0;
        }
      }
    }
  }

  /// Draws a straight segment of barrier or drops between two cells.
  void paintLine(
    int c0,
    int r0,
    int c1,
    int r1, {
    required bool asWall,
    required bool eraseWall,
    int radius = 1,
  }) {
    var x = c0, y = r0;
    final dx = (c1 - c0).abs(), dy = -(r1 - r0).abs();
    final sx = c0 < c1 ? 1 : -1, sy = r0 < r1 ? 1 : -1;
    var err = dx + dy;
    final steps = math.max(dx, -dy) + 1;
    for (var s = 0; s < steps; s++) {
      if (asWall || eraseWall) {
        paintWall(x, y, wall: asWall, radius: radius);
      } else {
        drop(x, y, radius: radius, impulse: 0.75);
      }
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

  /// Advances one wave step using nearest-neighbour finite differences.
  void step({double damping = 0.985}) {
    final cur = _a;
    final prev = _b;
    for (var r = 1; r < rows - 1; r++) {
      final rowOff = r * cols;
      for (var c = 1; c < cols - 1; c++) {
        final i = rowOff + c;
        if (walls[i] != 0) {
          prev[i] = 0;
          continue;
        }
        final avg = (cur[i - 1] + cur[i + 1] + cur[i - cols] + cur[i + cols]) * 0.5;
        var next = (avg - prev[i]) * damping;
        if (next.abs() < 0.0005) next = 0;
        prev[i] = next.clamp(-2.0, 2.0);
      }
    }
    // Zero outer border cleanly so energy reflects evenly without edge leak.
    for (var c = 0; c < cols; c++) {
      prev[c] = 0;
      prev[(rows - 1) * cols + c] = 0;
    }
    for (var r = 0; r < rows; r++) {
      prev[r * cols] = 0;
      prev[r * cols + cols - 1] = 0;
    }
    // Swap buffers in-place without allocation.
    _a = prev;
    _b = cur;
  }

  void clearWaves() {
    _a.fillRange(0, _a.length, 0);
    _b.fillRange(0, _b.length, 0);
  }

  void clearAll() {
    clearWaves();
    walls.fillRange(0, walls.length, 0);
  }

  /// Preserves overlapping waves and walls when the viewport resizes.
  void copyFrom(WaveTank other) {
    final copyCols = math.min(cols, other.cols);
    final copyRows = math.min(rows, other.rows);
    for (var r = 0; r < copyRows; r++) {
      for (var c = 0; c < copyCols; c++) {
        final si = other.index(c, r);
        final di = index(c, r);
        _a[di] = other._a[si];
        _b[di] = other._b[si];
        walls[di] = other.walls[si];
      }
    }
  }
}
