# Prüfbericht · DEAD BUTTON1.0.0 / Phase2

Stand:2026-11-09. Dieser Bericht trennt ausgeführte Prüfungen von offenen
Abnahmekriterien. Der Phase-1-Bericht liegt unverändert im Archiv.

## Tatsächlich ausgeführt

| Bereich | Beobachtetes Ergebnis |
| --- | --- |
| Phase-1-Basis | Flutter3.47.9 / Dart3.13.7 aktiviert, Abhängigkeiten aufgelöst, Lockdatei erzeugt. Analyze ohne Befunde; nach Korrektur lokalisierter Back-/Material-Übergangs-Testannahmen25/25Tests bestanden. |
| Integrierte Flutter-Suite | Zuletzt181Tests bestanden, Exit0. Enthält125Kampagnen-Prüfungen und Unit-/Widget-Tests. Ein späterer gezielter Resume-Notify-Regressionslauf bestand6/6; die finale Suite inklusive Textskalierungsprüfung bestand181Tests. |
| Kampagne | Alle20dokumentierten Lösungen erreichen das echte Ziel über PulseSimulation. Ohne Eingriff oder beim Weglassen jeder dokumentierten Aktion scheitern sie. Einzelne/gemeinsame ±12Tick-Verschiebungen und sämtliche Mischungen früher/später Grenzzeitpunkte bestanden. Finale:5Objekte,8erforderliche Aktionen,940Ticks. |
| Domain | PAUSE exakt180Ticks, tatsächliche REWIND-Historie bis120Ticks auch über RESET/PAUSE, Objekt-RESET, Kosten/Konflikte/ungültige Ziele,30/60/120Hz und lange Frames, Swept-Kollisionen, Snapshot-Historie und Befehle geprüft. |
| Speichern | Schema1→2, Einstellungen, Freischaltung, aktueller Level, Session-Wiederherstellung ohne Nachholzeit, Schreibfehler/Wiederholen, unbekannte IDs und Schutz zukünftiger Schemata geprüft. |
| Widgets | Native Drag-/Tap-Ziele, nur Tippen,48dp-Treffflächen, überlappende Ziele, fortgesetzter Lauf, Erfolg/Fehlschlag, Themes und320×568/568×320/1200×800 mit Schriftfaktor1.8 geprüft. |
| Analyze | Integrierter Lauf: keine Probleme. Formatter ausgeführt; letzte Annotation-Prüfung: Analyze ohne Befunde und Formatierung ohne Änderungen. |
| Release-Pythonchecks |22Tests bestanden, Exit0:19Manifest-/Bundle-/Store-Gate-Tests plus3ELF-Prüfungen mit echten kontrollierten XML-/ZIP-/ELF-Eingaben. |
| Gradle-Konfiguration | Echtes :app:help Exit0. Target/Compile36, Min24, Application-ID dev.nemeda.deadbutton, signingConfig=null.7No-Key-Guard-Fälle geprüft; beabsichtigte Ablehnungen mit Exit1, alternative ID unsigniert erfolgreich. |
| Debug-APK | Echter x86_64-Debug-Build erfolgreich; erster Build282,7s, erneuter integrierter Build11,7s. aapt2 bestätigt Name DEAD BUTTON, Version1.0.0, Code100, Min24, Target36. Debug hat INTERNET für Flutter-Entwicklung. |
| Release-AAB | Echter unsignierter Release-Build erfolgreich,120,0s,50,4MB. Datei build/app/outputs/bundle/release/app-release.aab. Erstbuild vor der Annotation-Korrektur; finaler inkrementeller Build wird erneut geprüft. |
| Release-Manifest | Aktuelle Merge-Ausgabe geprüft: Version1.0.0, Code100, Target36, kein INTERNET, kein debug/testOnly, Backup/Transfer ausgeschlossen, korrekte Launcher-ID und Komponenten. |
| bundletool | Offizielles bundletool1.18.3 geladen, SHA256 gegen GitHub-Release-Digest geprüft: a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29. validate des echten AAB: Exit0. |
| 16KB statisch | Alle8ARM64-/x86_64-Bibliotheken geprüft. libapp/libflutter PT_LOAD65536, libdartjni/libdatastore_shared_counter16384; kongruente Offsets. Exit0. Kein16KB-Laufzeitnachweis. |
| Assets/Store | Originale lokale WAVs, Android-XML/Ressourcen, JSON, DE/EN-Textgrenzen und sichtbar markierte SVG-Vorlagen geprüft. Keine Bilder als echte Spiel-Screenshots ausgegeben. |

Die tatsächliche Release-Merge-Ausgabe enthält die AndroidX-eigene, nur per
App-Signatur gewährte DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION sowie den
ProfileInstallReceiver, dessen exportierter Aufruf durch die Plattformberechtigung
android.permission.DUMP geschützt ist. Der Checker lehnte diese zunächst zu breit
ab; zwei gezielte rote/grüne Regressionstests erlauben ausschließlich diese eng
abgegrenzten Schutzfälle. Ungeschützte Receiver, normale/fremde Permissions und
INTERNET bleiben abgewiesen. DUMP wird nicht von der App angefordert.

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
Geplante headless Flutter-Widget-Renderings dienen nur der Designprüfung und sind
keine Android-Gerätebilder, keine Store-Screenshots und kein60FPS-Nachweis.

## Noch offene Release-Abnahme

- Endgültige Application-ID und neuer, unbenutzter Play-versionCode vom Inhaber bestätigen.
- Betreiber-/Kontaktangaben und öffentliche Datenschutz-URL vervollständigen.
- Produktive Upload-Signierung ausdrücklich autorisieren; externe Schlüssel nutzen,
  Play App Signing einrichten und Zertifikats-/Console-Prüfung durchführen.
- Signierten Release auf realen/beschleunigten Geräten prüfen: Stumm/Offline,
  Audio/Haptik, Unterbrechung/Prozesstod, Systemleisten/Cutouts, Back, große Schrift,
 20Levels,16KB-Laufzeit und60FPS auf geeigneter Hardware.
- Echte Store-Screenshots/Grafiken, Data-Safety-/Altersfreigabe-/Zielgruppen-Angaben,
  interne Tests und Play-Console-Voraussetzungen abschließen.

**Nicht zur Veröffentlichung freigegeben.** Kein Produktivschlüssel erzeugt oder
verwendet, kein Store-Upload, kein Merge und keine Cloud-Veröffentlichung ausgeführt.

## Letzte UI-Regressionsprüfung

Die ursprüngliche Weltbeschriftung schrumpfte auf schmalen Szenen. Ein Rastertest
schlug mit8statt erwarteten mindestens12Schriftpixel-Zeilen fehl. START/ZIEL und
Objektbezeichnungen werden jetzt nach Wiederherstellung der Canvas-Transformation
in Bildschirmkoordinaten mit Material-labelMedium (mindestens12sp), System-
TextScaler und gemessenen, innerhalb der Szene gehaltenen Textboxen gezeichnet.
Die Szene-/Kollisions-/Touch-Geometrie bleibt unverändert.181Flutter-Tests,
Analyze und Formatprüfung nach dieser Änderung erfolgreich.

Native Einzelnachweise: [Bericht](qa/native-report.md),
[maschinelle Fakten](qa/native-result.json). Der darin genannte APK-Hash bezieht
sich auf den tatsächlich versuchten Installationsstand vor der reinen
Beschriftungskorrektur, nicht auf spätere Buildartefakte.
