# Release-Vorbereitung · tatsächlicher Prüfstand

Stand: **2026-11-09 UTC**. Diese Datei dokumentiert die Prüfungen am
Android-/Store-Teilumfang. Projektweite Flutter-Ergebnisse werden separat
dokumentiert; hier werden sie nicht aus anderen Prüfungen abgeleitet. Spätere
integrierte App-Builds gehören in den [Projektprüfstand](../verification.md).

| Ausgeführte Prüfung | Beobachtetes Ergebnis |
| --- | --- |
| Offizielle Play-/Android-/Flutter-Quellen per `curl -fsSL --max-time 25` mit geerbtem Proxy/CA und aktivem TLS | Die verwendeten Policy-/Store-Seiten und AGP-/Flutter-Kompatibilitätsquellen erfolgreich geladen, jeweils Exit **0**. URLs/Quellendaten stehen in den Fachdateien. |
| Erster Lauf der 16 Release-Checker-Tests vor Implementierung | Exit **1**, alle 16 erwartungsgemäß rot: Release-Verifier fehlt. Keine Android-Werkzeuge oder Schlüssel verwendet. |
| `python3 -m unittest discover -s tool -p test_verify_release.py` nach Implementierung | **17 Tests bestanden**, Exit **0**. Prüft echte XML-/ZIP-Eingaben einschließlich Internet-Permission, SDK-spezifischer Permission, fremder Export-Komponente, Target 35, fehlendem SDK, ID-/Versionsabweichung einschließlich falschem positivem VersionCode, relativer Activity, Backup-/Debugflags, defekten XML-/ZIP-Eingaben und Signaturdateien im unsignierten Gate. |
| `python3 tool/verify_release.py` | Exit **0**: Quellmanifest, explizite Backup-/Transfer-Ausschlüsse, DE/EN-Längen und markierte SVG-Abmessungen geprüft. Fehlendes Merge-Manifest/AAB und fehlende native Abnahme werden in der Ausgabe ausdrücklich als ungeprüft gemeldet. |
| `python3 -m py_compile tool/verify_release.py tool/test_verify_release.py` | Exit **0**. |
| Android Build Tools 36.0.0 `aapt2 compile --dir android/app/src/main/res` | Exit **0**, Ausgabe nur nach `/tmp/dead-button-release-resources.zip`. |
| `aapt2 link` gegen SDK 36, Ressourcen-ZIP und temporäres Ressourcen-Manifest | Exit **0**. Temporär Paketname und `android.app.Application` gesetzt, Min 24 / Target 36 als explizite Link-Eingabe. **Kein Flutter-/App-APK-Build und kein Beleg für das tatsächliche minSdk**; die Datei enthält nur den Ressourcencheck und liegt außerhalb des Repositorys. |
| `git diff --check` | Exit **0** zum Prüfzeitpunkt. |
| Relative Links in den Release-/Store-Markdown-Dateien auf existierende lokale Ziele geprüft | **11 Links**, Exit **0**. |

Die deutsche Kurzbeschreibung war im ersten Quellcheck mit 83 Zeichen zu lang;
der Check schlug korrekt mit Exit 1 fehl. Sie wurde auf 74 Zeichen gekürzt und
der komplette Quellcheck danach erfolgreich wiederholt. Englisch: 77 Zeichen.
Titel jeweils 11, Vollbeschreibung Deutsch 1.320 / Englisch 1.191 Zeichen.
Die englische Beschreibung weist ausdrücklich auf die deutsche Spieloberfläche hin.
Der zusätzliche VersionCode-Test scheiterte zunächst korrekt bei positivem, aber
falschem Code 99 (Exit **1**, ein Fehler von 17). Nach exakter Prüfung auf den
beabsichtigten Code 100 bestehen alle 17 Tests. `--version` und `--version-code`
erlauben eine bewusste Anpassung für spätere Fassungen.

## Gradle und tatsächliche Artefakte

Der erste Konfigurationsversuch `./gradlew :app:help --console=plain` endete beim
Wrapper-Download mit `java.net.ConnectException: Connection refused`, Exit **1**,
also **vor** Auswertung der App-Konfiguration. Java übernimmt die geerbten
`HTTP_PROXY`-/`HTTPS_PROXY`-Variablen nicht automatisch als JVM-Proxy-Properties.
Ein anschließender Versuch mit daraus abgeleiteten Prozess-Properties konnte
die gepinnte Gradle-9.3.1-Distribution erfolgreich laden; TLS und der im Wrapper
gepinnte Distributions-SHA-256 blieben aktiv.

Die folgenden Konfigurationsblocker wurden tatsächlich beobachtet und behoben:

- AGP 9s neuer DSL-Standard führte beim Flutter-Plugin zum Cast-Fehler auf
  `AbstractAppExtension`. `android.newDsl=false` ist nun explizit gesetzt;
  `android.builtInKotlin=true` bewahrt die von App und gepinnten Plugins
  unterstützte Kotlin-Konfiguration vor Flutters Legacy-Migration.
- Der neue Signing-Helper brauchte explizite `File`-/`Properties`-Imports, weil
  Gradles `java`-Extension gleichnamige Konstruktor-Ausdrücke überschattete.
- Die vorhandene Java-21.0.13-Installation enthielt nur eine Runtime. Gradle
  meldete fehlende `JAVA_COMPILER`-Fähigkeiten. Ein vollständiges Temurin-JDK
  **21.0.13+9** wurde ausschließlich im Workspace installiert. Offizielle
  [Adoptium-Metadaten](https://api.adoptium.net/v3/assets/latest/21/hotspot?architecture=x64&image_type=jdk&os=linux&vendor=eclipse)
  lieferten den SHA-256 für das
  [Release-Archiv](https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13%2B9/OpenJDK21U-jdk_x64_linux_hotspot_21.0.13_9.tar.gz):
  `d7f5d5cf865a2902b70ff549b97586a7d3f234e016f041ab447ea740c7d66d1c`.
  Vor Extraktion erfolgreich verglichen, Installer-Skript Exit **0**.
  `java --version` und `javac --version` melden 21.0.13.

Die vom SDK-Manager angeforderte NDK-Version **28.2.13676358** wurde als vollständig
installiert gemeldet. Java nutzt den vorhandenen System-CA-Truststore weiter;
eine Workspace-`user.home`-Einstellung verhindert den zuvor beobachteten
Schreibversuch des Legacy-SDK-Metrikcodes im schreibgeschützten Benutzerverzeichnis.
Keine Systemverzeichnisse oder Flutter-SDK-Quelldateien geändert. AGP-Legacy-DSL-
Deprecations und ein SDK-XML-v3/v4-Hinweis wurden beobachtet, nicht ausgeblendet.

Danach war `:app:help --console=plain` mit einem temporären Read-only-Init-Probe
**BUILD SUCCESSFUL**, Exit **0**. Beobachtete Gradle-Konfiguration:
`applicationId=dev.nemeda.deadbutton`, `compileSdk=android-36`, `targetSdk=36`,
`minSdk=24`, Release-`signingConfig=null`. Direktes Gradle zeigte zu diesem
Zeitpunkt die Flutter-Fallback-Version `1.0` / Code `1`, **keinen** finalen
1.0.0-Build. Der anschließende Flutter-Build muss `1.0.0+100` aus `pubspec.yaml`
übernehmen; nur das daraus gebaute Manifest kann dies nachweisen.

Sieben automatisierte, echte Gradle-Konfigurationsfälle wurden anschließend
ausschließlich mit `:app:help --offline` geprüft (Gesamt-Runner Exit **0**):

| Testeingabe | Tatsächliches Ergebnis |
| --- | --- |
| Partieller Alias ohne Autorisierung | Exit **1**, erwarteter Autorisierungsfehler. |
| Falscher Autorisierungswert | Exit **1**, erwarteter Autorisierungsfehler. |
| Synthetische Testautorisierung ohne Credential-Material | Exit **1**, unvollständige Signierungsumgebung abgelehnt. |
| Repository-interne Properties-Datei | Exit **1**, externer Pfad verlangt. |
| Externer Symlink auf Repository-Properties | Exit **1**, kanonischer Repository-Pfad abgelehnt. |
| Ungültiger applicationId mit Leerzeichen | Exit **1**, Identitätsprüfung abgelehnt. |
| `org.example.deadbuttonreview` als alternative öffentliche Identität | Exit **0**, Probe bestätigt alternative ID, Target 36 und weiterhin unsignierten Release. |

Die Tests entfernten Signierungswerte aus ihrer jeweiligen Prozessumgebung und
verwendeten keine Credentials, keine Keystores und keine Signing-/Build-Tasks.
Die synthetischen Autorisierungswerte prüfen nur den Abbruch vor vorhandener
Signierung; sie stellen keine Eigentümerfreigabe zur Produktionssignierung dar.

Zum Abschluss dieses Android-/Store-Teilumfangs wurden **kein** Flutter-APK/AAB-Build, kein
Merge-Manifest eines echten Release-Artefakts, keine kryptografische Upload-
Signaturprüfung, keine Bundletool-/16-KB-Laufzeitprüfung, keine native Geräteabnahme
und keine Console-/Store-Aktion als abgeschlossen beobachtet.

Keine Keystores/Schlüssel erzeugt, keine Produktionssignierung ausgeführt, keine
native Store-Aufnahme erstellt und keine Vorlagen als Screenshots ausgegeben.
Die Signierungszweige und finale Store-Tauglichkeit müssen anhand der
[Checkliste](checklist.md) weiter geprüft werden. Ein positiver Quellcheck ist
ausdrücklich keine Veröffentlichungsfreigabe.

## Nachtrag: integrierter Abschlussstand

Nach diesem abgegrenzten Teilreview baute und prüfte die Integration die echte
Debug-APK und das unsignierte Release-AAB. Vor der finalen ID-Festlegung bestand
die Suite aus 188 Flutter- und 24 Python-Tests; beide Manifestdarstellungen, bundletool und statische
PT_LOAD-Ausrichtung wurden geprüft. Aktuelle Artefakt-Hashes und alle weiterhin
offenen Geräte-/Inhaberfreigaben stehen im maßgeblichen
[Projektprüfbericht](../verification.md).
Der spätere ID-Nachtrag zu `ch.nemeda.deadbutton` dokumentiert dort die erneuten
Prüfungen und die auf 26 erweiterten Python-Tests.
