import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

/// Resolved brightness polarity for theme rendering.
enum DallyMode {
  light('light', 'Light'),
  dark('dark', 'Dark');

  const DallyMode(this.id, this.label);

  final String id;
  final String label;
}

DallyMode modeFromId(String? id) =>
    id == DallyMode.dark.id ? DallyMode.dark : DallyMode.light;

/// One accent identity across Light and Dark modes. Every value is checked by
/// `test/theme/contrast_matrix_test.dart` against all three neutral ramps.
class DallyAccent {
  const DallyAccent({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
  });

  final String id;
  final String name;
  final Color light;
  final Color dark;

  Color resolve(DallyMode mode) => mode == DallyMode.light ? light : dark;
}

/// Twenty accent identities (10 original Dally + 10 Kuber/Mull families).
const List<DallyAccent> kDallyAccents = [
  DallyAccent(id: 'azure', name: 'Azure', light: Color(0xFF1D66D6), dark: Color(0xFF6EA8FE)),
  DallyAccent(id: 'ember', name: 'Ember', light: Color(0xFFA85B00), dark: Color(0xFFF5A524)),
  DallyAccent(id: 'tide', name: 'Tide', light: Color(0xFF00706B), dark: Color(0xFF3ECFC4)),
  DallyAccent(id: 'meadow', name: 'Meadow', light: Color(0xFF2F7233), dark: Color(0xFF68C46E)),
  DallyAccent(id: 'blush', name: 'Blush', light: Color(0xFFB93A6E), dark: Color(0xFFF284AF)),
  DallyAccent(id: 'iris', name: 'Iris', light: Color(0xFF6B45CE), dark: Color(0xFFB197FA)),
  DallyAccent(id: 'coral', name: 'Coral', light: Color(0xFFBE3E2E), dark: Color(0xFFFF8A72)),
  DallyAccent(id: 'citron', name: 'Citron', light: Color(0xFF6B7000), dark: Color(0xFFC8D63C)),
  DallyAccent(id: 'slate', name: 'Slate', light: Color(0xFF4A5A73), dark: Color(0xFF9FB4D0)),
  DallyAccent(id: 'neon', name: 'Neon', light: Color(0xFF0F7A2E), dark: Color(0xFF4DFF8F)),
  DallyAccent(id: 'cobalt', name: 'Cobalt', light: Color(0xFF184EA8), dark: Color(0xFF7CA4FF)),
  DallyAccent(id: 'indigo', name: 'Indigo', light: Color(0xFF4B37B8), dark: Color(0xFF9F96FF)),
  DallyAccent(id: 'emerald', name: 'Emerald', light: Color(0xFF0A6B4A), dark: Color(0xFF43D49B)),
  DallyAccent(id: 'sage', name: 'Sage', light: Color(0xFF3E6844), dark: Color(0xFF8EC292)),
  DallyAccent(id: 'rose', name: 'Rose', light: Color(0xFFB82B52), dark: Color(0xFFFF86A6)),
  DallyAccent(id: 'sakura', name: 'Sakura', light: Color(0xFFA23861), dark: Color(0xFFF49EBE)),
  DallyAccent(id: 'mocha', name: 'Mocha', light: Color(0xFF7A4B31), dark: Color(0xFFD99E7B)),
  DallyAccent(id: 'cyan', name: 'Cyan', light: Color(0xFF006B82), dark: Color(0xFF4CCCE6)),
  DallyAccent(id: 'crimson', name: 'Crimson', light: Color(0xFFA8242E), dark: Color(0xFFFF7A82)),
  DallyAccent(id: 'amber', name: 'Amber', light: Color(0xFF965300), dark: Color(0xFFFFB240)),
];

/// First-launch accent: Blush, matching the app icon's rose surface.
const String kDefaultAccentId = 'blush';

DallyAccent accentById(String? id) {
  for (final a in kDallyAccents) {
    if (a.id == id) return a;
  }
  return kDallyAccents.first;
}

class NeutralRamp {
  const NeutralRamp({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.textFaint,
    required this.scaleMid,
    required this.scalePeak,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color textFaint;
  final Color scaleMid;
  final Color scalePeak;
}

/// Light — warm neutral.
const NeutralRamp kLightRamp = NeutralRamp(
  bg: Color(0xFFF7F5F0),
  surface: Color(0xFFFFFFFF),
  surfaceAlt: Color(0xFFF1EFE9),
  border: Color(0xFFDED9CE),
  textPrimary: Color(0xFF1E1B16),
  textMuted: Color(0xFF6B655B),
  textFaint: Color(0xFF948E82),
  scaleMid: Color(0xFF2563EB),
  scalePeak: Color(0xFF16409E),
);

/// Dark — cool neutral.
const NeutralRamp kDarkRamp = NeutralRamp(
  bg: Color(0xFF0E0F12),
  surface: Color(0xFF16181D),
  surfaceAlt: Color(0xFF1C1F26),
  border: Color(0xFF2A2E36),
  textPrimary: Color(0xFFECEDEF),
  textMuted: Color(0xFF9AA0AB),
  textFaint: Color(0xFF6A7079),
  scaleMid: Color(0xFF6EA8FE),
  scalePeak: Color(0xFFB4D4FF),
);

/// Dark + Pure black (AMOLED).
const NeutralRamp kAmoledRamp = NeutralRamp(
  bg: Color(0xFF000000),
  surface: Color(0xFF0A0B0D),
  surfaceAlt: Color(0xFF101216),
  border: Color(0xFF23262D),
  textPrimary: Color(0xFFF2F3F5),
  textMuted: Color(0xFF9AA0AB),
  textFaint: Color(0xFF6A7079),
  scaleMid: Color(0xFF7AA2FF),
  scalePeak: Color(0xFFB4D4FF),
);

NeutralRamp rampFor(DallyMode mode, bool amoled) {
  if (mode == DallyMode.light) return kLightRamp;
  return amoled ? kAmoledRamp : kDarkRamp;
}

enum NeutralTint { canonical, warm, towardAccent }

const Color kLightSuccess = Color(0xFF2A7A46);
const Color kLightDanger = Color(0xFFC0392B);
const Color kDarkSuccess = Color(0xFF4FBE7B);
const Color kDarkDanger = Color(0xFFE5534B);

const Color kLightFaintHC = Color(0xFF8A8478);
const Color kDarkFaintHC = Color(0xFF767C86);
const Color kLightMutedHC = Color(0xFF57524A);
const Color kDarkMutedHC = Color(0xFFB4BAC4);

/// WCAG relative luminance of an opaque colour.
double relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG contrast ratio between two opaque colours (`1.0 .. 21.0`).
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

Color bestForegroundOn(Color fill, {required Color ink}) =>
    contrastRatio(fill, ink) >= contrastRatio(fill, const Color(0xFFFFFFFF))
        ? ink
        : const Color(0xFFFFFFFF);

/// Rotates [c] to [hueDegrees] at constant HSL lightness, scaling saturation.
Color tintNeutral(Color c, double hueDegrees, double saturationScale) {
  final hsl = HSLColor.fromColor(c);
  if (hsl.saturation < 0.002 && saturationScale <= 1) return c;
  final saturation = (hsl.saturation * saturationScale).clamp(0.0, 1.0);
  return hsl.withHue(hueDegrees % 360).withSaturation(saturation).toColor();
}
