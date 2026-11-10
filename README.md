# DEAD BUTTON

**THE UI IS THE GAME.**

Ein kostenloses, werbefreies Android-Puzzle: PULSE folgt seinem Weg, du veränderst
bewegliche Objekte mit **PAUSE**, **REWIND** und **RESET**. Die vollständige
handgestaltete Kampagne enthält **20 Levels in vier Kapiteln**. Kein Konto,
Backend, Tracking, In-App-Kauf oder Levelgenerator. Alles ist offline spielbar.

Version **1.0.0+100** · Flutter / Dart / Flame · Material Design 3.

Der aktuelle Prüfstand und die offenen Freigaben stehen in
[docs/verification.md](docs/verification.md). Ein technisch gebautes, unsigniertes
Bundle ist noch keine Store-Veröffentlichungsfreigabe.

## Entwicklungsumgebung

- Gepinntes Flutter **3.47.9** mit Dart **3.13.7** (`.flutter-version`).
- Vollständiges **JDK 21**, einschließlich `javac` (eine reine Java-Runtime reicht nicht).
- Android SDK / Target / Compile **36**, Min SDK **24**, Build Tools **36.0.0**.
- NDK **28.2.13676358**, CMake **3.22.1**. Einzelne Plugins verwenden zusätzlich SDK35.
- Gradle **9.3.1**, AGP **9.1.0**, Kotlin **2.4.0**; die erforderlichen Flutter-/AGP-
  Kompatibilitätsflags sind in `android/gradle.properties` festgehalten.

Flutter über [die offizielle Anleitung](https://docs.flutter.dev/install) installieren
oder den gepinnten Release-Tag auschecken. `JAVA_HOME` und `ANDROID_HOME` auf lokale
Installationen setzen, Flutter in `PATH` aufnehmen und die SDK-Lizenzen prüfen:

```sh
flutter --version
java -version
javac -version
flutter doctor -v
flutter doctor --android-licenses
flutter pub get
```

Die direkten Bibliotheken sind unverändert und exakt gepinnt: Flame 1.38.2,
shared_preferences 2.5.6 und audioplayers 6.8.1. `pubspec.lock` pinnt auch die
transitiven Abhängigkeiten. Lokale SDK-Pfade und Signierdateien bleiben außerhalb
von Git. In dieser Cloud aktiviert
`source /workspace/scratch/dead-button-tools/env.sh` die installierten Werkzeuge
und Workspace-Caches; das ist eine lokale Hilfe, keine App-Abhängigkeit.
Java-Downloads hinter einem Proxy benötigen passende JVM-Proxy-Properties und
weiterhin gültige CA-Verifikation; niemals TLS- oder Prüfsummenchecks deaktivieren.

## Starten und spielen

```sh
flutter devices
flutter run -d <android-device-id>
```

1. **SPIELEN** öffnet den empfohlenen freigeschalteten Level; ein gespeicherter Lauf
   bietet **FORTSETZEN**. **LEVELS** zeigt Kapitel, Abschlüsse und nächste Aufgabe.
2. Den Lauf starten. Ein Werkzeug auf ein hervorgehobenes Objekt ziehen oder erst
   das Werkzeug, dann das beschriftete Objekt antippen.
3. **PAUSE** hält genau dieses Objekt 3 Simulationssekunden an. Ein Ring zeigt die Restzeit.
4. **REWIND** stellt tatsächlich aufgezeichnete Phase/Richtung/Aktivierung von bis
   zu 2 Sekunden zuvor wieder her. **RESET** stellt dessen anfänglichen Zustand her.
5. PULSE und andere Objekte laufen weiter. Verbrauchte Werkzeuge sind deaktiviert;
   ungültige Ziele und widersprüchliche Effekte verbrauchen nichts.
6. Die allgemeine Lauf-Pause hält die gesamte Simulation an. **NEUSTART** beginnt
   den Level neu; ein Erfolg schaltet den nächsten Level frei.

Der Offline-Spielstand enthält Abschlüsse, Freischaltungen, ausgewählten Level,
Einstellungen und einen aktuellen Lauf einschließlich Objekt-Historie. Hintergrund
und Navigation pausieren/speichern; nach Wiederaufnahme wird keine versteckte Zeit
nachgeholt. „Nur Tippen“ deaktiviert das Ziehen. Musik, Effekte und Haptik sind
unabhängig schaltbar; stummes Spielen ist vollständig möglich. Reduzierte Animationen
ändern weder Puzzletempo noch funktionale Restzeitanzeige. „Spielstand zurücksetzen“
benötigt eine Bestätigung und behält Einstellungen bei. Datenschutz ist offline lesbar.

## Architektur

| Modul | Verantwortung |
| --- | --- |
| `lib/app/` | Navigation, App-Zustand, Speichervorgänge, Lifecycle |
| `lib/design/` | Material-3-Farbschemata, Typografie und responsive Layouttokens |
| `lib/game/simulation/` | Reiner Dart-Kern,60 Hz-Akkumulator, Historien, deterministische Zustände |
| `lib/game/objects/` | Ganzzahlige Weltgeometrie und Swept-Kollisionen |
| `lib/game/tools/` | Tickgebundene, objektbezogene Eingaben |
| `lib/game/engine/` | Flame-Renderer und Session-/Lifecycle-Adapter |
| `lib/levels/`, `assets/levels/` | Versionierter Katalog und20 explizite Leveldefinitionen |
| `lib/progress/` | Freischaltung und Abschlusszustände |
| `lib/settings/`, `lib/storage/` | Einstellungen und Schema 2-Snapshots mit Schema 1-Migration |
| `lib/audio/`, `assets/audio/` | Sechs lokal synthetisierte Original-WAVs, kein Download im Spiel |
| `lib/screens/` | Native Material-Oberflächen, Drag-/Tap-/Semantics-Targets |

Der Domainkern importiert weder Flutter noch Flame. Gleiche Leveldaten und Befehle
an denselben Ticks ergeben denselben Verlauf. PAUSE gilt 180Ticks; REWIND liest
höchstens 120Ticks tatsächliche Historie statt die Position rechnerisch zu schätzen.
RESET/REWIND springen auf den Objektzustand, ohne den Teleport als Kollisionsweg zu
behandeln. Bewegung setzt im nächsten Tick fort. Kollisionen berücksichtigen die
relative Bewegung und Wegknicke; lange Frames verlieren keine Simulationsschritte.

Die einzelnen Räume, Strategien, genauen Ziele/Zeitpunkte und Timing-Toleranzen
stehen in [docs/levels.md](docs/levels.md). Lösungstests führen genau diese Daten
über denselben Kern aus wie die App. Der frühere Phase-1-Level bleibt ausschließlich
als Regressionstest-Asset erhalten; die App lädt `campaign.json`.

## Automatisierte Prüfung

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --coverage
python3 -m unittest discover -s tool -p 'test_*.py'
python3 tool/verify_release.py
flutter build apk --debug
```

`bash tool/check.sh` bündelt Formatierung, Analyse, Tests und Release-Quellchecks;
`bash tool/check.sh --android` ergänzt Android-Debug-APK und unsigniertes AAB.
Das Skript formatiert Dart-Dateien; CI prüft Formatierung ohne Änderungen.

Die Tests umfassen alle 20 Lösungen, Fehlschläge ohne Eingriff, ausgelassene Aktionen,
±12 Tick-Toleranzen, kombinierte Zeitfenster, Werkzeugkosten/Konflikte, Swept-
Kollisionen,30/60/120 Hz-Determinismus, Migration/Fehlerfälle, Wiederaufnahme, Themes,
Drag/Tippen, überlappende Touch-Ziele, große Schrift und kleine/weite Layouts.

## Release vorbereiten

```sh
# Kein Signiermaterial setzen: Standard ist ein unsigniertes Review-Bundle.
flutter build appbundle --release
python3 tool/verify_release.py \
  --merged-manifest build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml \
  --aab build/app/outputs/bundle/release/app-release.aab
```

Der tatsächliche Manifestpfad kann von der Gradle-Version abhängen; ggf. die
aktuelle `processReleaseMainManifest`-/Merge-Ausgabe verwenden. Der Checker
verlangt standardmäßig Version 1.0.0, Build 100 und Target mindestens36.

Die vom Inhaber festgelegte finale App-ID lautet **`ch.nemeda.deadbutton`**.
Sie ist der Standard für Android-Builds und Release-Prüfungen. Explizite
Buildabweichungen sind über `DEAD_BUTTON_APPLICATION_ID` oder die Gradle-Property
`deadButtonApplicationId` möglich; die Release-Identität bleibt verbindlich.
Die Verfügbarkeit in der Play Console muss vor dem ersten Upload geprüft werden.
Release-Signierung ist standardmäßig deaktiviert. Externe Upload-Schlüssel und
explizite Inhaberautorisierung werden nur für einen separat freigegebenen
Signiervorgang verwendet; keine Debug-Schlüssel oder Geheimnisse im Repository.
[Android-Release-Anleitung](docs/release/android-release.md).

Der gemergte Release-Manifest wird auf SDK, Version, Komponenten und Berechtigungen
geprüft. Backup-/Gerätetransfer ist ausgeschlossen. Debug/Profile erlauben Internet
für Flutter-Entwicklungswerkzeuge; Release hat keine entsprechende App-Anforderung.

## Store und Übergabe

- [Verbindliche Regeln](AGENTS.md), [Designsystem und übernommene Prinzipien](DESIGN.md)
- [Prüfbericht](docs/verification.md), [Review](docs/review.md), [Levellösungen](docs/levels.md)
- [Release-Checkliste](docs/release/checklist.md), [Play Console](docs/release/play-console.md)
- [Storetexte DE/EN, Datenschutz und Grafikvorlagen](store/README.md)
- [PR-Beschreibung](docs/pull-request.md)

Storetexte sind überprüfbare Vorschläge; Grafikdateien sind sichtbar markierte
Vorlagen, keine erfundenen Spiel-Screenshots. Betreiber-/Kontaktangaben und eine
öffentliche Datenschutz-URL müssen vor Einreichung ergänzt werden. Echte Geräte-
und Performanceabnahme, Produktionssignierung und Veröffentlichung sind eigene
Freigabeschritte. Phase 3/Generator ist für diese 20 Level nicht erforderlich.
