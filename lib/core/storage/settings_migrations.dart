import '../theme/palettes.dart';
import 'settings.dart';

/// Current schema version [Settings] blobs are written at.
const int kSettingsSchemaVersion = 4;

/// Brings a stored settings blob written at schema [from] up to
/// [kSettingsSchemaVersion], one step at a time.
///
/// Legacy `reduceMotion` from v1–v3 is intentionally ignored: motion gating now
/// runs through `motionPreference` + OS accessibility (`disableAnimations`).
Settings migrateSettings(Map<String, Object?> json, int from) {
  final raw = Map<String, Object?>.of(json);
  raw.remove('reduceMotion');

  if (from < 3) {
    // v2 -> v3: pre-v3 defaults used Ink (Dark, Azure).
    raw.putIfAbsent('paletteId', () => 'ink');
    raw.putIfAbsent('themeMode', () => 'dark');
    raw.putIfAbsent('accentId', () => 'azure');
  }

  var settings = Settings.fromJson(raw);
  if (from < 2) settings = _splitTheme(settings);
  return settings.copyWith(schemaVersion: kSettingsSchemaVersion);
}

Settings _splitTheme(Settings old) {
  final preset = DallyPalettes.presetById(old.paletteId) ?? DallyPalettes.fallback;
  return old.copyWith(
    themeMode: preset.mode.id,
    accentId: preset.accentId,
    amoled: preset.amoled,
    presetId: preset.id,
  );
}
