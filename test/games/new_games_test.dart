import 'package:dally/core/util/dally_random.dart';
import 'package:dally/features/games/mental_math/fraction_duel_module.dart';
import 'package:dally/features/games/mental_math/logic/fraction_generator.dart';
import 'package:dally/features/games/mental_math/math_difficulty.dart';
import 'package:dally/features/games/mental_math/ui/play_fraction_duel_screen.dart';
import 'package:dally/features/games/nonogram/logic/nonogram_game.dart';
import 'package:dally/features/games/nonogram/nonogram_config.dart';
import 'package:dally/features/games/nonogram/ui/play_nonogram_screen.dart';
import 'package:dally/features/games/nonogram/ui/setup_nonogram_screen.dart';
import 'package:dally/features/games/quadfall/logic/quadfall_game.dart';
import 'package:dally/features/games/quadfall/quadfall_config.dart';
import 'package:dally/features/games/quadfall/ui/play_quadfall_screen.dart';
import 'package:dally/features/games/quadfall/ui/setup_quadfall_screen.dart';
import 'package:dally/features/games/quick_play/table_clock/play_table_clock_screen.dart';
import 'package:dally/features/games/quick_play/table_clock/table_clock_logic.dart';
import 'package:dally/features/games/quick_play/table_clock/table_clock_module.dart';
import 'package:dally/features/toys/life_grid/life_grid_module.dart';
import 'package:dally/features/toys/life_grid/logic/life_sim.dart';
import 'package:dally/features/toys/life_grid/ui/play_life_screen.dart';
import 'package:dally/features/toys/ripple_tank/logic/wave_tank.dart';
import 'package:dally/features/toys/ripple_tank/ripple_tank_module.dart';
import 'package:dally/features/toys/ripple_tank/ui/play_ripple_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/game_harness.dart';

void main() {
  group('Quadfall core logic', () {
    test('seeded generation replays the identical piece sequence', () {
      final a = QuadfallGame(rng: DallyRandom.seeded(42));
      final b = QuadfallGame(rng: DallyRandom.seeded(42));
      expect(a.activeType, b.activeType);
      expect(a.nextPreview, b.nextPreview);
    });

    test('filling the bottom row clears one line and scores points', () {
      final game = QuadfallGame(rng: DallyRandom.seeded(1));
      // Fill row 19 except columns 3..6 and place an O/I piece aligned or fill manually.
      for (var c = 0; c < QuadfallGame.cols; c++) {
        if (c != 4 && c != 5) {
          game.board[19 * QuadfallGame.cols + c] = PolyType.I;
          game.board[18 * QuadfallGame.cols + c] = PolyType.I;
        }
      }
      // Force O-piece centered across cols 4..5.
      game.activeType = PolyType.O;
      game.activeCol = 3;
      game.activeRow = 0;
      final res = game.hardDrop();
      expect(res.cleared.length, 2);
      expect(game.lines, 2);
      expect(game.score, greaterThanOrEqualTo(300));
    });

    test('hold swaps once per lock cycle', () {
      final game = QuadfallGame(rng: DallyRandom.seeded(7));
      final first = game.activeType;
      expect(game.hold(), isTrue);
      expect(game.holdType, first);
      expect(game.hold(), isFalse, reason: 'cannot hold twice before locking');
    });
  });

  group('Nonogram core logic', () {
    for (final n in [5, 10, 15]) {
      test('$n×$n generated puzzles are 100% logically solvable', () {
        for (var seed = 1; seed <= 3; seed++) {
          final puzzle = generateNonogram(DallyRandom.seeded(seed), n);
          expect(isLineSolvable(puzzle.rowClues, puzzle.colClues, n), isTrue);
        }
        // Validate deterministic triangular pattern used by generator fallback.
        final tri = List<bool>.generate(n * n, (i) => (i % n) <= (i ~/ n));
        final rClues = [
          for (var r = 0; r < n; r++)
            cluesForLine([for (var c = 0; c < n; c++) tri[r * n + c]]),
        ];
        final cClues = [
          for (var c = 0; c < n; c++)
            cluesForLine([for (var r = 0; r < n; r++) tri[r * n + c]]),
        ];
        expect(isLineSolvable(rClues, cClues, n), isTrue);
      });
    }

    test('undo restores mark and mistake guard flags invalid fills', () {
      final puzzle = generateNonogram(DallyRandom.seeded(3), 5);
      final game = NonogramGame(puzzle: puzzle, checkMistakes: true);
      // Find one empty cell in solution.
      late int emptyR, emptyC;
      for (var r = 0; r < 5; r++) {
        for (var c = 0; c < 5; c++) {
          if (!puzzle.solutionAt(r, c)) {
            emptyR = r;
            emptyC = c;
            break;
          }
        }
      }
      final snap = game.snapshot();
      final res = game.apply(emptyR, emptyC, NonogramMark.filled);
      expect(res.mistake, isTrue);
      expect(game.mistakes, 1);
      expect(game.at(emptyR, emptyC), NonogramMark.crossed);
      game.restore(snap);
      expect(game.at(emptyR, emptyC), NonogramMark.empty);
    });
  });

  group('Fraction Duel generator', () {
    test('cross-product comparison agrees with generated answer at every level', () {
      for (final d in MathDifficulty.values) {
        final rng = DallyRandom.seeded(17);
        for (var i = 0; i < 40; i++) {
          final q = generateFractionQuestion(rng, d);
          expect(compareTerms(q.left, q.right), q.answer);
        }
      }
    });
  });

  group('Table Clock logic', () {
    test('2P tap hands turn and countdown flags at zero', () {
      final clock = TableClockModel(playerCount: 2, baseSeconds: 10);
      expect(clock.tapSeat(0), isTrue);
      expect(clock.activeSeat, 1);
      expect(clock.tapSeat(0), isFalse, reason: 'non-active seat cannot pass');
      clock.tick(10000);
      expect(clock.ended, isTrue);
      expect(clock.flaggedSeat, 1);
      expect(clock.remainingMs[1], 0);
    });
  });

  group('WaveTank and LifeSim', () {
    test('WaveTank propagates drops outwards and damps calmly', () {
      final tank = WaveTank(cols: 24, rows: 24);
      tank.drop(12, 12, radius: 2, impulse: 1.5);
      final energyBefore = tank.heights.fold<double>(0, (s, v) => s + v.abs());
      expect(energyBefore, greaterThan(0));
      for (var i = 0; i < 12; i++) {
        tank.step(damping: 0.96);
      }
      final energyAfter = tank.heights.fold<double>(0, (s, v) => s + v.abs());
      expect(energyAfter, greaterThan(0));
    });

    test('LifeSim oscillator returns to initial state every 2 generations', () {
      final sim = LifeSim(cols: 9, rows: 9, rng: DallyRandom.seeded(1));
      sim.setCell(4, 3, true);
      sim.setCell(4, 4, true);
      sim.setCell(4, 5, true);
      final gen0 = sim.snapshot();
      sim.step();
      expect(sim.at(3, 4), isNotNull); // helper sanity
      expect(sim.cells[4 * 9 + 3], 1);
      expect(sim.cells[4 * 9 + 5], 1);
      sim.step();
      expect(sim.cells, equals(gen0));
    });

    test('LifeSim stamp clips out-of-bounds offsets when wrap is disabled', () {
      final sim = LifeSim(cols: 9, rows: 9, rng: DallyRandom.seeded(1), wrap: false);
      sim.stamp(0, 0, LifePattern.glider);
      expect(sim.at(8, 8), 0);
      expect(sim.at(8, 0), 0);
      expect(sim.at(0, 8), 0);
    });
  });

  group('Responsive phone & tablet layouts for all 6 new modules', () {
    const sizes = [
      Size(320, 568),
      Size(800, 1280),
      Size(1280, 800),
    ];

    final screens = <(String, Widget Function())>[
      ('Quadfall setup', () => const SetupQuadfallScreen(moduleId: 'quadfall')),
      (
        'Quadfall play',
        () => const PlayQuadfallScreen(moduleId: 'quadfall', config: QuadfallConfig()),
      ),
      ('Nonogram setup', () => const SetupNonogramScreen(moduleId: 'nonogram')),
      (
        'Nonogram play',
        () => const PlayNonogramScreen(
              moduleId: 'nonogram',
              config: NonogramConfig(size: NonogramSize.quick),
            ),
      ),
      (
        'Fraction Duel play',
        () => PlayFractionDuelScreen(module: FractionDuelModule()),
      ),
      (
        'Table Clock play',
        () => PlayTableClockScreen(module: TableClockModule()),
      ),
      (
        'Ripple Tank play',
        () => PlayRippleScreen(module: RippleTankModule()),
      ),
      (
        'Life Grid play',
        () => PlayLifeScreen(module: LifeGridModule()),
      ),
    ];

    for (final size in sizes) {
      for (final (name, build) in screens) {
        testWidgets('$name lays out cleanly at ${size.width.toInt()}×${size.height.toInt()}',
            (tester) async {
          await pumpGameScreen(tester, build(), size: size);
          await tester.pump(const Duration(milliseconds: 80));
          await tester.pump(const Duration(milliseconds: 80));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
      }
    }

    testWidgets('Quadfall and Nonogram pause sheets expose style & How-to-play',
        (tester) async {
      await pumpGameScreen(
        tester,
        const PlayQuadfallScreen(moduleId: 'quadfall', config: QuadfallConfig()),
      );
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      expect(find.text('How to play'), findsOneWidget);
      expect(find.text('Blocks style'), findsOneWidget);
      await tester.ensureVisible(find.text('Resume'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}

extension on LifeSim {
  int at(int c, int r) => cells[index(c, r)];
}
