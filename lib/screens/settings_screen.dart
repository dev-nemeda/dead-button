import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../design/layout.dart';
import '../modes/mode_controller.dart';
import '../settings/app_settings.dart';
import 'mode_widgets.dart';
import 'storage_notice.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.controller,
    this.modeController,
    super.key,
  });
  final AppController controller;
  final ModeController? modeController;

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => AlertDialog(
        title: const Text('Spielstand zurücksetzen?'),
        content: SingleChildScrollView(
          child: Text(
            modeController == null
                ? 'Deine abgeschlossenen Levels und der unterbrochene Lauf werden gelöscht. Du beginnst wieder bei Level 1. Deine Einstellungen bleiben erhalten.'
                : 'Dein Fortschritt und alle gespeicherten Läufe in STORY, INFINITE und DAILY werden gelöscht. Du beginnst wieder bei Level 1. Deine Einstellungen bleiben erhalten.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ABBRECHEN'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('ZURÜCKSETZEN'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final saved = await controller.resetProgress();
    final modes = modeController;
    if (modes != null) await modes.resetProgress();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved && modes?.saveError == null
                ? 'Spielstand zurückgesetzt. Level 1 ist bereit.'
                : 'Für diese Sitzung zurückgesetzt. Bitte wiederhole das Speichern.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller, modeController]),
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
                if (modeController != null)
                  ModeStorageNotice(controller: modeController!),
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
                  'Spieltempo',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<GameTempo>(
                  initialValue: settings.tempo,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tempo',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final tempo in GameTempo.values)
                      DropdownMenuItem(value: tempo, child: Text(tempo.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) update(settings.copyWith(tempo: value));
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Ruhig gibt dir mehr Zeit. Während du ein Werkzeugziel wählst, steht die Spielzeit in beiden Tempi still.',
                ),
                const SizedBox(height: 32),
                Text(
                  'Steuerung',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<InputMode>(
                  initialValue: settings.inputMode,
                  isExpanded: true,
                  itemHeight: null,
                  decoration: const InputDecoration(
                    labelText: 'Werkzeuge bedienen',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: InputMode.hybrid,
                      child: Text('Ziehen & Tippen'),
                    ),
                    DropdownMenuItem(
                      value: InputMode.tapOnly,
                      child: Text('Nur Tippen'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      update(settings.copyWith(inputMode: value));
                    }
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Ein Werkzeug antippen, dann ein Objekt. Mit „Ziehen & Tippen“ kannst du es auch direkt auf das Objekt ziehen.',
                  style: Theme.of(context).textTheme.bodyMedium,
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
                  'Spielstand',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Fortschritt und unterbrochene Läufe sind lokal gespeichert.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => _confirmReset(context),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text(
                    'SPIELSTAND ZURÜCKSETZEN',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 16),
                  title: const Text('Datenschutz'),
                  subtitle: const Text('Offline auf deinem Gerät'),
                  children: const [
                    Text(
                      'DEAD BUTTON speichert Einstellungen, Fortschritt, erzeugte Level und unterbrochene Läufe ausschließlich auf deinem Gerät. Für DAILY bleiben Datum, Abschluss und Versuche lokal gespeichert. Keine Daten werden übertragen. Es gibt keine Analyse, Werbung, Konten oder Cloud-Speicherung.',
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Wenn du unter Android die App-Daten löschst oder die App deinstallierst, werden diese lokalen Daten entfernt. Ein Spielstand-Reset löscht Fortschritt und Läufe; deine Einstellungen bleiben erhalten.',
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Text(
                  'DEAD BUTTON · 1.1.0',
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
