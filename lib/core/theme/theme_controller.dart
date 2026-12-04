import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_providers.dart';
import '../motion/haptics.dart';
import '../motion/motion_level.dart';
import '../storage/settings.dart';
import 'accents.dart';
import 'palette.dart';
import 'palettes.dart';

/// Tracks OS platform brightness so `'system'` theme mode stays live whenever
/// the device dark-mode switch changes.
class SystemBrightnessNotifier extends Notifier<Brightness> {
  @override
  Brightness build() =>
      PlatformDispatcher.instance.platformBrightness;

  void set(Brightness brightness) {
    if (state != brightness) state = brightness;
  }
}

final systemBrightnessProvider =
    NotifierProvider<SystemBrightnessNotifier, Brightness>(
  SystemBrightnessNotifier.new,
);

DallyThemeMode themeModePrefFromId(String? id) => switch (id) {
      'dark' => DallyThemeMode.dark,
      'system' => DallyThemeMode.system,
      _ => DallyThemeMode.light,
    };

String themeModePrefId(DallyThemeMode mode) => switch (mode) {
      DallyThemeMode.light => 'light',
      DallyThemeMode.dark => 'dark',
      DallyThemeMode.system => 'system',
    };

/// Holds [Settings] in memory and flushes updates through `SettingsRepository`.
final settingsControllerProvider =
    NotifierProvider<SettingsController, Settings>(SettingsController.new);

class SettingsController extends Notifier<Settings> {
  @override
  Settings build() {
    final loaded = ref.watch(settingsRepositoryProvider).load();
    DallyHaptics.enabled = loaded.hapticsEnabled;
    return loaded;
  }

  Future<void> _persist(Settings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }

  Future<void> selectPreset(
    ThemePreset preset, {
    bool preserveMode = false,
  }) =>
      _persist(state.copyWith(
        paletteId: preset.id,
        presetId: preset.id,
        themeMode: preserveMode ? state.themeMode : preset.mode.id,
        accentId: preset.accentId,
        amoled: preserveMode ? state.amoled : preset.amoled,
      ));

  Future<void> selectPalette(String paletteId) =>
      selectPreset(DallyPalettes.presetById(paletteId) ?? DallyPalettes.fallback);

  String? _activePresetId() {
    if (state.presetId != null) return state.presetId;
    final pref = themeModePrefFromId(state.themeMode);
    final resolved = switch (pref) {
      DallyThemeMode.light => DallyMode.light,
      DallyThemeMode.dark => DallyMode.dark,
      DallyThemeMode.system =>
        ref.read(systemBrightnessProvider) == Brightness.dark
            ? DallyMode.dark
            : DallyMode.light,
    };
    return DallyPalettes.presetFor(
      resolved,
      state.accentId,
      resolved == DallyMode.dark && state.amoled,
    )?.id;
  }

  Future<void> setThemeMode(DallyMode mode) =>
      _persist(state.copyWith(themeMode: mode.id, presetId: _activePresetId()));

  Future<void> setThemeModePreference(DallyThemeMode mode) =>
      _persist(state.copyWith(
        themeMode: themeModePrefId(mode),
        presetId: _activePresetId(),
      ));

  Future<void> setPaletteStyle(PaletteStyle style) =>
      _persist(state.copyWith(paletteStyle: style));

  Future<void> setAccent(String accentId) =>
      _persist(state.copyWith(accentId: accentId, presetId: null));

  Future<void> setAmoled(bool value) {
    final exactDark = DallyPalettes.presetFor(DallyMode.dark, state.accentId, value);
    final chosen = state.presetId == null ? null : DallyPalettes.presetById(state.presetId);
    final nextPresetId = exactDark != null
        ? exactDark.id
        : (chosen != null && chosen.accentId == state.accentId ? chosen.id : null);
    return _persist(state.copyWith(amoled: value, presetId: nextPresetId));
  }

  Future<void> setHighContrastText(bool value) =>
      _persist(state.copyWith(highContrastText: value));

  Future<void> setHaptics(bool value) {
    DallyHaptics.enabled = value;
    return _persist(state.copyWith(hapticsEnabled: value));
  }

  Future<void> setSound(bool value) =>
      _persist(state.copyWith(soundEnabled: value));

  Future<void> setOnScreenControls(OnScreenControls value) =>
      _persist(state.copyWith(onScreenControls: value));

  Future<void> setDpadPosition(DpadPosition value) =>
      _persist(state.copyWith(dpadPosition: value));

  Future<void> setLudoDieFollowsTurn(bool value) =>
      _persist(state.copyWith(ludoDieFollowsTurn: value));

  Future<void> setLongPressMs(int value) =>
      _persist(state.copyWith(longPressMs: value.clamp(200, 1000)));

  Future<void> setMotionPreference(MotionPreference value) =>
      _persist(state.copyWith(motionPreference: value));

  Future<void> setFloatingHeaderMode(FloatingHeaderMode value) =>
      _persist(state.copyWith(floatingHeaderMode: value));

  Future<void> checkDeviceClass(
    Future<(int, bool)?> Function() probe,
  ) async {
    if (state.deviceClass != DeviceClass.unknown) return;
    try {
      final result = await probe();
      final nextClass = result == null
          ? DeviceClass.normal
          : classifyDevice(ramMb: result.$1, lowRamFlag: result.$2);
      await _persist(state.copyWith(deviceClass: nextClass));
    } catch (e) {
      debugPrint('Dally: device RAM probe skipped: $e');
    }
  }

  Future<void> setStyleChoice(String gameId, String styleId) {
    final next = Map<String, String>.from(state.styleChoices)
      ..[gameId] = styleId;
    return _persist(state.copyWith(styleChoices: next));
  }
}

final motionLevelProvider = Provider<MotionLevel>((ref) {
  return ref.watch(
    settingsControllerProvider.select(
      (s) => resolveMotionLevel(s.deviceClass, pref: s.motionPreference),
    ),
  );
});

final floatingHeaderModeProvider = Provider<FloatingHeaderMode>(
  (ref) => ref.watch(
    settingsControllerProvider.select((s) => s.floatingHeaderMode),
  ),
);

/// Resolved active theme axes, combining user choices + OS brightness when
/// `modePref == DallyThemeMode.system`.
class ThemeTriple {
  const ThemeTriple(
    this.mode,
    this.accentId,
    this.amoled, {
    this.modePreference = DallyThemeMode.light,
    this.paletteStyle = PaletteStyle.expressive,
    this.highContrastText = false,
    this.selectedPresetId,
  });

  final DallyMode mode;
  final DallyThemeMode modePreference;
  final String accentId;
  final bool amoled;
  final PaletteStyle paletteStyle;
  final bool highContrastText;
  final String? selectedPresetId;

  bool get amoledActive => mode == DallyMode.dark && amoled;

  ThemePreset? get preset {
    if (selectedPresetId != null) {
      final chosen = DallyPalettes.presetById(selectedPresetId);
      if (chosen != null && chosen.accentId == accentId) return chosen;
    }
    return DallyPalettes.presetFor(mode, accentId, amoledActive);
  }

  @override
  bool operator ==(Object other) =>
      other is ThemeTriple &&
      other.mode == mode &&
      other.modePreference == modePreference &&
      other.accentId == accentId &&
      other.amoled == amoled &&
      other.paletteStyle == paletteStyle &&
      other.highContrastText == highContrastText &&
      other.selectedPresetId == selectedPresetId;

  @override
  int get hashCode => Object.hash(
        mode,
        modePreference,
        accentId,
        amoled,
        paletteStyle,
        highContrastText,
        selectedPresetId,
      );
}

final themeTripleProvider = Provider<ThemeTriple>((ref) {
  final brightness = ref.watch(systemBrightnessProvider);
  final s = ref.watch(
    settingsControllerProvider.select(
      (s) => (
        s.themeMode,
        s.accentId,
        s.amoled,
        s.paletteStyle,
        s.highContrastText,
        s.presetId,
      ),
    ),
  );
  final pref = themeModePrefFromId(s.$1);
  final resolved = switch (pref) {
    DallyThemeMode.light => DallyMode.light,
    DallyThemeMode.dark => DallyMode.dark,
    DallyThemeMode.system =>
      brightness == Brightness.dark ? DallyMode.dark : DallyMode.light,
  };
  return ThemeTriple(
    resolved,
    s.$2,
    s.$3,
    modePreference: pref,
    paletteStyle: s.$4,
    highContrastText: s.$5,
    selectedPresetId: s.$6,
  );
});

final paletteProvider = Provider<Palette>((ref) {
  final t = ref.watch(themeTripleProvider);
  return DallyPalettes.palette(
    mode: t.mode,
    accentId: t.accentId,
    amoled: t.amoled,
    highContrastText: t.highContrastText,
    style: t.paletteStyle,
    presetId: t.selectedPresetId,
  );
});
