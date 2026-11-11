import 'package:dead_button/modes/mode_repository.dart';
import 'package:dead_button/modes/mode_store.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Store implements ModeStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> remove(String key) async => values.remove(key);
}

void main() {
  test(
    'future checkpoints cannot be deleted through an older repository',
    () async {
      const key = 'dead_button.modes.run.infinite:1';
      const future = '{"schemaVersion":99,"checkpoint":"future"}';
      final store = _Store()..values[key] = future;
      final repository = ModeRepository(store);
      await repository.load();
      await expectLater(
        repository.writeSnapshot('infinite:1', null),
        throwsA(isA<FutureModeStorageVersion>()),
      );
      expect(store.values[key], future);
      expect(repository.readOnly, isTrue);
    },
  );
}
