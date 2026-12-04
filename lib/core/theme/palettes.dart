import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import '../storage/settings.dart';
import 'accents.dart';
import 'materials.dart';
import 'palette.dart';

const List<Color> _inkNumbers = [
  Color(0xFF6EA8FE),
  Color(0xFF38BDF8),
  Color(0xFF4ADE80),
  Color(0xFFA3B3C7),
  Color(0xFFFBBF6E),
  Color(0xFFF59148),
  Color(0xFFF87171),
  Color(0xFFFB4E7E),
];

const List<Color> _paperNumbers = [
  Color(0xFF2563EB),
  Color(0xFF0E7490),
  Color(0xFF16A34A),
  Color(0xFF5B6472),
  Color(0xFFB45309),
  Color(0xFFC2410C),
  Color(0xFFDC2626),
  Color(0xFFA21055),
];

/// Named preset theme (18 curated presets combining original Dally looks and
/// Kuber/Mull theme families, all unlocked with zero paywall badges).
class ThemePreset {
  const ThemePreset({
    required this.id,
    required this.name,
    required this.mode,
    required this.accentId,
    required this.amoled,
    this.tint = NeutralTint.canonical,
    this.isPremium = false,
  });

  final String id;
  final String name;
  final DallyMode mode;
  final String accentId;
  final bool amoled;
  final NeutralTint tint;
  final bool isPremium;

  bool matches(DallyMode m, String accent, bool a) =>
      mode == m && accentId == accent && amoled == a;
}

class DallyPalettes {
  DallyPalettes._();

  /// Curated theme presets across Dark, Light, and Pure black (AMOLED).
  static const List<ThemePreset> presets = [
    // Original 8 shipped themes (unlocked, zero PRO badge)
    ThemePreset(id: 'ink', name: 'Ink', mode: DallyMode.dark, accentId: 'azure', amoled: false),
    ThemePreset(
      id: 'ember',
      name: 'Ember',
      mode: DallyMode.dark,
      accentId: 'ember',
      amoled: false,
      tint: NeutralTint.warm,
    ),
    ThemePreset(id: 'tide', name: 'Tide', mode: DallyMode.dark, accentId: 'tide', amoled: false),
    ThemePreset(id: 'paper', name: 'Paper', mode: DallyMode.light, accentId: 'azure', amoled: false),
    ThemePreset(
      id: 'meadow',
      name: 'Meadow',
      mode: DallyMode.light,
      accentId: 'meadow',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'blush',
      name: 'Blush',
      mode: DallyMode.light,
      accentId: 'blush',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(id: 'void', name: 'Void', mode: DallyMode.dark, accentId: 'azure', amoled: true),
    ThemePreset(id: 'neon', name: 'Neon', mode: DallyMode.dark, accentId: 'neon', amoled: true),
    // Expanded Kuber & Mull families
    ThemePreset(
      id: 'cobalt',
      name: 'Cobalt',
      mode: DallyMode.light,
      accentId: 'cobalt',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'sakura',
      name: 'Sakura',
      mode: DallyMode.light,
      accentId: 'sakura',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'sage',
      name: 'Sage',
      mode: DallyMode.light,
      accentId: 'sage',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'mocha',
      name: 'Mocha',
      mode: DallyMode.light,
      accentId: 'mocha',
      amoled: false,
      tint: NeutralTint.warm,
    ),
    ThemePreset(
      id: 'cyan_paper',
      name: 'Lagoon',
      mode: DallyMode.light,
      accentId: 'cyan',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'indigo',
      name: 'Indigo',
      mode: DallyMode.dark,
      accentId: 'indigo',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'emerald',
      name: 'Emerald',
      mode: DallyMode.dark,
      accentId: 'emerald',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'rose',
      name: 'Rose',
      mode: DallyMode.dark,
      accentId: 'rose',
      amoled: false,
      tint: NeutralTint.towardAccent,
    ),
    ThemePreset(
      id: 'graphite',
      name: 'Graphite',
      mode: DallyMode.dark,
      accentId: 'slate',
      amoled: false,
      tint: NeutralTint.canonical,
    ),
    ThemePreset(
      id: 'obsidian',
      name: 'Obsidian',
      mode: DallyMode.dark,
      accentId: 'cobalt',
      amoled: true,
    ),
    ThemePreset(
      id: 'crimson_void',
      name: 'Crimson',
      mode: DallyMode.dark,
      accentId: 'crimson',
      amoled: true,
    ),
    ThemePreset(
      id: 'amber_void',
      name: 'Amber',
      mode: DallyMode.dark,
      accentId: 'amber',
      amoled: true,
      tint: NeutralTint.warm,
    ),
  ];

  static List<ThemePreset> get standard =>
      [for (final p in presets) if (!p.amoled) p];

  static List<ThemePreset> get amoledPresets =>
      [for (final p in presets) if (p.amoled) p];

  static const ThemePreset fallback = ThemePreset(
    id: 'ink',
    name: 'Ink',
    mode: DallyMode.dark,
    accentId: 'azure',
    amoled: false,
  );

  static ThemePreset? presetById(String? id) {
    for (final p in presets) {
      if (p.id == id) return p;
    }
    return null;
  }

  static ThemePreset? presetFor(DallyMode mode, String accentId, bool amoled) {
    for (final p in presets) {
      if (p.matches(mode, accentId, amoled)) return p;
    }
    return null;
  }

  static Palette palette({
    required DallyMode mode,
    required String accentId,
    required bool amoled,
    bool highContrastText = false,
    PaletteStyle style = PaletteStyle.classic,
    String? presetId,
  }) {
    final chosen = presetId == null ? null : presetById(presetId);
    final preset = (chosen != null && chosen.accentId == accentId)
        ? chosen
        : presetFor(mode, accentId, amoled);
    return build(
      mode: mode,
      accentId: accentId,
      amoled: amoled,
      tint: preset?.tint ?? NeutralTint.canonical,
      id: preset?.id ?? 'custom',
      name: preset?.name ?? 'Custom',
      highContrastText: highContrastText,
      style: style,
    );
  }

  static Palette ofPreset(
    ThemePreset p, {
    bool highContrastText = false,
    PaletteStyle style = PaletteStyle.classic,
  }) =>
      build(
        mode: p.mode,
        accentId: p.accentId,
        amoled: p.amoled,
        tint: p.tint,
        id: p.id,
        name: p.name,
        highContrastText: highContrastText,
        style: style,
      );

  static Palette build({
    required DallyMode mode,
    required String accentId,
    required bool amoled,
    NeutralTint tint = NeutralTint.canonical,
    String id = 'custom',
    String name = 'Custom',
    bool highContrastText = false,
    PaletteStyle style = PaletteStyle.classic,
  }) {
    final black = mode == DallyMode.dark && amoled;
    final ramp = rampFor(mode, black);
    final accentIdentity = accentById(accentId);
    final accent = accentIdentity.resolve(mode);

    final effectiveTint = style == PaletteStyle.classic && tint == NeutralTint.towardAccent
        ? NeutralTint.canonical
        : tint;
    final hue = switch (effectiveTint) {
      NeutralTint.canonical => null,
      NeutralTint.warm => 32.0,
      NeutralTint.towardAccent => HSVColor.fromColor(accent).hue,
    };
    final boost = effectiveTint == NeutralTint.towardAccent ? 1.6 : 1.0;
    Color n(Color c) => hue == null ? c : tintNeutral(c, hue, boost);

    final baseBg = n(ramp.bg);
    var surface = n(ramp.surface);
    var surfaceAlt = n(ramp.surfaceAlt);
    var border = n(ramp.border);

    if (style == PaletteStyle.expressive) {
      final sTint = black ? 0.03 : 0.045;
      final aTint = black ? 0.06 : 0.085;
      surface = Color.lerp(surface, accent, sTint)!;
      surfaceAlt = Color.lerp(surfaceAlt, accent, aTint)!;
      border = Color.lerp(border, accent, 0.14)!;
    }

    final textFaint = highContrastText
        ? (mode == DallyMode.light ? kLightFaintHC : kDarkFaintHC)
        : ramp.textFaint;
    final textMuted = highContrastText
        ? (mode == DallyMode.light ? kLightMutedHC : kDarkMutedHC)
        : ramp.textMuted;

    return Palette(
      id: id,
      name: name,
      mode: mode,
      accentId: accentIdentity.id,
      isAmoled: black,
      isPremium: false,
      bg: baseBg,
      surface: surface,
      surfaceAlt: surfaceAlt,
      border: border,
      textPrimary: n(ramp.textPrimary),
      textMuted: n(textMuted),
      textFaint: n(textFaint),
      accent: accent,
      success: mode == DallyMode.light ? kLightSuccess : kDarkSuccess,
      danger: mode == DallyMode.light ? kLightDanger : kDarkDanger,
      onAccent: bestForegroundOn(accent, ink: kLightRamp.textPrimary),
      minesweeperNumbers: mode == DallyMode.light ? _paperNumbers : _inkNumbers,
      materials:
          (mode == DallyMode.light ? kLightMaterials : kDarkMaterials).nudgedToward(hue),
      scaleMid: ramp.scaleMid,
      scalePeak: ramp.scalePeak,
    );
  }

  static List<Palette> get all => [for (final p in presets) ofPreset(p)];

  static Palette byId(String? id) => ofPreset(presetById(id) ?? fallback);
}
