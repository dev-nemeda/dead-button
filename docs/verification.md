# Prüfbericht · DEAD BUTTON 1.0.0 / Phase 2

Historischer Bericht. Aktuelle 1.1-Ergebnisse: [verification-1.1.md](verification-1.1.md).

Stand: 2026-11-09. Dieser Bericht trennt ausgeführte Prüfungen von offenen
Abnahmekriterien. Der Phase-1-Bericht liegt unverändert im Archiv.
Die folgenden Phase-2-Buildnachweise entstanden mit der damaligen vorläufigen
ID `dev.nemeda.deadbutton`. Der Inhaber hat anschließend `ch.nemeda.deadbutton`
als finale ID festgelegt. Neue Prüfungen dazu stehen im [Nachtrag](#nachtrag-finale-application-id);
historische Artefakt-Hashes werden nicht nachträglich umgedeutet.

## Tatsächlich ausgeführt

| Bereich | Beobachtetes Ergebnis |
| --- | --- |
| Phase-1-Basis | Flutter 3.47.9 / Dart 3.13.7 aktiviert, Abhängigkeiten aufgelöst, Lockdatei erzeugt. Analyze ohne Befunde; nach Korrektur lokalisierter Back-/Material-Übergangs-Testannahmen 25/25 Tests bestanden. |
| Integrierte Flutter-Suite | Final 188 Tests bestanden, Exit 0, mit Coverage. Enthält 125 Kampagnen-Prüfungen sowie Unit-/Widget-Tests einschließlich der abschließenden Persistenzregressionen. |
| Kampagne | Alle 20 dokumentierten Lösungen erreichen das echte Ziel über PulseSimulation. Ohne Eingriff oder beim Weglassen jeder dokumentierten Aktion scheitern sie. Einzelne/gemeinsame ±12-Tick-Verschiebungen und sämtliche Mischungen früher/später Grenzzeitpunkte bestanden. Finale: 5 Objekte, 8 erforderliche Aktionen, 940 Ticks. |
| Domain | PAUSE exakt 180 Ticks, tatsächliche REWIND-Historie bis 120 Ticks auch über RESET/PAUSE, Objekt-RESET, Kosten/Konflikte/ungültige Ziele, 30/60/120 Hz und lange Frames, Swept-Kollisionen, Snapshot-Historie und Befehle geprüft. |
| Speichern | Schema 1→2, Einstellungen, Freischaltung, aktueller Level, Session-Wiederherstellung ohne Nachholzeit, Schreibfehler/Wiederholen, unbekannte IDs und Schutz zukünftiger Schemata geprüft. Zusätzlich: verspätete Routen-Callbacks, gleiche Level mit neuem Sitzungstoken, Fortschrittsreset, Wiederholungen abgeschlossener Levels und terminale Snapshots. |
| Widgets | Native Drag-/Tap-Ziele, nur Tippen, 48-dp-Treffflächen, überlappende Ziele, fortgesetzter Lauf, tatsächliche WEITER-Navigation, Erfolg/Fehlschlag, Themes und 320×568/568×320/1200×800 mit Schriftfaktor 1.8 geprüft. Kleine Spielansichten zusätzlich mit 24 dp Systemleisten oben und unten. |
| Analyze / Format | Finaler Lauf: keine Probleme, Exit 0. Formatprüfung von lib, test und optionalem Renderhelper: 39 Dateien, keine Änderungen. |
| Release-Pythonchecks | 24 Tests bestanden, Exit 0: 21 Manifest-/Bundle-/Store-Gate-Tests plus 3 ELF-Prüfungen mit kontrollierten XML-/ZIP-/ELF-Eingaben. |
| Gradle-Konfiguration | Echtes :app:help Exit 0. Target/Compile 36, Min 24, Application-ID dev.nemeda.deadbutton, signingConfig=null. 7 Fälle ohne Schlüssel geprüft; beabsichtigte Ablehnungen mit Exit 1, alternative ID unsigniert erfolgreich. |
| Debug-APK | Finaler echter x86_64-Debug-Build erfolgreich, 12,1 s. aapt2 bestätigt DEAD BUTTON, Version 1.0.0, Code 100, Min 24, Target 36. Debug hat INTERNET für Flutter-Entwicklung. |
| Release-AAB | Finaler echter unsignierter Release-Build erfolgreich, 45,8 s, 50,4 MB. Datei build/app/outputs/bundle/release/app-release.aab; nach allen Dart-/UI-/Reviewkorrekturen neu gebaut. |
| Release-Manifest | Sowohl aktuelle Merge-Ausgabe als auch direkt per bundletool aus diesem AAB gelesene XML geprüft: Version 1.0.0, Code 100, Target 36, kein INTERNET, kein debug/testOnly, Backup/Transfer ausgeschlossen, korrekte Launcher-ID und Komponenten. |
| bundletool | Offizielles bundletool 1.18.3 geladen, SHA256 gegen GitHub-Release-Digest geprüft: a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29. validate des echten AAB: Exit 0. |
| 16 KB statisch | Alle 8 ARM64-/x86_64-Bibliotheken geprüft. libapp/libflutter PT_LOAD 65536, libdartjni/libdatastore_shared_counter 16384; kongruente Offsets. Exit 0. Bundle-Konfiguration bestätigt enabled=true und PAGE_ALIGNMENT_16K. Kein Nachweis für Laufzeit, ausgelieferte APK-ZIP-Ausrichtung oder GNU_RELRO. |
| Headless Gestaltungsprüfung | Optionaler Renderhelper: 7/7 Fälle erfolgreich, Ausgaben betrachtet. Start Hell/Dunkel, Spiel, große Schrift, Levels, Einstellungen, Tablet. Keine Android-/Store-Aufnahmen und kein Gerätenachweis. |
| Assets/Store | Originale lokale WAVs, Android-XML/Ressourcen, JSON, DE/EN-Textgrenzen und sichtbar markierte SVG-Vorlagen geprüft. Keine Bilder als echte Spiel-Screenshots ausgegeben. |

Die tatsächliche Release-Merge-Ausgabe enthält die AndroidX-eigene, nur per
App-Signatur gewährte DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION sowie den
ProfileInstallReceiver, dessen exportierter Aufruf durch die Plattformberechtigung
android.permission.DUMP geschützt ist. Der Checker lehnte diese zunächst zu breit
ab; zwei gezielte rote/grüne Regressionstests erlauben ausschließlich diese eng
abgegrenzten Schutzfälle. Ungeschützte Receiver, normale/fremde Permissions und
INTERNET bleiben abgewiesen. DUMP wird nicht von der App angefordert.

Beim direkten Auslesen des AAB stellte bundletool die Signatur-Schutzstufe als
`0x00000002` statt `signature` dar. Dieser zusätzliche Gate-Lauf scheiterte zuerst
korrekt an der unbekannten Darstellung. Ein roter/grüner Regressionstest erlaubt
nun exakt dieselbe Schutzstufe in beiden beobachteten Darstellungen. Weitere
Tests weisen numerisch schwächere oder anders kombinierte Stufen weiterhin ab.
Danach bestanden sowohl Merge-XML- als auch AAB-Manifest-Gate.

## Reproduzierbare finale Prüfungen

```sh
dart format --output=none --set-exit-if-changed lib test tool/render_review.dart
flutter analyze --no-pub
flutter test --no-pub --coverage
python3 -m unittest discover -s tool -p 'test_*.py'
flutter build apk --debug --target-platform android-x64 --no-pub
flutter build appbundle --release --no-pub
```

Alle oben genannten finalen Befehle endeten mit Exit 0. Zusätzlich ausgeführt:
`verify_release.py` mit aktuellem Merge-Manifest und AAB; mit `bundletool dump
manifest` aus genau diesem AAB erneut geprüft; `bundletool validate`, `dump config`
und `check_elf_alignment.py` erfolgreich. Bundletool 1.18.3 stammt aus dem oben
genannten geprüften offiziellen Release. `flutter test tool/render_review.dart`
bestand separat und zählt nicht zu den 188 regulären Tests.

| Artefakt | Bytes | SHA-256 |
| --- | ---: | --- |
| app-debug.apk, x86_64, Debug | 93918519 | `70bb1cb128e2ce29e8c1ae3bbbcc4a8c716948e62983cfc467cc2288874594a4` |
| app-release.aab, unsigniert | 50447237 | `c3a9da00555081e4837db63d05c9e3768ba3f84dc324e71635f124cea1ebe6d9` |

Die Artefakte liegen unter `build/app/outputs/` und sind keine Git-Quelldateien.
Die CI-Konfiguration erzeugt eigene Artefakte; ein späterer CI-Build kann andere
Hashes haben und muss anhand seiner eigenen Ausgaben beurteilt werden.
Der [Draft-PR #1](https://github.com/dev-nemeda/dead-button/pull/1) enthält den
Phase-2-Stand vor dem nachfolgenden App-ID-Nachtrag. Der ID-Nachtrag ist bislang
im lokalen Entwurf gespeichert. Remote-Läufe und deren eigene Ergebnisse sind unter
[GitHub Actions](https://github.com/dev-nemeda/dead-button/actions?query=branch%3Afeat%2Frelease-1.0)
einsehbar; die obigen lokalen Ergebnisse werden daraus nicht abgeleitet.

## Diagnostizierte Build-Voraussetzungen

- Flutter-Paketcache und XDG-Konfiguration benötigten beschreibbare Workspace-Pfade.
- Flutter Analyze benötigte .dartServer; der erfolgreiche Analyselauf verwendete
  eine genehmigte Kommandoeskalation für diesen normalen Benutzer-Cache.
- Java-Downloads benötigten geerbte JVM-Proxy-Properties plus Plattform-CA-Trust.
  TLS und Prüfsummen blieben stets aktiv.
- Flutter3.47.9/AGP9.1 erforderte die offiziell vorgesehenen DSL-/Kotlin-Flags.
- Das zuerst vorhandene Java21 war nur eine Runtime. TemurinJDK21.0.13+9 inklusive
  javac wurde mit offizieller SHA256 verifiziert und im Workspace installiert.
- Gradle installierte NDK28.2.13676358, SDK35 für Plugins und CMake3.22.1 über den SDK-Manager.

## Native Android-Prüfung: konkreter externer Blocker

Kein /dev/kvm, keine vmx-/svm-Hardwarebeschleunigung. Zwei offizielle API36-
x86_64-Images wurden mit Softwarebeschleunigung tatsächlich gestartet:

1. Standard/AOSP r02 auf Emulator37.2.13: SystemUI-ANR, danach Framework-Watchdog.
2. Schlankes AOSP-ATD r01: boot_completed kurz1, danach Dienste-Neustart; APK-
   Installation scheiterte mit `cmd: Can't find service: package`.

Der Boot-Flag allein wurde nicht als Bereitschaft gewertet. **Null bestätigte
App-Starts, null native App-Screenshots und keine bestandene Android-Lifecycle- oder
Performanceabnahme.** SDK/AVDs/Startskripte und Fehlernachweise wurden unter
/workspace/scratch/dead-button-tools erhalten; nur eigene Emulatorprozesse gestoppt.
Ein beschleunigter Emulator oder physisches Android-Gerät wird benötigt.
Erzeugte headless Flutter-Widget-Renderings dienen nur der Designprüfung und sind
keine Android-Gerätebilder, keine Store-Screenshots und kein 60-FPS-Nachweis.

## Noch offene Release-Abnahme

- Verfügbarkeit der finalen Application-ID `ch.nemeda.deadbutton` und einen
  unbenutzten Play-versionCode vor Upload bestätigen.
- Betreiber-/Kontaktangaben und öffentliche Datenschutz-URL vervollständigen.
- Produktive Upload-Signierung ausdrücklich autorisieren; externe Schlüssel nutzen,
  Play App Signing einrichten und Zertifikats-/Console-Prüfung durchführen.
- Signierten Release auf realen/beschleunigten Geräten prüfen: Stumm/Offline,
  Audio/Haptik, Unterbrechung/Prozesstod, Systemleisten/Cutouts, Back, große Schrift,
  20 Levels, 16-KB-Laufzeit und 60 FPS auf geeigneter Hardware.
- Echte Store-Screenshots/Grafiken, Data-Safety-/Altersfreigabe-/Zielgruppen-Angaben,
  interne Tests und Play-Console-Voraussetzungen abschließen.

**Nicht zur Veröffentlichung freigegeben.** Kein Produktivschlüssel erzeugt oder
verwendet, kein Store-Upload, kein Merge und keine Cloud-Veröffentlichung ausgeführt.

## Letzte UI-Regressionsprüfung

Die ursprüngliche Weltbeschriftung schrumpfte auf schmalen Szenen. Ein Rastertest
schlug mit 8 statt erwarteten mindestens 12 Schriftpixel-Zeilen fehl. START/ZIEL und
Objektbezeichnungen werden jetzt nach Wiederherstellung der Canvas-Transformation
in Bildschirmkoordinaten mit Material-labelMedium (mindestens 12 sp), System-
TextScaler und gemessenen, innerhalb der Szene gehaltenen Textboxen gezeichnet.
Die Szene-/Kollisions-/Touch-Geometrie bleibt unverändert. Die abschließende
Suite nach allen Korrekturen bestand 188 Tests; Analyze und Formatprüfung bestanden.

Der unabhängige Abschlussreview fand zwei Persistenzfehler. Regressionen
reproduzierten verspätetes Überschreiben beim Levelübergang und verlorene
Wiederholungen abgeschlossener Räume. Sitzungstokens und statusbasierte Speicherung
beheben beide Fälle. Die ergänzende Systemleistenprüfung reproduzierte einen
43-Pixel-Überlauf im kleinen Querformat; scrollbar angeordnete seitliche Controls
beheben ihn. Details: [Review und Korrekturen](review.md).

Native Einzelnachweise: [Bericht](qa/native-report.md),
[maschinelle Fakten](qa/native-result.json). Der darin genannte APK-Hash bezieht
sich auf den tatsächlich versuchten Installationsstand vor der reinen
Beschriftungskorrektur, nicht auf spätere Buildartefakte.

## Nachtrag: finale Application-ID

Der Inhaber hat `ch.nemeda.deadbutton` als finale Application-ID festgelegt.
Android-Konfiguration und Release-CLI verwenden diese ID nun standardmäßig.
Der vollständig qualifizierte Launcher bleibt `dev.nemeda.deadbutton.MainActivity`;
die Installationsidentität ist unabhängig vom Kotlin-Namespace. Historische
Build-/Gerätenachweise oben behalten ihre ursprüngliche Identität und Hashes.

Erneut ausgeführte Prüfungen nach der Änderung:

| Prüfung | Tatsächliches Ergebnis |
| --- | --- |
| Release-Regressionen | Zwei neue CLI-Tests zunächst rot: finale ID abgelehnt, alte ID akzeptiert. Nach Änderung des Standards bestehen alle 26 Python-Tests; die alte ID wird ohne explizite Abweichung zurückgewiesen. |
| Flutter | `flutter analyze --no-pub`: keine Befunde, Exit 0. `flutter test --no-pub`: 188 Tests erfolgreich, Exit 0. Formatprüfung von lib/test: 38 Dateien, keine Änderungen. |
| Release-AAB | Neu gebaut, unsigniert, Version 1.0.0/100. Erster Aufruf meldete „Built“, das Ausführungswerkzeug jedoch Exit 1; deshalb nicht als bestandener Prozess gewertet. Ein unveränderter Kontrolllauf mit ausdrücklich erfasstem Prozesscode bestand mit Exit 0 (1,789 s). |
| Tatsächliche Identität | Merge-Manifest und per bundletool aus dem AAB ausgelesenes Manifest bestätigen `ch.nemeda.deadbutton`, Target 36 und Min 24. Beide Manifest-/Bundle-Gates bestanden, kein INTERNET im Release. |
| Bundletool / ELF | SHA256 des vorhandenen offiziellen bundletool 1.18.3 erneut geprüft; `validate` Exit 0. Unsignierte ZIP-Struktur und alle 8 nativen 64-Bit-PT_LOAD-Ausrichtungen bestanden. Kein neuer Laufzeitnachweis. |
| Debug-APK | `flutter build apk --debug --target-platform android-x64 --no-pub`: Exit 0, 3,3 s. aapt2 bestätigt `ch.nemeda.deadbutton`, DEAD BUTTON, Version 1.0.0/100, Min 24 und Target 36. Für x86_64-Tests gebaut; kein Gerätetest ausgeführt. |

Aktuelle, lokal erzeugte Artefakte nach der ID-Festlegung:

| Artefakt | Bytes | SHA-256 |
| --- | ---: | --- |
| build/app/outputs/flutter-apk/app-debug.apk | 72615756 | `633317eeb4a4f09adc578a465f35bf9c861c8d7c2e4d944b4d70d32864a6673e` |
| build/app/outputs/bundle/release/app-release.aab, unsigniert | 50447237 | `c1a40aa96250d962f8ce4f2fdab6143c3c2aaa4eeae191d481a38d6c82e51d3b` |

Play-Console-Verfügbarkeit, öffentliche Betreiberangaben, native Abnahme und
Produktionssignierung bleiben offen. Keine Veröffentlichung, Signierung eines
Produktivartefakts oder Aktualisierung des GitHub-PRs für diesen Nachtrag ausgeführt.
