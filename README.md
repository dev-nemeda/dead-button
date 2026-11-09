# DEAD BUTTON

**THE UI IS THE GAME.**

Ein Android-Puzzle mit Flutter und Flame. PULSE folgt einem festen Weg;
du hältst eine bewegliche Barriere mit PAUSE an. Alles läuft lokal, ohne
Konto, Werbung, Tracking oder Backend. Zielversion: **0.1.0+1**, Phase 1 von 3.

**Prüfstatus:** Der Code ist angelegt. Flutter-Analyse, Tests und Android-Build
sind in der aktuellen Cloud-Umgebung noch nicht ausgeführt: der Dart-SDK-Download
wird durch die Netzwerkregel blockiert. Keine Geräteabnahme behauptet.
Die genaue Evidenz steht in [docs/verification.md](docs/verification.md).

## Voraussetzungen

- Flutter **3.47.9** (stabiler Release-Tag, siehe `.flutter-version`), inklusive Dart.
- Java **21**, Android SDK **36**, Build Tools **36.0.0**, Platform Tools.
- Flutter verwendet NDK **28.2.13676358**; bei Bedarf über den SDK Manager installieren.
- Android-Gerät/Emulator ab API **24** (Android 7). Kein Gerät ist für Unit-/Widget-Tests nötig.
- Für Einrichtung: Zugang zu GitHub, pub.dev, storage.googleapis.com, dl.google.com,
  Gradle-/Maven-Repositories. Nach Installation benötigt die App keine Verbindung.

Flutter beispielsweise von der offiziellen Installationsseite beziehen oder den
gepinnten Release auschecken:

```sh
git clone --depth 1 --branch 3.47.9 https://github.com/flutter/flutter.git /pfad/zu/flutter
export PATH="/pfad/zu/flutter/bin:$PATH"
export ANDROID_HOME="/pfad/zum/android-sdk"
flutter --version
flutter doctor -v
flutter doctor --android-licenses
```

SDK-Pfade sind lokal. `android/local.properties` wird von Flutter erzeugt und
nicht eingecheckt. Keine Tokens oder Signierschlüssel in Projektdateien ablegen.

## Installieren und starten

Im Repository-Root:

```sh
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

Die direkten Bibliotheksversionen sind exakt gepinnt: Flame 1.38.2,
shared_preferences 2.5.6, audioplayers 6.8.1. Sie erfüllen laut Paketmetadaten
die Flutter-/Dart-Anforderungen der gewählten Toolchain. Der Solver muss die
transitiven Versionen noch auflösen. **`pubspec.lock` fehlt bislang**, weil
`flutter pub get` ohne Dart nicht ausführbar ist. Nach dem ersten erfolgreichen
Lauf die erzeugte Lockdatei prüfen und committen; CI stellt sie als Artefakt bereit.

## Spielen

1. Auf dem Startbildschirm **SPIELEN** wählen und **STARTEN** drücken.
2. Beobachten, wie die Barriere unter dem horizontalen Weg verschwindet.
3. **PAUSE** drücken: Die Barriere bleibt stehen, PULSE läuft weiter zum Ziel.
4. **FREIGEBEN** setzt die Barriere wieder in Bewegung.
5. **NEUSTART** setzt den Lauf vollständig zurück; **NOCH EINMAL** startet nach
   Erfolg oder Kollision direkt neu. Ohne Eingriff kollidiert PULSE.

Ein erfolgreicher Lauf markiert „Erstkontakt“ lokal als abgeschlossen.
Zwei klar gesperrte Phase-2-Vorschauen sind keine spielbaren Level.
Systemdesign/Hell/Dunkel, Musik, Effekte, Haptik und reduzierte Animationen werden
lokal gespeichert. Das Betriebssystem darf Haptik zusätzlich unterdrücken.
Beim Wechsel in den Hintergrund pausiert ein Lauf; er wartet auf **FORTSETZEN**.
„Animationen reduzieren“ ändert keine Spielgeschwindigkeit.

## Architektur

| Verzeichnis | Verantwortung |
| --- | --- |
| `lib/app/` | App-Zustand, Material-Navigation, Lifecycle |
| `lib/design/` | Vollständige M3-Farbschemata, Typografie, Layouttokens |
| `lib/game/engine/` | Flame, Canvas-Rendering, UI-/Lifecycle-Adapter |
| `lib/game/simulation/` | Reine Dart-Zustände, deterministische Ticks, Zeitakkumulator |
| `lib/game/objects/` | Geometrie und Swept-Kollisionen |
| `lib/game/tools/` | Tickgebundene Werkzeugbefehle |
| `lib/levels/`, `assets/levels/` | Versionierte Leveldaten und Herkunft |
| `lib/progress/` | Gesperrt/verfügbar/abgeschlossen |
| `lib/settings/` | Unveränderliche Einstellungen |
| `lib/storage/` | Versionierte lokale Snapshots und Preferences-Adapter |
| `lib/audio/`, `assets/audio/` | Lokale Musik, Effekte und Haptik |
| `lib/screens/` | Responsive Screens, keine Spielregeln |

Der Kern arbeitet mit **60 Ticks/s** und ganzzahliger Wegstrecke. Befehle gelten
vor der Bewegung am angegebenen Tick. Gleiche Leveldaten und Befehls-Ticks
ergeben denselben Zustand; die Framegröße liefert nur Zeit an den Akkumulator.
Lange Frames werden nicht verworfen. Kollisionen berücksichtigen den Weg zwischen
Positionen und die relative Barrierenbewegung. Wegknicke werden getrennt geprüft.
Generierte Level tragen künftig Seed und Generatorversion; ein Generator ist
ausdrücklich noch nicht implementiert. REWIND ist ebenfalls nicht implementiert.

## Prüfen

```sh
dart format lib test
flutter analyze
flutter test --coverage
flutter build apk --debug
# Oder gesammelt (Formatierung schreibt Änderungen):
bash tool/check.sh --android
```

Tests prüfen die echten Domainregeln, Frame-Partitionen, Sieg/Kollision,
Neustart, Lifecycle, Persistenz/Fehlerfälle, Audioflags, Theme-Kontrast und
Widget-Navigation/Layout bei unterschiedlichen Größen und Textskalierung.
Die GitHub-Actions-Datei führt Analyze, Tests und Debug-APK-Build aus.
Ein eingecheckter Workflow ist kein Nachweis eines erfolgreichen CI-Laufs.

## Android-Build und Veröffentlichung

```sh
flutter build apk --debug
# Erst nach separat eingerichteter Produktionssignierung:
flutter build appbundle --release
```

App-ID: `dev.nemeda.deadbutton` (Verfügbarkeit im Play Store noch prüfen).
Release-Builds bleiben ohne Signierkonfiguration unsigniert; ein Debug-Schlüssel
wird nicht als Produktionsschlüssel verwendet. Keine Store-Veröffentlichung
ist Bestandteil von Phase 1. Der Main-/Release-Manifest verlangt kein Internet;
Debug/Profile erlauben es ausschließlich für die Flutter-Entwicklungswerkzeuge.
Bei künftigen Plugins den **gemergten** Release-Manifest erneut prüfen.

Alle Screens verwenden native Flutter-Material-3-Komponenten, Safe Areas und
48-dp-Ziele. Im Spiel bleibt die Werkzeugleiste unter einer höhenabhängig
eingepassten Szene sichtbar. Roboto kommt vom System/Flutter; keine Google-Fonts-Netzabfrage.
Impeccable ist eine zusätzliche Designrichtlinie, keine Web-Integration.
Die Audioassets lassen sich mit `python3 tool/generate_audio.py` reproduzieren.

## Übergabe

- [Projektregeln](AGENTS.md), [Designsystem](DESIGN.md), [Produktumfang](PRODUCT.md)
- [Entwurf](docs/superpowers/specs/2026-11-09-phase-1-design.md)
- [Prüfevidenz und offene Gerätetests](docs/verification.md)
- [Voraussetzungen Phase 2](docs/phase-2.md)
- [PR-Beschreibung](docs/pull-request.md)
