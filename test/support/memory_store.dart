import 'package:dead_button/storage/app_repository.dart';

final class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;
  bool failWrites = false;

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('Disk unavailable');
    values[key] = value;
  }
}
