import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../design/layout.dart';
import '../settings/app_settings.dart';
import 'storage_notice.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.controller, super.key});
  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final settings = controller.settings;
      void update(AppSettings value) =>
          unawaited(controller.updateSettings(value));
      return Scaffold(
        appBar: AppBar(title: const Text('Einstellungen')),
        body: PageBody(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StorageNotice(controller: controller),
                Text(
                  'Dein Spielgefühl.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  'Alles bleibt auf deinem Gerät.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),
                Text(
                  'Erscheinungsbild',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AppThemeMode>(
                  initialValue: settings.theme,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Design',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: AppThemeMode.system,
                      child: Text('Systemdesign'),
                    ),
                    DropdownMenuItem(
                      value: AppThemeMode.light,
                      child: Text('Hell'),
                    ),
                    DropdownMenuItem(
                      value: AppThemeMode.dark,
                      child: Text('Dunkel'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) update(settings.copyWith(theme: value));
                  },
                ),
                const SizedBox(height: 32),
                Text(
                  'Audio & Feedback',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Musik'),
                  subtitle: const Text('Ruhiger Klang im Hintergrund'),
                  value: settings.music,
                  onChanged: (value) => update(settings.copyWith(music: value)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Soundeffekte'),
                  subtitle: const Text('Werkzeuge, Ziel und Kollisionen'),
                  value: settings.soundEffects,
                  onChanged: (value) =>
                      update(settings.copyWith(soundEffects: value)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Haptisches Feedback'),
                  subtitle: const Text('Kurzer Impuls bei Spielaktionen'),
                  value: settings.haptics,
                  onChanged: (value) =>
                      update(settings.copyWith(haptics: value)),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Animationen reduzieren'),
                  subtitle: const Text(
                    'Ruhige Menüs. Das Puzzle behält seinen Takt.',
                  ),
                  value: settings.reduceMotion,
                  onChanged: (value) =>
                      update(settings.copyWith(reduceMotion: value)),
                ),
                const SizedBox(height: 32),
                Text(
                  'DEAD BUTTON · 0.1.0\nOffline. Ohne Werbung. Ohne Tracking.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
