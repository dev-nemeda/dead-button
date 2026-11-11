enum AppThemeMode { system, light, dark }

enum InputMode { hybrid, tapOnly }

enum GameTempo {
  calm,
  original;

  double get factor => this == calm ? 0.7 : 1.0;
  String get label => this == calm ? 'Ruhig' : 'Original';
}

final class AppSettings {
  const AppSettings({
    this.theme = AppThemeMode.system,
    this.music = true,
    this.soundEffects = true,
    this.haptics = true,
    this.reduceMotion = false,
    this.inputMode = InputMode.hybrid,
    this.tempo = GameTempo.calm,
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    theme: AppThemeMode.values.byName(json['theme'] as String),
    music: json['music'] as bool,
    soundEffects: json['soundEffects'] as bool,
    haptics: json['haptics'] as bool,
    reduceMotion: json['reduceMotion'] as bool,
    inputMode: InputMode.values.byName(
      json['inputMode'] as String? ?? 'hybrid',
    ),
    tempo: GameTempo.values.byName(json['tempo'] as String? ?? 'calm'),
  );

  final AppThemeMode theme;
  final bool music;
  final bool soundEffects;
  final bool haptics;
  final bool reduceMotion;
  final InputMode inputMode;
  final GameTempo tempo;

  AppSettings copyWith({
    AppThemeMode? theme,
    bool? music,
    bool? soundEffects,
    bool? haptics,
    bool? reduceMotion,
    InputMode? inputMode,
    GameTempo? tempo,
  }) => AppSettings(
    theme: theme ?? this.theme,
    music: music ?? this.music,
    soundEffects: soundEffects ?? this.soundEffects,
    haptics: haptics ?? this.haptics,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    inputMode: inputMode ?? this.inputMode,
    tempo: tempo ?? this.tempo,
  );

  Map<String, Object?> toJson() => {
    'theme': theme.name,
    'music': music,
    'soundEffects': soundEffects,
    'haptics': haptics,
    'reduceMotion': reduceMotion,
    'inputMode': inputMode.name,
    'tempo': tempo.name,
  };
}
