# Tatsächlicher Prüfstand · 2026-11-09

Diese Datei trennt vorhandenen Code von ausgeführten Prüfungen.
**Die Android-Abnahme ist noch offen. Die App ist nicht als gerätegetestet freigegeben.**

## Umgebung und ausgeführte Schritte

- Repository zu Beginn leer, ohne Commits, Branch `main` oder Projektdateien.
- GitHub-HTTPS-Lesezugriff mit `git ls-remote` erfolgreich; leeres Ergebnis bestätigt.
- Flutter-Quellcode aus offiziellem Release-Tag **3.47.9** geklont;
  Revision `c197ca5199e9ee5661e865596c9c07294dfab51c`.
- Java **21.0.13**, Chromium **156.0.8078.79** vorhanden.
- Android Command-line Tools **23.0.0** vom offiziellen Google-Repository geladen;
  SHA-1 laut offizieller Repository-Metadaten verifiziert:
  `e025545c62a8e64c7559119566a569fb1dec5f60`.
- Android Platform Tools **37.0.1**, SDK **36 revision 2** und Build Tools **36.0.0**
  installiert; Installer-Exitstatus **0**. Das ist kein APK-Build.
- Gradle **9.3.1**: offizieller Wrapper-JAR gegen offiziellen SHA-256 verifiziert.
  Distributions-SHA-256 im Wrapper gepinnt:
  `b266d5ff6b90eada6dc3b20cb090e3731302e553a27c5d3e4df1f0d76beaff06`.
- Beide JSON-Dateien (Level und Design-Tokens) mit Python geparst.
- Alle **9 Android-XML-Dateien** mit XML-Parser geparst.
- Vier lokale WAV-Dateien erzeugt und PCM-Header/Framezahlen geprüft (8 / 0.2 / 0.42 / 0.08 s).
- Android-Ressourcen mit **aapt2 2.20-13193326** nach `/tmp/dead-button-android-resources.zip`
  kompiliert, Exitstatus **0**. Dies prüft Ressourcen, keinen Flutter-/APK-Build.
- `bash -n tool/check.sh`, `bash -n android/gradlew`, Python-Bytekompilierung
  des Audiogenerators und `git diff --cached --check`: Exitstatus **0**.
- `bash tool/check.sh`: korrekter Abbruch mit **69**, weil Flutter nicht im PATH ist.
- `adb version` scheitert vor Geräteabfragen: `/home/agent/.android` ist im Sandbox-
  Kontext nicht anlegbar (read-only); auch ANDROID_USER_HOME änderte dies nicht.
  Keine Geräteverbindung daraus abgeleitet.
- Unabhängiger Quellcode-Review durchgeführt. Scope, Befunde und noch nicht
  ausgeführte Regressionstests stehen in `docs/review.md`.

Diese Struktur-/Assetprüfungen ersetzen weder Dart-Analyse noch Spieltests.

## Blockierte und nicht ausgeführte Prüfungen

| Prüfung | Tatsächliches Ergebnis |
| --- | --- |
| Flutter-Bootstrap / erster `flutter test test/simulation_test.dart`-Versuch | Abbruch vor Testausführung: Dart-SDK-Download von `storage.googleapis.com` scheitert an Proxy-CONNECT HTTP 403, Exitstatus 56 |
| `flutter pub get` / transitive Auflösung / Lockdatei | Nicht ausführbar ohne Dart-SDK |
| `dart format lib test` | Nicht ausführbar ohne Dart-SDK |
| `flutter analyze` | Nicht ausgeführt; gleicher fehlender SDK-Prerequisite |
| `flutter test --coverage` | Nicht ausgeführt; **keine bestandenen Tests behauptet** |
| `flutter build apk --debug` | Nicht ausgeführt; Dart/Flutter-Artefakte und gegebenenfalls NDK fehlen |
| Android-Emulator / physisches Gerät | Nicht gestartet/getestet |
| Native Screenshots / visuelle Android-Abnahme | Nicht erstellt; kein Browser-Screenshot als Android-Nachweis verwendet |
| GitHub-Actions-Lauf | Workflow angelegt, Ergebnis nicht beobachtet |
| GitHub-PR-API | `gh pr create --draft --base main --head feat/phase-1-foundation` scheitert vor Erstellung: POST `https://api.github.com/graphql` Forbidden, Exitstatus 1 |

## GitHub-Übergabe

`git push --atomic -u origin main feat/phase-1-foundation` war erfolgreich (Exit 0).
Der `main`-Basiscommit ist `0538ca3423dee71ac78c0b628caa293b6699c117`;
der erste Implementierungscommit ist `ed2b8c8`. Der Feature-Branch enthält auch
die nachfolgenden Übergabe-Korrekturen. **Es wurde kein PR angelegt.**
Die fertige Beschreibung steht in `docs/pull-request.md`.

Vergleich/PR-Erstellung nach Freigabe:
https://github.com/dev-nemeda/dead-button/compare/main...feat/phase-1-foundation

```sh
gh pr create --repo dev-nemeda/dead-button --base main \
  --head feat/phase-1-foundation --draft \
  --title 'DEAD BUTTON 0.1.0: Flutter/Flame-Grundlage und Testszene' \
  --body-file docs/pull-request.md
```

Für Flutter sind `storage.googleapis.com`, für die PR-API `api.github.com`
zusätzlich zum vorhandenen Package-Manager-Preset erforderlich. Beide wurden
als **neue** Domains im aktuellen Umgebungsentwurf gespeichert, aber dadurch
nicht auf die laufende Instanz angewandt oder veröffentlicht. Die Cloud-Umgebung
wird in diesem Auftrag nicht veröffentlicht. Nach wirksamer Freigabe zuerst
einen neuen SDK-Download versuchen, dann alle obigen Flutter-Prüfungen ausführen.

## Geplante automatische Tests (bisher nicht ausgeführt)

- Simulation: Kollision ohne Eingriff; Erfolg bei PAUSE-Tick 90; identischer
  Zustand bei 30/60/120 Hz und langen Frames; Neustart; Befehle in der Vergangenheit;
  Teil-Ticks; Swept-Kollisionen; versionierte und ungültige Leveldaten.
- Session: keine Nachholzeit aus dem Hintergrund, explizites Fortsetzen,
  einmalige Abschlussmeldung und sauberer Neustart.
- Persistenz: alle Einstellungen und Fortschritt nach Neuladen; beschädigte
  Daten; Schutz zukünftiger Schemata; schnelle Schreibfolgen; Fehler/Wiederholen.
- Audio: Musik/Effekte/Haptik getrennt schaltbar, Hintergrundstille.
- Widgets: Navigation, gesperrte Level, Theme und Einstellungsflags,
  320×568 / 568×320 / 1200×800 bei Schriftfaktor 1.8.
  Zusätzlich bleiben nach Starten Szene und PAUSE gleichzeitig im Viewport;
  gespeicherter Fortschritt wird in einer neu geladenen App als abgeschlossen gezeigt.
- Theme: Vordergrund-/Hintergrund-Paare in Light und Dark erfüllen mindestens 4.5:1.

## Offene native Abnahme

Nach erfolgreichem APK-Build auf mindestens einem Telefon und einem Tablet/
Emulator testen: Start → Spiel → Kollision → Neustart → Erfolg → abgeschlossener
Level; App-Neustart und Datenpersistenz; Flugmodus; Musik/Effekte/Haptik; System-
und manuelles Theme; große Schrift; reduzierte Animationen; Cutouts, Systemleisten,
Back-Geste und Hintergrund/Fortsetzen. Refresh-Rate-/Performance-Prüfung benötigt
reale Hardware. Keine dieser Prüfungen ist bislang durchgeführt.
