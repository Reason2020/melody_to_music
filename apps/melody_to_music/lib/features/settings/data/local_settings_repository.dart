import 'dart:convert';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../learn/data/key_value_store.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// Stores the settings as one JSON document on the device.
final class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._store);

  final KeyValueStore _store;

  static const key = 'settings.v1';

  @override
  Future<Result<AppSettings>> load() async {
    try {
      final raw = await _store.read(key);
      if (raw == null) return const Ok(AppSettings());
      return Ok(AppSettings.fromJson(jsonDecode(raw) as Map<String, Object?>));
    } on Object catch (e) {
      return Err(StorageFailure('Could not read settings: $e'));
    }
  }

  @override
  Future<Result<void>> save(AppSettings settings) async {
    try {
      await _store.write(key, jsonEncode(settings.toJson()));
      return const Ok(null);
    } on Object catch (e) {
      return Err(StorageFailure('Could not save settings: $e'));
    }
  }
}
