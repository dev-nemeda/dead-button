import 'level_definition.dart';

final class LevelCatalog {
  LevelCatalog(
    List<LevelDefinition> levels, {
    bool requireCompleteCampaign = false,
  }) : levels = List.unmodifiable(levels) {
    if (levels.isEmpty ||
        levels.map((l) => l.id).toSet().length != levels.length) {
      throw const FormatException('Empty or duplicate level catalog.');
    }
    if (requireCompleteCampaign &&
        (levels.length != 20 ||
            levels.indexed.any(
              (e) =>
                  e.$2.number != e.$1 + 1 ||
                  e.$2.chapter != e.$1 ~/ 5 + 1 ||
                  e.$2.source != LevelSource.authored ||
                  e.$2.solution == null ||
                  e.$2.solution!.actions.isEmpty,
            ))) {
      throw const FormatException(
        'Campaign must contain20 authored, documented levels.',
      );
    }
  }

  factory LevelCatalog.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unknown catalog schema.');
    }
    return LevelCatalog(
      (json['levels'] as List<dynamic>)
          .map((e) => LevelDefinition.fromJson(e as Map<String, dynamic>))
          .toList(),
      requireCompleteCampaign: true,
    );
  }

  static const chapters = ['FREEZE', 'REWIND', 'RESET', 'COMBINE'];
  final List<LevelDefinition> levels;
  LevelDefinition byId(String id) =>
      levels.firstWhere((level) => level.id == id);
  LevelDefinition? findById(String id) =>
      levels.where((l) => l.id == id).firstOrNull;
  List<String> get ids => levels.map((l) => l.id).toList(growable: false);
  LevelDefinition? after(String id) {
    final i = levels.indexWhere((level) => level.id == id);
    return i >= 0 && i < levels.length - 1 ? levels[i + 1] : null;
  }
}
