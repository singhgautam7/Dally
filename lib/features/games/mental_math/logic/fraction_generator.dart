import '../../../../core/util/dally_random.dart';
import '../math_difficulty.dart';

enum FractionRel {
  less('<'),
  equal('='),
  greater('>');

  const FractionRel(this.symbol);
  final String symbol;
}

class FractionTerm {
  const FractionTerm.fraction(this.numerator, this.denominator) : percent = null;
  const FractionTerm.percent(int p)
      : numerator = p,
        denominator = 100,
        percent = p;

  final int numerator;
  final int denominator;
  final int? percent;

  bool get isPercent => percent != null;
  double get value => numerator / denominator;
  String get inlineLabel => isPercent ? '$percent%' : '$numerator/$denominator';
}

class FractionQuestion {
  const FractionQuestion({
    required this.left,
    required this.right,
    required this.answer,
  });

  final FractionTerm left;
  final FractionTerm right;
  final FractionRel answer;

  String get prompt => '${left.inlineLabel}  ?  ${right.inlineLabel}';
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

/// Compares two [FractionTerm]s cleanly by exact integer cross-multiplication.
FractionRel compareTerms(FractionTerm a, FractionTerm b) {
  final lhs = a.numerator * b.denominator;
  final rhs = b.numerator * a.denominator;
  if (lhs < rhs) return FractionRel.less;
  if (lhs > rhs) return FractionRel.greater;
  return FractionRel.equal;
}

FractionQuestion generateFractionQuestion(DallyRandom rng, MathDifficulty difficulty) {
  for (var attempt = 0; attempt < 24; attempt++) {
    final FractionTerm left;
    final FractionTerm right;

    switch (difficulty) {
      case MathDifficulty.easy:
        final d1 = rng.range(2, 8);
        final d2 = rng.range(2, 8);
        final n1 = rng.range(1, d1 - 1);
        final n2 = rng.range(1, d2 - 1);
        left = FractionTerm.fraction(n1, d1);
        right = FractionTerm.fraction(n2, d2);

      case MathDifficulty.normal:
        final d1 = rng.range(3, 14);
        final d2 = rng.range(3, 14);
        if (d1 == d2 && rng.chance(0.5)) continue;
        final n1 = rng.range(1, d1 - 1);
        final target = (n1 * d2 / d1).round().clamp(1, d2 - 1);
        final jitter = rng.range(-1, 1);
        final n2 = (target + jitter).clamp(1, d2 - 1);
        left = FractionTerm.fraction(n1, d1);
        right = FractionTerm.fraction(n2, d2);

      case MathDifficulty.hard:
        final d1 = rng.range(4, 18);
        final n1 = rng.range(1, d1 - 1);
        left = FractionTerm.fraction(n1, d1);
        if (rng.chance(0.45)) {
          final pct = (((n1 / d1) * 100).round() + rng.range(-6, 6)).clamp(5, 95);
          right = FractionTerm.percent(pct);
        } else {
          final d2 = rng.range(4, 18);
          if (d1 == d2) continue;
          final target = (n1 * d2 / d1).round().clamp(1, d2 - 1);
          final n2 = (target + rng.range(-1, 1)).clamp(1, d2 - 1);
          right = FractionTerm.fraction(n2, d2);
        }
    }

    // Keep reduced form clean on Easy so 2/4 only contrasts intentionally.
    if (difficulty == MathDifficulty.easy &&
        !left.isPercent &&
        _gcd(left.numerator, left.denominator) > 1 &&
        rng.chance(0.7)) {
      continue;
    }

    final rel = compareTerms(left, right);
    // Avoid too many exact equals; target roughly ~15% equals.
    if (rel == FractionRel.equal && rng.chance(0.5)) continue;

    return rng.nextBool()
        ? FractionQuestion(left: left, right: right, answer: rel)
        : FractionQuestion(
            left: right,
            right: left,
            answer: switch (rel) {
              FractionRel.less => FractionRel.greater,
              FractionRel.greater => FractionRel.less,
              FractionRel.equal => FractionRel.equal,
            },
          );
  }
  return const FractionQuestion(
    left: FractionTerm.fraction(3, 5),
    right: FractionTerm.fraction(5, 8),
    answer: FractionRel.less,
  );
}
