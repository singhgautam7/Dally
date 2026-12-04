// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Settings {

 int get schemaVersion;/// Legacy key written alongside [presetId] for downgrade survivability.
 String get paletteId;/// `'light'`, `'dark'`, or `'system'`.
 String get themeMode;/// Accent colour identity (`kDallyAccents` id).
 String get accentId;/// True black neutral surface ramp in dark mode.
 bool get amoled;/// Optional named preset id when selected from a preset card (null = custom).
 String? get presetId;/// Expressive (tinted container surfaces) vs Classic (pure neutral ramp).
 PaletteStyle get paletteStyle; bool get highContrastText; bool get hapticsEnabled; bool get soundEnabled; OnScreenControls get onScreenControls; DpadPosition get dpadPosition; int get longPressMs; bool get ludoDieFollowsTurn;/// Three-level motion preference: Auto (RAM-based), Expressive, Subtle, Off.
 MotionPreference get motionPreference;/// One-off Android device RAM classification cached in settings.
 DeviceClass get deviceClass;/// When top bars shrink into a floating header pill.
 FloatingHeaderMode get floatingHeaderMode; Map<String, String> get styleChoices;
/// Create a copy of Settings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SettingsCopyWith<Settings> get copyWith => _$SettingsCopyWithImpl<Settings>(this as Settings, _$identity);

  /// Serializes this Settings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Settings&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.paletteId, paletteId) || other.paletteId == paletteId)&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.accentId, accentId) || other.accentId == accentId)&&(identical(other.amoled, amoled) || other.amoled == amoled)&&(identical(other.presetId, presetId) || other.presetId == presetId)&&(identical(other.paletteStyle, paletteStyle) || other.paletteStyle == paletteStyle)&&(identical(other.highContrastText, highContrastText) || other.highContrastText == highContrastText)&&(identical(other.hapticsEnabled, hapticsEnabled) || other.hapticsEnabled == hapticsEnabled)&&(identical(other.soundEnabled, soundEnabled) || other.soundEnabled == soundEnabled)&&(identical(other.onScreenControls, onScreenControls) || other.onScreenControls == onScreenControls)&&(identical(other.dpadPosition, dpadPosition) || other.dpadPosition == dpadPosition)&&(identical(other.longPressMs, longPressMs) || other.longPressMs == longPressMs)&&(identical(other.ludoDieFollowsTurn, ludoDieFollowsTurn) || other.ludoDieFollowsTurn == ludoDieFollowsTurn)&&(identical(other.motionPreference, motionPreference) || other.motionPreference == motionPreference)&&(identical(other.deviceClass, deviceClass) || other.deviceClass == deviceClass)&&(identical(other.floatingHeaderMode, floatingHeaderMode) || other.floatingHeaderMode == floatingHeaderMode)&&const DeepCollectionEquality().equals(other.styleChoices, styleChoices));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,schemaVersion,paletteId,themeMode,accentId,amoled,presetId,paletteStyle,highContrastText,hapticsEnabled,soundEnabled,onScreenControls,dpadPosition,longPressMs,ludoDieFollowsTurn,motionPreference,deviceClass,floatingHeaderMode,const DeepCollectionEquality().hash(styleChoices));

@override
String toString() {
  return 'Settings(schemaVersion: $schemaVersion, paletteId: $paletteId, themeMode: $themeMode, accentId: $accentId, amoled: $amoled, presetId: $presetId, paletteStyle: $paletteStyle, highContrastText: $highContrastText, hapticsEnabled: $hapticsEnabled, soundEnabled: $soundEnabled, onScreenControls: $onScreenControls, dpadPosition: $dpadPosition, longPressMs: $longPressMs, ludoDieFollowsTurn: $ludoDieFollowsTurn, motionPreference: $motionPreference, deviceClass: $deviceClass, floatingHeaderMode: $floatingHeaderMode, styleChoices: $styleChoices)';
}


}

/// @nodoc
abstract mixin class $SettingsCopyWith<$Res>  {
  factory $SettingsCopyWith(Settings value, $Res Function(Settings) _then) = _$SettingsCopyWithImpl;
@useResult
$Res call({
 int schemaVersion, String paletteId, String themeMode, String accentId, bool amoled, String? presetId, PaletteStyle paletteStyle, bool highContrastText, bool hapticsEnabled, bool soundEnabled, OnScreenControls onScreenControls, DpadPosition dpadPosition, int longPressMs, bool ludoDieFollowsTurn, MotionPreference motionPreference, DeviceClass deviceClass, FloatingHeaderMode floatingHeaderMode, Map<String, String> styleChoices
});




}
/// @nodoc
class _$SettingsCopyWithImpl<$Res>
    implements $SettingsCopyWith<$Res> {
  _$SettingsCopyWithImpl(this._self, this._then);

  final Settings _self;
  final $Res Function(Settings) _then;

/// Create a copy of Settings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? schemaVersion = null,Object? paletteId = null,Object? themeMode = null,Object? accentId = null,Object? amoled = null,Object? presetId = freezed,Object? paletteStyle = null,Object? highContrastText = null,Object? hapticsEnabled = null,Object? soundEnabled = null,Object? onScreenControls = null,Object? dpadPosition = null,Object? longPressMs = null,Object? ludoDieFollowsTurn = null,Object? motionPreference = null,Object? deviceClass = null,Object? floatingHeaderMode = null,Object? styleChoices = null,}) {
  return _then(_self.copyWith(
schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,paletteId: null == paletteId ? _self.paletteId : paletteId // ignore: cast_nullable_to_non_nullable
as String,themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as String,accentId: null == accentId ? _self.accentId : accentId // ignore: cast_nullable_to_non_nullable
as String,amoled: null == amoled ? _self.amoled : amoled // ignore: cast_nullable_to_non_nullable
as bool,presetId: freezed == presetId ? _self.presetId : presetId // ignore: cast_nullable_to_non_nullable
as String?,paletteStyle: null == paletteStyle ? _self.paletteStyle : paletteStyle // ignore: cast_nullable_to_non_nullable
as PaletteStyle,highContrastText: null == highContrastText ? _self.highContrastText : highContrastText // ignore: cast_nullable_to_non_nullable
as bool,hapticsEnabled: null == hapticsEnabled ? _self.hapticsEnabled : hapticsEnabled // ignore: cast_nullable_to_non_nullable
as bool,soundEnabled: null == soundEnabled ? _self.soundEnabled : soundEnabled // ignore: cast_nullable_to_non_nullable
as bool,onScreenControls: null == onScreenControls ? _self.onScreenControls : onScreenControls // ignore: cast_nullable_to_non_nullable
as OnScreenControls,dpadPosition: null == dpadPosition ? _self.dpadPosition : dpadPosition // ignore: cast_nullable_to_non_nullable
as DpadPosition,longPressMs: null == longPressMs ? _self.longPressMs : longPressMs // ignore: cast_nullable_to_non_nullable
as int,ludoDieFollowsTurn: null == ludoDieFollowsTurn ? _self.ludoDieFollowsTurn : ludoDieFollowsTurn // ignore: cast_nullable_to_non_nullable
as bool,motionPreference: null == motionPreference ? _self.motionPreference : motionPreference // ignore: cast_nullable_to_non_nullable
as MotionPreference,deviceClass: null == deviceClass ? _self.deviceClass : deviceClass // ignore: cast_nullable_to_non_nullable
as DeviceClass,floatingHeaderMode: null == floatingHeaderMode ? _self.floatingHeaderMode : floatingHeaderMode // ignore: cast_nullable_to_non_nullable
as FloatingHeaderMode,styleChoices: null == styleChoices ? _self.styleChoices : styleChoices // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}

}


/// Adds pattern-matching-related methods to [Settings].
extension SettingsPatterns on Settings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Settings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Settings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Settings value)  $default,){
final _that = this;
switch (_that) {
case _Settings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Settings value)?  $default,){
final _that = this;
switch (_that) {
case _Settings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int schemaVersion,  String paletteId,  String themeMode,  String accentId,  bool amoled,  String? presetId,  PaletteStyle paletteStyle,  bool highContrastText,  bool hapticsEnabled,  bool soundEnabled,  OnScreenControls onScreenControls,  DpadPosition dpadPosition,  int longPressMs,  bool ludoDieFollowsTurn,  MotionPreference motionPreference,  DeviceClass deviceClass,  FloatingHeaderMode floatingHeaderMode,  Map<String, String> styleChoices)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Settings() when $default != null:
return $default(_that.schemaVersion,_that.paletteId,_that.themeMode,_that.accentId,_that.amoled,_that.presetId,_that.paletteStyle,_that.highContrastText,_that.hapticsEnabled,_that.soundEnabled,_that.onScreenControls,_that.dpadPosition,_that.longPressMs,_that.ludoDieFollowsTurn,_that.motionPreference,_that.deviceClass,_that.floatingHeaderMode,_that.styleChoices);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int schemaVersion,  String paletteId,  String themeMode,  String accentId,  bool amoled,  String? presetId,  PaletteStyle paletteStyle,  bool highContrastText,  bool hapticsEnabled,  bool soundEnabled,  OnScreenControls onScreenControls,  DpadPosition dpadPosition,  int longPressMs,  bool ludoDieFollowsTurn,  MotionPreference motionPreference,  DeviceClass deviceClass,  FloatingHeaderMode floatingHeaderMode,  Map<String, String> styleChoices)  $default,) {final _that = this;
switch (_that) {
case _Settings():
return $default(_that.schemaVersion,_that.paletteId,_that.themeMode,_that.accentId,_that.amoled,_that.presetId,_that.paletteStyle,_that.highContrastText,_that.hapticsEnabled,_that.soundEnabled,_that.onScreenControls,_that.dpadPosition,_that.longPressMs,_that.ludoDieFollowsTurn,_that.motionPreference,_that.deviceClass,_that.floatingHeaderMode,_that.styleChoices);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int schemaVersion,  String paletteId,  String themeMode,  String accentId,  bool amoled,  String? presetId,  PaletteStyle paletteStyle,  bool highContrastText,  bool hapticsEnabled,  bool soundEnabled,  OnScreenControls onScreenControls,  DpadPosition dpadPosition,  int longPressMs,  bool ludoDieFollowsTurn,  MotionPreference motionPreference,  DeviceClass deviceClass,  FloatingHeaderMode floatingHeaderMode,  Map<String, String> styleChoices)?  $default,) {final _that = this;
switch (_that) {
case _Settings() when $default != null:
return $default(_that.schemaVersion,_that.paletteId,_that.themeMode,_that.accentId,_that.amoled,_that.presetId,_that.paletteStyle,_that.highContrastText,_that.hapticsEnabled,_that.soundEnabled,_that.onScreenControls,_that.dpadPosition,_that.longPressMs,_that.ludoDieFollowsTurn,_that.motionPreference,_that.deviceClass,_that.floatingHeaderMode,_that.styleChoices);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Settings implements Settings {
  const _Settings({this.schemaVersion = 4, this.paletteId = 'blush', this.themeMode = 'light', this.accentId = 'blush', this.amoled = false, this.presetId, this.paletteStyle = PaletteStyle.expressive, this.highContrastText = false, this.hapticsEnabled = true, this.soundEnabled = false, this.onScreenControls = OnScreenControls.dpad, this.dpadPosition = DpadPosition.centre, this.longPressMs = 400, this.ludoDieFollowsTurn = true, this.motionPreference = MotionPreference.auto, this.deviceClass = DeviceClass.unknown, this.floatingHeaderMode = FloatingHeaderMode.always, final  Map<String, String> styleChoices = const <String, String>{}}): _styleChoices = styleChoices;
  factory _Settings.fromJson(Map<String, dynamic> json) => _$SettingsFromJson(json);

@override@JsonKey() final  int schemaVersion;
/// Legacy key written alongside [presetId] for downgrade survivability.
@override@JsonKey() final  String paletteId;
/// `'light'`, `'dark'`, or `'system'`.
@override@JsonKey() final  String themeMode;
/// Accent colour identity (`kDallyAccents` id).
@override@JsonKey() final  String accentId;
/// True black neutral surface ramp in dark mode.
@override@JsonKey() final  bool amoled;
/// Optional named preset id when selected from a preset card (null = custom).
@override final  String? presetId;
/// Expressive (tinted container surfaces) vs Classic (pure neutral ramp).
@override@JsonKey() final  PaletteStyle paletteStyle;
@override@JsonKey() final  bool highContrastText;
@override@JsonKey() final  bool hapticsEnabled;
@override@JsonKey() final  bool soundEnabled;
@override@JsonKey() final  OnScreenControls onScreenControls;
@override@JsonKey() final  DpadPosition dpadPosition;
@override@JsonKey() final  int longPressMs;
@override@JsonKey() final  bool ludoDieFollowsTurn;
/// Three-level motion preference: Auto (RAM-based), Expressive, Subtle, Off.
@override@JsonKey() final  MotionPreference motionPreference;
/// One-off Android device RAM classification cached in settings.
@override@JsonKey() final  DeviceClass deviceClass;
/// When top bars shrink into a floating header pill.
@override@JsonKey() final  FloatingHeaderMode floatingHeaderMode;
 final  Map<String, String> _styleChoices;
@override@JsonKey() Map<String, String> get styleChoices {
  if (_styleChoices is EqualUnmodifiableMapView) return _styleChoices;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_styleChoices);
}


/// Create a copy of Settings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SettingsCopyWith<_Settings> get copyWith => __$SettingsCopyWithImpl<_Settings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SettingsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Settings&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.paletteId, paletteId) || other.paletteId == paletteId)&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.accentId, accentId) || other.accentId == accentId)&&(identical(other.amoled, amoled) || other.amoled == amoled)&&(identical(other.presetId, presetId) || other.presetId == presetId)&&(identical(other.paletteStyle, paletteStyle) || other.paletteStyle == paletteStyle)&&(identical(other.highContrastText, highContrastText) || other.highContrastText == highContrastText)&&(identical(other.hapticsEnabled, hapticsEnabled) || other.hapticsEnabled == hapticsEnabled)&&(identical(other.soundEnabled, soundEnabled) || other.soundEnabled == soundEnabled)&&(identical(other.onScreenControls, onScreenControls) || other.onScreenControls == onScreenControls)&&(identical(other.dpadPosition, dpadPosition) || other.dpadPosition == dpadPosition)&&(identical(other.longPressMs, longPressMs) || other.longPressMs == longPressMs)&&(identical(other.ludoDieFollowsTurn, ludoDieFollowsTurn) || other.ludoDieFollowsTurn == ludoDieFollowsTurn)&&(identical(other.motionPreference, motionPreference) || other.motionPreference == motionPreference)&&(identical(other.deviceClass, deviceClass) || other.deviceClass == deviceClass)&&(identical(other.floatingHeaderMode, floatingHeaderMode) || other.floatingHeaderMode == floatingHeaderMode)&&const DeepCollectionEquality().equals(other._styleChoices, _styleChoices));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,schemaVersion,paletteId,themeMode,accentId,amoled,presetId,paletteStyle,highContrastText,hapticsEnabled,soundEnabled,onScreenControls,dpadPosition,longPressMs,ludoDieFollowsTurn,motionPreference,deviceClass,floatingHeaderMode,const DeepCollectionEquality().hash(_styleChoices));

@override
String toString() {
  return 'Settings(schemaVersion: $schemaVersion, paletteId: $paletteId, themeMode: $themeMode, accentId: $accentId, amoled: $amoled, presetId: $presetId, paletteStyle: $paletteStyle, highContrastText: $highContrastText, hapticsEnabled: $hapticsEnabled, soundEnabled: $soundEnabled, onScreenControls: $onScreenControls, dpadPosition: $dpadPosition, longPressMs: $longPressMs, ludoDieFollowsTurn: $ludoDieFollowsTurn, motionPreference: $motionPreference, deviceClass: $deviceClass, floatingHeaderMode: $floatingHeaderMode, styleChoices: $styleChoices)';
}


}

/// @nodoc
abstract mixin class _$SettingsCopyWith<$Res> implements $SettingsCopyWith<$Res> {
  factory _$SettingsCopyWith(_Settings value, $Res Function(_Settings) _then) = __$SettingsCopyWithImpl;
@override @useResult
$Res call({
 int schemaVersion, String paletteId, String themeMode, String accentId, bool amoled, String? presetId, PaletteStyle paletteStyle, bool highContrastText, bool hapticsEnabled, bool soundEnabled, OnScreenControls onScreenControls, DpadPosition dpadPosition, int longPressMs, bool ludoDieFollowsTurn, MotionPreference motionPreference, DeviceClass deviceClass, FloatingHeaderMode floatingHeaderMode, Map<String, String> styleChoices
});




}
/// @nodoc
class __$SettingsCopyWithImpl<$Res>
    implements _$SettingsCopyWith<$Res> {
  __$SettingsCopyWithImpl(this._self, this._then);

  final _Settings _self;
  final $Res Function(_Settings) _then;

/// Create a copy of Settings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? schemaVersion = null,Object? paletteId = null,Object? themeMode = null,Object? accentId = null,Object? amoled = null,Object? presetId = freezed,Object? paletteStyle = null,Object? highContrastText = null,Object? hapticsEnabled = null,Object? soundEnabled = null,Object? onScreenControls = null,Object? dpadPosition = null,Object? longPressMs = null,Object? ludoDieFollowsTurn = null,Object? motionPreference = null,Object? deviceClass = null,Object? floatingHeaderMode = null,Object? styleChoices = null,}) {
  return _then(_Settings(
schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,paletteId: null == paletteId ? _self.paletteId : paletteId // ignore: cast_nullable_to_non_nullable
as String,themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as String,accentId: null == accentId ? _self.accentId : accentId // ignore: cast_nullable_to_non_nullable
as String,amoled: null == amoled ? _self.amoled : amoled // ignore: cast_nullable_to_non_nullable
as bool,presetId: freezed == presetId ? _self.presetId : presetId // ignore: cast_nullable_to_non_nullable
as String?,paletteStyle: null == paletteStyle ? _self.paletteStyle : paletteStyle // ignore: cast_nullable_to_non_nullable
as PaletteStyle,highContrastText: null == highContrastText ? _self.highContrastText : highContrastText // ignore: cast_nullable_to_non_nullable
as bool,hapticsEnabled: null == hapticsEnabled ? _self.hapticsEnabled : hapticsEnabled // ignore: cast_nullable_to_non_nullable
as bool,soundEnabled: null == soundEnabled ? _self.soundEnabled : soundEnabled // ignore: cast_nullable_to_non_nullable
as bool,onScreenControls: null == onScreenControls ? _self.onScreenControls : onScreenControls // ignore: cast_nullable_to_non_nullable
as OnScreenControls,dpadPosition: null == dpadPosition ? _self.dpadPosition : dpadPosition // ignore: cast_nullable_to_non_nullable
as DpadPosition,longPressMs: null == longPressMs ? _self.longPressMs : longPressMs // ignore: cast_nullable_to_non_nullable
as int,ludoDieFollowsTurn: null == ludoDieFollowsTurn ? _self.ludoDieFollowsTurn : ludoDieFollowsTurn // ignore: cast_nullable_to_non_nullable
as bool,motionPreference: null == motionPreference ? _self.motionPreference : motionPreference // ignore: cast_nullable_to_non_nullable
as MotionPreference,deviceClass: null == deviceClass ? _self.deviceClass : deviceClass // ignore: cast_nullable_to_non_nullable
as DeviceClass,floatingHeaderMode: null == floatingHeaderMode ? _self.floatingHeaderMode : floatingHeaderMode // ignore: cast_nullable_to_non_nullable
as FloatingHeaderMode,styleChoices: null == styleChoices ? _self._styleChoices : styleChoices // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}


}

// dart format on
