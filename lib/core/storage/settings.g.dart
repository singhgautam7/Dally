// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Settings _$SettingsFromJson(Map<String, dynamic> json) => _Settings(
  schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 4,
  paletteId: json['paletteId'] as String? ?? 'blush',
  themeMode: json['themeMode'] as String? ?? 'light',
  accentId: json['accentId'] as String? ?? 'blush',
  amoled: json['amoled'] as bool? ?? false,
  presetId: json['presetId'] as String?,
  paletteStyle:
      $enumDecodeNullable(_$PaletteStyleEnumMap, json['paletteStyle']) ??
      PaletteStyle.expressive,
  highContrastText: json['highContrastText'] as bool? ?? false,
  hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
  soundEnabled: json['soundEnabled'] as bool? ?? false,
  onScreenControls:
      $enumDecodeNullable(
        _$OnScreenControlsEnumMap,
        json['onScreenControls'],
      ) ??
      OnScreenControls.dpad,
  dpadPosition:
      $enumDecodeNullable(_$DpadPositionEnumMap, json['dpadPosition']) ??
      DpadPosition.centre,
  longPressMs: (json['longPressMs'] as num?)?.toInt() ?? 400,
  ludoDieFollowsTurn: json['ludoDieFollowsTurn'] as bool? ?? true,
  motionPreference:
      $enumDecodeNullable(
        _$MotionPreferenceEnumMap,
        json['motionPreference'],
      ) ??
      MotionPreference.auto,
  deviceClass:
      $enumDecodeNullable(_$DeviceClassEnumMap, json['deviceClass']) ??
      DeviceClass.unknown,
  floatingHeaderMode:
      $enumDecodeNullable(
        _$FloatingHeaderModeEnumMap,
        json['floatingHeaderMode'],
      ) ??
      FloatingHeaderMode.always,
  styleChoices:
      (json['styleChoices'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const <String, String>{},
);

Map<String, dynamic> _$SettingsToJson(_Settings instance) => <String, dynamic>{
  'schemaVersion': instance.schemaVersion,
  'paletteId': instance.paletteId,
  'themeMode': instance.themeMode,
  'accentId': instance.accentId,
  'amoled': instance.amoled,
  'presetId': instance.presetId,
  'paletteStyle': _$PaletteStyleEnumMap[instance.paletteStyle]!,
  'highContrastText': instance.highContrastText,
  'hapticsEnabled': instance.hapticsEnabled,
  'soundEnabled': instance.soundEnabled,
  'onScreenControls': _$OnScreenControlsEnumMap[instance.onScreenControls]!,
  'dpadPosition': _$DpadPositionEnumMap[instance.dpadPosition]!,
  'longPressMs': instance.longPressMs,
  'ludoDieFollowsTurn': instance.ludoDieFollowsTurn,
  'motionPreference': _$MotionPreferenceEnumMap[instance.motionPreference]!,
  'deviceClass': _$DeviceClassEnumMap[instance.deviceClass]!,
  'floatingHeaderMode':
      _$FloatingHeaderModeEnumMap[instance.floatingHeaderMode]!,
  'styleChoices': instance.styleChoices,
};

const _$PaletteStyleEnumMap = {
  PaletteStyle.expressive: 'expressive',
  PaletteStyle.classic: 'classic',
};

const _$OnScreenControlsEnumMap = {
  OnScreenControls.swipeOnly: 'swipeOnly',
  OnScreenControls.dpad: 'dpad',
};

const _$DpadPositionEnumMap = {
  DpadPosition.left: 'left',
  DpadPosition.centre: 'centre',
  DpadPosition.right: 'right',
};

const _$MotionPreferenceEnumMap = {
  MotionPreference.auto: 'auto',
  MotionPreference.expressive: 'expressive',
  MotionPreference.subtle: 'subtle',
  MotionPreference.off: 'off',
};

const _$DeviceClassEnumMap = {
  DeviceClass.unknown: 'unknown',
  DeviceClass.normal: 'normal',
  DeviceClass.low: 'low',
};

const _$FloatingHeaderModeEnumMap = {
  FloatingHeaderMode.always: 'always',
  FloatingHeaderMode.scrollUp: 'scrollUp',
  FloatingHeaderMode.scrollStop: 'scrollStop',
  FloatingHeaderMode.off: 'off',
};
