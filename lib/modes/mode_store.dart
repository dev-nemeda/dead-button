import 'package:shared_preferences/shared_preferences.dart';

/// Asynchronous mode storage, deliberately separate from the Story repository.
abstract interface class ModeStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

final class PreferencesModeStore implements ModeStore {
  PreferencesModeStore(this.preferences);

  final SharedPreferencesAsync preferences;

  @override
  Future<String?> read(String key) => preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      preferences.setString(key, value);

  @override
  Future<void> remove(String key) => preferences.remove(key);
}
