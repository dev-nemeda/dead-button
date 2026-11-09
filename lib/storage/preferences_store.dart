import 'package:shared_preferences/shared_preferences.dart';

import 'app_repository.dart';

final class PreferencesStore implements KeyValueStore {
  PreferencesStore(this.preferences);

  final SharedPreferences preferences;

  @override
  String? read(String key) => preferences.getString('dead_button.$key');

  @override
  Future<void> write(String key, String value) async {
    if (!await preferences.setString('dead_button.$key', value)) {
      throw StateError('Local settings could not be written.');
    }
  }
}
