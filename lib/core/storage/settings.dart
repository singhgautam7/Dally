import 'package:freezed_annotation/freezed_annotation.dart';

import '../motion/motion_level.dart';

part 'settings.freezed.dart';
part 'settings.g.dart';

/// How real-time / grid games like Snake are steered.
enum OnScreenControls { swipeOnly, dpad }

/// Where the D-pad sits when [OnScreenControls.dpad] is active.
enum DpadPosition { left, centre, right }

/// User-selected theme mode axis: Light, Dark, or follow the OS setting.
enum DallyThemeMode { light, dark, system }

/// Surface colour character across every palette.
enum PaletteStyle { expressive, classic }

/// Global, non-game preferences, persisted as a single JSON blob.
@freezed
abstract class Settings with _$Settings {
  const factory Settings({
    @Default(4) int schemaVersion,

    /// Legacy key written alongside [presetId] for downgrade survivability.
    @Default('blush') String paletteId,

    /// `'light'`, `'dark'`, or `'system'`.
    @Default('light') String themeMode,

    /// Accent colour identity (`kDallyAccents` id).
    @Default('blush') String accentId,

    /// True black neutral surface ramp in dark mode.
    @Default(false) bool amoled,

    /// Optional named preset id when selected from a preset card (null = custom).
    String? presetId,

    /// Expressive (tinted container surfaces) vs Classic (pure neutral ramp).
    @Default(PaletteStyle.expressive) PaletteStyle paletteStyle,

    @Default(false) bool highContrastText,
    @Default(true) bool hapticsEnabled,
    @Default(false) bool soundEnabled,
    @Default(OnScreenControls.dpad) OnScreenControls onScreenControls,
    @Default(DpadPosition.centre) DpadPosition dpadPosition,
    @Default(400) int longPressMs,
    @Default(true) bool ludoDieFollowsTurn,

    /// Three-level motion preference: Auto (RAM-based), Expressive, Subtle, Off.
    @Default(MotionPreference.auto) MotionPreference motionPreference,

    /// One-off Android device RAM classification cached in settings.
    @Default(DeviceClass.unknown) DeviceClass deviceClass,

    /// When top bars shrink into a floating header pill.
    @Default(FloatingHeaderMode.always) FloatingHeaderMode floatingHeaderMode,

    @Default(<String, String>{}) Map<String, String> styleChoices,
  }) = _Settings;

  factory Settings.fromJson(Map<String, dynamic> json) =>
      _$SettingsFromJson(json);

  static const Settings defaults = Settings();
}
