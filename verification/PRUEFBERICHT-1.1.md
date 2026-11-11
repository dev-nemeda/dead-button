# Prüfbericht · DEAD BUTTON 1.1.0+110

Stand: **2026-11-10 UTC**. Application-ID **ch.nemeda.deadbutton**.
Laut Inhaber ist noch keine Version in Play Console veröffentlicht. Die bisherige
lokale 1.0-Fassung ist die Kompatibilitätsbasis; eine frühere produktive Signierung
wird nicht unterstellt. Historische Ergebnisse bleiben in [verification.md](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/verification.md).

## Tatsächlich ausgeführt

| Prüfung | Ergebnis |
| --- | --- |
| Ausgangsbasis | 188 Flutter- und 26 Python-Tests vor der Erweiterung bestanden. Bestehende lokale ID-/Übergabeänderungen separat in 9137e54 erhalten. |
| Finale Formatierung | 65 Dart-Dateien einschließlich neuer CLI-Tools geprüft, keine Änderungen, Exit 0. |
| Finales `flutter analyze --no-pub` | Keine Befunde, Exit 0. Nach Review zunächst zwei reine Klammer-Stilhinweise; korrigiert und neu geprüft. |
| Finale Flutter-Suite | **643 Tests bestanden**, Exit 0, Coverage erzeugt; `flutter test --no-pub --coverage --concurrency=1 --reporter expanded`, etwa 61 s bei gleichzeitigem Android-Build. |
| Python-Suite | **30 Tests bestanden**, Exit 0; davon 27 Release-Gate- und 3 ELF-Tests. |
| Alle 20 Storyräume | Bestehende Lösungen, Fehlschläge ohne Eingriff, notwendige Aktionen und Mischungen der ±12-Tick-Grenzen weiterhin erfolgreich. Beide ursprünglichen Assets bytegleich. |
| Legacy-Snapshot | Literaler laufender 1.0-Snapshot (Level 18, Tick 249, Signatur 277345213) einschließlich Historie und geplantem REWIND unverändert wiederhergestellt und bis zum gleichen Sieg geprüft. |
| Rotation/Werkzeuge | 32 feste ganzzahlige Winkel; PAUSE, echte REWIND-Historie und RESET; Kapsel-/Bogen-Sweeps und kein Tunneling; Legacy-JSON-Signatur bleibt gleich. |
| Generator/Solver | Gleiche Seeds/Versionen/Parameter, verschiedene Mechaniken, valide Geometrie, Mindestaktionen, echte Lösungswiedergabe, Operationsbudget, ehrliche Abbruchstatus und Ähnlichkeitsfilter geprüft. |
| Archiv | Alle **366 Datensätze**: nomineller Sieg, Weglassen jeder Aktion führt zum Scheitern, alle gemischten ±12-Tick-Grenzen erfolgreich. Archivindex, 32 Fallbackpfade je Stufe, Hash und Versionsreplay geprüft. |
| Archiv-Neuberechnung | `dart run tool/build_generated_assets.dart --verify` Exit 0, alle Bytes identisch; 1029 Kandidaten, 366 aufgenommen, 428 ohne Rasterlösung, 235 ähnlich. Normaler Schreibaufruf verweigert Überschreiben mit Exit 64. |
| Modespeicher | Seeds/Definitionen/Lösungen, Versuche, Tagesdaten, Freischaltung, Replay, Checkpoints, Schreibfehler, Zukunftsschemata und alte Story-/Settings-Daten geprüft. Cache-/Index-Schreibmengen und stale Sitzungstokens begrenzt. |
| Servicegrenzen | Echter Isolate-Timeout beendet den Worker und seine Heartbeats; Fehler-/Exit-/Port-Cleanup, Fallback, fehlende Assets, erfolglose Suche und Wiederholen geprüft. |
| Bedienung/Lifecycle | 3-s-Countdown, Abbruch ohne Versuch, Wiederaufnahme ohne Nachholsprung, 70-%-Tempo bei 30/120 Render-FPS, stillstehende Zielwahl, Theme/Reduce Motion und Reset beider Speicherbereiche geprüft. |
| Navigation/UI | STORY/INFINITE/DAILY, Historie mit acht Zeilen je Seite, Next/Retry, aktive Routen bei verspäteten Ergebnissen, LEVELS ohne Stapelduplikate und UTC-Wechsel im Vordergrund geprüft. Kleine Ansichten 320×568/568×320, Schriftfaktor 1.8 und Systemleisten. |
| Unabhängiger Review | Keine kritischen, ein wichtiger und zwei kleine Befunde; alle in einem Korrekturdurchgang mit RED→GREEN-Regressionen behoben. [Reviewbericht](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/review-1.1.md). |

Die erste neue Story-Navigationsregression tippte zunächst einen außerhalb des
Viewports liegenden Tab an. Nach Korrektur der Testbedienung reproduzierte sie den
tatsächlichen Produktfehler. Das wird nicht als gültiges Produkt-RED mitgezählt.

Toolchain: Flutter **3.47.9**, Dart **3.13.7**, JDK **21.0.13+9**, SDK/Build Tools
**36 / 36.0.0**, NDK **28.2.13676358**, Gradle **9.3.1**, AGP **9.1.0**. Reiner
Domainkern ohne Flutter/Flame-Imports; unveränderte direkte Abhängigkeiten.

## Tatsächlicher Lauf mit 1’000 Kandidaten

Befehl: `dart run tool/generation_benchmark.dart --count 1000 --output build/reports/generation-benchmark.json`.
Rohdaten: [generation-benchmark-1.1.json](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/qa/generation-benchmark-1.1.json).

| Metrik | Beobachtet |
| --- | --- |
| Kandidaten | **1000** |
| Freigegeben / verworfen | **393 / 607** |
| Ablehnung: keine Lösung im begrenzten Suchraster | **268**; kein Unlösbarkeitsbeweis |
| Ablehnung: ähnlich | **339** |
| Validierungsfehler freigegebener Lösungen | **0**; nomineller Lauf und gemeinsame frühe/späte Grenze im produktiven Kern |
| Verteilung | EINFACH **97**, MITTEL **89**, SCHWIERIG **140**, EXPERTE **67** |
| Generierung je Kandidat | Median **13,976 ms**, p 95 **57,973 ms**, Maximum **138,375 ms** |
| Solver je Kandidat | Median **13,841 ms**, p 95 **57,868 ms**, Maximum **136,960 ms**; Bestandteil der Generierungszeit, nicht addieren |
| Gesamtdauer | **18,809 s** |
| Simulationsschritte | **19.657.268** gesamt; maximal **71.206** pro Kandidat |

Wiederkehrende Werkzeugfolgen: PAUSE 97; RESET→REWIND 79; REWIND→RESET 61;
REWIND 65; PAUSE→PAUSE 24; PAUSE→RESET→REWIND 27;
PAUSE→PAUSE→REWIND→RESET 33; PAUSE→PAUSE→RESET→REWIND 7.
Nicht jede gleiche Folge ist eine neue Strategie. Der mechanische Vergleich
berücksichtigt zusätzlich Strecke, Phasen, Aktivierung, Rotation und Zeitpunkte.

Diese Zahlen stammen von Linux/Dart auf dem Cloud-Host (fünf gemeldete Prozessoren,
vier CPU-Quota). Sie sind **keine Android-Latenz- oder 60-FPS-Messung**. Der
1000er-Lauf ist eine separate Messung und nicht die Anzahl mitgelieferter Levels.

## Android-Build und statische Prüfung

Die [installierbare Test-APK](https://github.com/dev-nemeda/dead-button/raw/refs/heads/download/phone-test-1.1-2026-11-10/DEAD-BUTTON-1.1.0-phone-test.apk)
liegt im privaten GitHub-Downloadbranch. Tatsächlich erneut heruntergeladen:
HTTP 200, **72.381.151 Bytes**, SHA-256
`5030d01d190e21e17ddfb4178a86b85db2389ebb4039e637bd78256e5dff3b60`.
[Transfernachweis](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/qa/apk-download-1.1.json). Anmeldung mit berechtigtem GitHub-Konto erforderlich.

- Erfolgreich gebaut: universelle **Profile-Test-APK** für ARMv7, ARM64 und x86_64
  sowie **unsigniertes Release-AAB**. Die APK verwendet denselben externen
  Android-Debug-Testschlüssel wie die lokale 1.0-APK. Keine Produktionssignierung.
- Finale Größen, SHA-256, Quellstand und Testzertifikat:
  [android-artifacts-1.1.json](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/qa/android-artifacts-1.1.json).
- `aapt2`: DEAD BUTTON, ID ch.nemeda.deadbutton, Version 1.1.0, Code 110,
  Min 24, Target 36, alle drei ABIs. `apksigner verify`: V 2 gültig.
  Profil erlaubt INTERNET für Flutter-Werkzeuge und ist debuggable; das ist
  ein Testpaket und kein Play-Produktionspaket.
- Quellcheck, echtes Release-Merge-Manifest und direkt mit bundletool aus dem AAB
  gelesener Manifest durch `verify_release.py` bestanden. Release ohne INTERNET,
  debug/testOnly oder Backup/Transfer; enge paketbezogene AndroidX-Permission und
  DUMP-geschützter ProfileInstallReceiver wie in der Basis.
- bundletool **1.18.3**: `validate` Exit 0; Konfiguration `PAGE_ALIGNMENT_16 K`.
- Alle **acht 64-Bit-Bibliotheken** haben kongruente LOAD-Ausrichtung ≥16384.
  GNU_RELRO separat anhand echter Header geprüft: zwei App-Bibliotheken ohne RELRO,
  vier mit 16-KB-ausgerichtetem Ende, beide Flutter-Bibliotheken belegen den gesamten
  Rest ihres schreibbaren LOAD-Segments. Dies erfüllt die auf der offiziellen Seite
  beschriebenen statischen Alternativen. [Rohprüfung](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/qa/1.1-gnu-relro-evaluation.json).
- `zipalign -c -P 16 4` der finalen Profile-APK: Exit 0. Daraus folgt keine
  Prüfung der später von Play erzeugten Split-APKs oder 16-KB-Laufzeit.
- Alle 367 generierten JSON-Dateien (366 Blätter + Index) in **beiden** Artefakten
  bytegleich zum Quellarchiv; Story-Asset-SHA ebenfalls unverändert.

Die benötigten offiziellen Play-Quellen wurden tatsächlich abgerufen:
[Anforderungen/Datum](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/release/1.1/requirements.md). Target 36 ist gesetzt.
Es wurden kein Upload-Schlüssel erzeugt, kein Console-Upload, Store-/Cloud-Release
oder Merge ausgeführt. Ein erfolgreicher CI-Lauf wird aus der lokalen Prüfung
nicht abgeleitet; der Draft-PR zeigt seinen eigenen Actions-Status.

## Native Laufzeit: begrenzter Software-Emulator

API 36-AOSP-ATD ohne KVM/Hardwarebeschleunigung wurde diesmal tatsächlich bis zum
App-Start gebracht. Systemdienste blieben stabil; Telefon-/Medien-Framework-ANRs
traten unabhängig von der App auf. Das ist eine begrenzte Smoke-Umgebung.
`am start -W` meldete wegen der sehr langsamen Softwaredarstellung Timeout;
spätere echte Screenshots und die RESUMED-Activity belegen den sichtbaren Start.

Die 1.0-Test-APK wurde installiert, sichtbar gestartet und mit einer ausdrücklich
**gesäten Schema-2-Testfixture** versehen: Story Level 1 abgeschlossen, Level 2
freigeschaltet, Dunkel/Nur Tippen und Audio/Haptik aus. Das zusätzlich gesäte Feld
`tempo:original` war 1.0 noch unbekannt und wird nur von 1.1 verwendet. Die alte App
zeigte die Fixture tatsächlich an. Danach ersetzte 110 sie über `adb install -r`
ohne Deinstallation/Datenlöschung; die Legacy-Daten blieben vor und nach dem
sichtbaren 1.1-Start gleich. Das ist kein nativ erspielter Story-Sieg.

Der finale 45ff060-Build wurde ebenfalls installiert und sichtbar gestartet;
die gesäte Legacy-Fixture blieb gleich. Detailliertere Modus-/Settings- und
Resume-Beobachtungen stammen vom unmittelbar vorherigen 05c9206-Build.
Artefakthashes und konkrete Ergebnisse sind gesondert in [qa/native-1.1/README.md](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/qa/native-1.1/README.md) protokolliert. Das Gerät hatte 4096-Byte-Seiten. Keine Aussage
über physische Geräte, flüssiges Rendering oder vollständige Android-Abnahme
wird aus Installations-/Screenshot-Erfolg abgeleitet.

## Grenzen und verbleibende Veröffentlichungshindernisse

- g1 sucht systematisch in seiner Domäne unabhängiger Hindernisse mit einer Aktion
  pro Objekt. Kein vollständiger Solver für beliebig gekoppelte Welten; keine
  behauptete eindeutige Lösung. Timingtoleranz ist eine geprüfte Untergrenze.
- DAILY hat **366 zyklische Aufgaben**; INFINITE/Fallbacks können sich wiederholen.
  Kein manipulationssicherer Wettbewerb oder unbegrenzte strategische Einzigartigkeit.
- Physische Telefonabnahme, echtes 60-FPS-Profiling, Audio/Haptik/TalkBack und
  verifizierte **16-KB-Runtime** bleiben offen. Software-ATD ist kein Ersatz.
- Echte finale Storegrafiken/-Screenshots, Anbieter/Kontakt/Datenschutz-URL,
  Console-Formulare, ggf. vorgeschriebener Testtrack, produktive Upload-Signierung
  und Play-Abnahme benötigen die in der [Checkliste](https://github.com/dev-nemeda/dead-button/blob/dec8790697fdea440a772c3e65080ae22e68dc59/docs/release/1.1/checklist.md)
  beschriebenen Inhaberschritte. Code 110 vor erstem Upload auf Verwendbarkeit prüfen.

**Keine uneingeschränkte Releasefreigabe:** Die App und Prüfartefakte sind als
1.1-Testkandidat vorbereitet. Die wesentlichen nativen und Inhaber-Gates sind noch
nicht vollständig erfüllt. Keine Veröffentlichung wurde ausgeführt.
