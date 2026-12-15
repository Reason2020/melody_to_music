import '../../../core/error/result.dart';
import 'app_settings.dart';

abstract interface class SettingsRepository {
  /// The stored settings, or defaults if there are none.
  Future<Result<AppSettings>> load();

  Future<Result<void>> save(AppSettings settings);
}
