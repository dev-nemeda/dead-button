# Prüfbericht · Erfolgsbedienung nach Handyfeedback

Stand: **1. Dezember 2026**. Grundlage ist der bestehende 1.1-Branch aus
[PR #2](https://github.com/dev-nemeda/dead-button/pull/2), Commit
`bfcbd2f4f06d630d77bd6a5d0c6958db7fe4a5a6`. Dieser Bericht beschreibt die neue
Prüfung; die früheren Ergebnisse in `verification-1.1.md` bleiben historisch.

## Ergebnis und Umfang

Nach Erfolg steht das gefüllte **WEITER** rechts an der bisherigen Neustart-Position.
**LEVELS** steht links als tonale Aktion. **ERNEUT SPIELEN** ist eine separate
Textaktion; die wirkungslosen Werkzeugbuttons verschwinden. Nach dem letzten
Storyraum und nach DAILY führt die Hauptaktion zu LEVELS. Der letzte Storyraum
kündigt keinen weiteren Raum an. Die Werkzeughilfe unterscheidet jetzt deutlich
zwischen dem Start-Countdown und der laufenden PAUSE-Wirkung.

Die bereits vorhandenen Bedienhilfen bleiben erhalten: drei Sekunden Startzeit,
ruhiges Standardtempo mit 70 % und angehaltene Spielzeit während der Zielwahl.
Gültige alternative Lösungen bleiben möglich. Die 20 Storyräume, g1-Daten,
Generator und Simulationskern sind gegenüber der Grundlage bytegleich.
Keine neuen Abhängigkeiten, Speicherformate oder Android-Berechtigungen.

## Tatsächlich ausgeführte automatisierte Prüfungen

| Prüfung | Ergebnis |
| --- | --- |
| Neue Regressionen zuerst auf bisheriger UI | 8 erwartete Fehlschläge in den drei betroffenen Testdateien: alte Werkzeugzeile/fehlende Erfolgsaktionen; danach 46 Tests bestanden. |
| `dart format --output=none --set-exit-if-changed lib test` | 64 Dateien, keine Änderung, Exit 0. |
| `flutter analyze` | Keine Befunde, Exit 0. |
| Gesamte Flutter-Suite | **645 Tests bestanden**, Exit 0, einschließlich aller 20 Storylösungen und 366 Archivlösungen. |
| Python-Tests | **30 Tests bestanden**, Exit 0. |
| Erfolgsnavigation | Echter nächster Story-/INFINITE-Raum, Replay, DAILY-Endfall und tatsächlicher Rückweg vom letzten Storyraum zu LEVELS geprüft. |
| Layout | Light/Dark, 320×568 und 568×320, Schriftfaktor 1.8 und 24 dp Systemleisten; erreichbare Aktionen mit mindestens 48 dp geprüft. |
| Nebenläufige Navigation | Vorhandene Tests für Doppeltippen, Generierungsfehler, LEVELS während Vorbereitung und verspätete Ergebnisse weiterhin bestanden. |
| Unveränderter Kern | `git diff --exit-code origin/feat/generation-1.1 -- assets/levels assets/generated lib/generation lib/game/simulation`: Exit 0. |
| Archivprüfung | `dart run tool/build_generated_assets.dart --verify`: Exit 0; 366 identische Archivlevels, 32 Fallbacks je Stufe. |

Toolchain: Flutter **3.47.9**, Dart **3.13.7**, JDK **21.0.13.1+2**, Android
SDK/Build Tools **36 / 36.0.0**, Gradle **9.3.1**, AGP **9.1.0**. Abhängigkeiten
mit unverändertem Lockfile geladen. [Rohdaten](qa/playtest-ux-2026-12-01/).

## Erneute Messung mit 1’000 Kandidaten

Tatsächlich ausgeführt:
`dart run tool/generation_benchmark.dart --count 1000 --output build/reports/playtest-ux-generation-benchmark.json`.
[Vollständige Messdaten](qa/playtest-ux-2026-12-01/generation-benchmark.json).

| Metrik | Beobachtet |
| --- | --- |
| Kandidaten / bestätigt / verworfen | **1000 / 393 / 607** |
| Verwerfungsgründe | 268 ohne Lösung im begrenzten Suchraster; 339 ähnlich. Kein Unlösbarkeitsbeweis. |
| Validierungsfehler | **0** |
| EINFACH / MITTEL / SCHWIERIG / EXPERTE | **97 / 89 / 140 / 67** |
| Generierung je Kandidat | Median **18,438 ms**, p95 **89,750 ms**, Maximum **209,598 ms** |
| Solver je Kandidat | Median **18,017 ms**, p95 **88,849 ms**, Maximum **209,097 ms**; in der Generierungszeit enthalten. |
| Gesamtdauer / Simulationsschritte | **29,459 s / 19.657.268**, maximal 71.206 pro Kandidat |

Wiederkehrende Werkzeugfolgen sind vollständig in den Rohdaten enthalten:
PAUSE 97, RESET→REWIND 79, REWIND 65, REWIND→RESET 61, PAUSE→PAUSE 24,
PAUSE→RESET→REWIND 27, PAUSE→PAUSE→REWIND→RESET 33,
PAUSE→PAUSE→RESET→REWIND 7. Gleiche Folgen sind keine Behauptung eigenständiger
Strategien. Der Lauf fand auf dem Linux-Cloud-Host gleichzeitig mit anderen
Prüfungen statt; dies ist keine Android-Latenz- oder FPS-Messung.

## Android-Artefakte

- `flutter build apk --profile`: Exit 0; universelle Test-APK für ARMv7, ARM64
  und x86_64, **89.129.202 Bytes**, Android-Debug-Testsignatur, V2 gültig.
- `flutter build appbundle --release`: Exit 0; **unsigniertes** Release-AAB,
  **51.739.502 Bytes**. Keine Produktionssignierung und kein Upload.
- ID `ch.nemeda.deadbutton`, Version **1.1.0+110**, minSdk **24**, targetSdk **36**.
- Quellprüfung, echtes Release-Merge-Manifest und mit bundletool **1.18.3** aus
  dem AAB gelesener Manifest geprüft. Release ohne INTERNET/debug/testOnly.
- `bundletool validate`: Exit 0. `zipalign -c -P 16 4` der Test-APK: Exit 0.
- Statische 16-KB-LOAD-Ausrichtung aller acht 64-Bit-Bibliotheken bestanden;
  daraus folgt keine 16-KB-Laufzeitabnahme.
- Beide Artefakte enthalten alle 369 Story-/g1-JSON-Dateien bytegleich zum
  Quellstand: [Vergleich](qa/playtest-ux-2026-12-01/artifact-assets.json).

Größen, SHA-256 und Zuordnung zum geänderten Quelltext:
[Artefaktnachweis](qa/playtest-ux-2026-12-01/android-artifacts.json).
Die installierbare APK liegt lokal unter
`build/distributions/DEAD-BUTTON-1.1.0-playtest.apk`; die zugehörige ZIP enthält
dieselbe APK und eine kurze Installationsanleitung. ZIP-Integrität und SHA-256
der entpackten APK wurden geprüft. Ein Telefon-Download dieser neuen ZIP wurde
nicht getestet.

## Native Prüfung und Review

Die finale Profile-APK wurde mit `adb install --no-streaming -r` erfolgreich
auf einem Software-Emulator installiert: Android **7.0 / API 24**, x86_64,
**480×800**, System-/Light-Theme. `am start -W` bestätigte den Activity-Start.
Das ist eine begrenzte Smoke-Umgebung ohne KVM, keine Performanceabnahme.

Der erste Storyraum wurde durch native Touchereignisse gewonnen: STARTEN,
Countdown, PAUSE wählen, hervorgehobenes Tor antippen, Ziel erreichen.
Androids einzeln gestartete `input tap`-Prozesse verzögerten zunächst das Timing;
ein Monkey-Skript bündelte Start und Werkzeugwahl anschließend in einem Prozess.
Die Zielwahl hielt die Welt sichtbar an. Der anschließende Objekt-Tap erfolgte
ohne Zeitdruck. Dies war keine gesäte Sieg-Fixture.

Die gespeicherten Einstellungen zeigen `tempo: calm`, `first_contact` abgeschlossen
und `level_02` freigeschaltet. WEITER öffnete tatsächlich **02 · Erst öffnen**.
Nach Force-Stop und erneutem Start zeigte die Levelauswahl den erhaltenen
Abschluss. Die native Prüfung der separaten Replay-/LEVELS-Erfolgsbuttons und
der Android-System-Zurück-Navigation ist nicht bestätigt; hierfür werden die
bestandenen Widgettests nicht als Gerätebeleg ausgegeben.
[Native Screenshots](qa/playtest-ux-2026-12-01/native/),
[Touch-Skript](qa/playtest-ux-2026-12-01/native-touch.script) und
[ausgelesener Spielstand](qa/playtest-ux-2026-12-01/preferences-after-touch-win.xml).

Ein unabhängiger Code-Review fand keine wesentliche Regression. Zwei kleine
Befunde wurden behoben: die unpassende Ankündigung eines nächsten Raums am
Story-Ende und die fehlende tatsächliche LEVELS-Navigation im zugehörigen Test.
Die anschließende Bildprüfung von Home, Bereit, Zielwahl und Erfolg bei 480×800
fand keine sichtbaren Mängel. Daraus werden weder TalkBack- noch Dark-/Daily-
oder Großschrift-Geräteprüfungen abgeleitet; diese Fälle sind automatisiert geprüft.

## Grenzen

Physische Android-Abnahme, flüssiges Rendering, Audio/Haptik/TalkBack und
16-KB-Laufzeit bleiben offen. Die Produktionssignierung, Play-Console-Schritte
und die übrigen Inhaber-Gates aus der [1.1-Checkliste](release/1.1/checklist.md)
bleiben erforderlich. Kein Merge oder Store-Release wurde ausgeführt.
Dies ist ein geprüfter Testkandidat, keine uneingeschränkte Releasefreigabe.
