# Android-Build und Signierungsübergabe

## Identität und Version

Der Eigentümer hat `ch.nemeda.deadbutton` als finale Application-ID festgelegt.
Sie ist der Standard für Builds und Release-Prüfungen. Vor dem ersten Play-Upload
muss ihre Verfügbarkeit in der Play Console geprüft werden. Paketnamen sind
eindeutig und dauerhaft; nach Veröffentlichung darf die Update-Identität nicht wechseln.
Quelle: [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en), abgerufen 2026-11-09.

Die öffentliche Identität kann über `DEAD_BUTTON_APPLICATION_ID` oder die
Gradle-Eigenschaft `deadButtonApplicationId` gesetzt werden. Die Gradle-Eigenschaft
hat Vorrang. Beispiel für eine bereits vom Eigentümer festgelegte Identität:

```sh
DEAD_BUTTON_APPLICATION_ID=ch.nemeda.deadbutton flutter build appbundle --release
```

Der Kotlin-Namespace bleibt `dev.nemeda.deadbutton`; die Manifest-Activity nennt
`dev.nemeda.deadbutton.MainActivity` vollständig. Eine abweichende applicationId
verändert dadurch nicht den Namen der tatsächlich vorhandenen Activity.
Der Besitzer muss Start und Updates mit seiner finalen Identität prüfen.

VersionName und VersionCode kommen aus `pubspec.yaml` über Flutter. Für diese
Fassung ist `1.1.0+110` vorgesehen. Laut Inhaber gibt es noch keine Play-Veröffentlichung.
Die aktuelle [1.1-Checkliste](1.1/checklist.md) ergänzt diese Anleitung.
Vor jedem Upload einen höheren, bisher unbenutzten VersionCode
wählen und den gebauten Wert nachweisen; `--build-name`/`--build-number` können
den Quellwert überschreiben. `compileSdk` und `targetSdk` sind explizit **36**;
`minSdk` und NDK folgen der gepinnten Flutter-Version. Die tatsächlichen Werte
müssen im gebauten Release bestätigt werden, siehe [target-api.md](target-api.md).

## AGP-9-/Flutter-Kompatibilität

Flutter 3.47.9 liest an einigen Stellen noch Legacy-Android-DSL-Typen. Mit dem
AGP-9-Standard `android.newDsl=true` scheiterte die tatsächliche Konfiguration
beim Cast auf `AbstractAppExtension`. Deshalb ist `android.newDsl=false` explizit
gesetzt. Dies entspricht Flutters gepinntem `DisableNewDslMigration` und seiner
Android-Vorlage. Die dadurch ausgelöste AGP-Deprecation-Warnung wird nicht
unterdrückt; vor AGP 10 muss diese Kompatibilität neu geprüft werden.

`android.builtInKotlin=true` bleibt bewusst explizit: Die App sowie die gepinnten
Android-Plugins wenden keinen separaten `kotlin-android`-Plugin an und verwenden
AGP 9s Kotlin-Unterstützung. Flutter 3.47 unterstützt diese Kombination, sobald
App und Plugins migriert sind. Ohne expliziten Wert würde Flutters
`DisableBuiltInKotlinMigration` stattdessen `false` ergänzen. Die Plugin-Kombination
muss beim tatsächlichen Build und bei Dependency-Updates weiter geprüft werden.

Quellen, abgerufen 2026-11-09:

- [Flutter: Migrate to built-in Kotlin](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin), Seitenstand 2026-08-20.
- [AGP 9 release notes](https://developer.android.com/build/releases/agp-9-0-0-release-notes#android-gradle-plugin-changed-dsl), Seitenstand 2026-11-05 UTC.
- Gepinnter Flutter-Quellcode, Tag 3.47.9 / Revision `c197ca5199e9ee5661e865596c9c07294dfab51c`: [DisableNewDslMigration](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_tools/lib/src/android/migrations/disable_new_dsl_migration.dart), [DisableBuiltInKotlinMigration](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_tools/lib/src/android/migrations/disable_built_in_kotlin_migration.dart), [Android-Vorlage](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_tools/templates/app/android.tmpl/gradle.properties.tmpl).

## Offline- und Manifestgrenze

Das Hauptmanifest fordert kein INTERNET an. Nur Debug-/Profile-Overlays erlauben
Flutters Entwicklungsverbindung; sie sind kein Release-Nachweis. Plugins können
eigene Manifest-Einträge beitragen, deshalb muss das **zusammengeführte Release-
Manifest** geprüft werden. Der Release-Check erlaubt VIBRATE sowie ausschließlich
die deklarierte eigene AndroidX-Receiver-Berechtigung mit Signatur-Schutzstufe.
Nur der konkrete ProfileInstallReceiver darf zusätzlich exportiert sein, wenn
er durch die Plattformberechtigung DUMP geschützt ist. DUMP wird nicht angefordert.
Andere Permissions, exportierte Komponenten und Debug-/Testflags werden abgewiesen.
Neue legitime Anforderungen zunächst fachlich prüfen, statt sie pauschal freizugeben.

`allowBackup=false`, `fullBackupContent=false` und explizite Android-12+-Ausschlüsse
für Cloud-Backup und Geräteübertragung schützen lokale Einstellungen, Fortschritt
und Sitzung vor appseitig konfiguriertem Backup. Hersteller behandeln den
Backup-Schalter bei Geräteübertragung teilweise unterschiedlich; deshalb sind
beide Transportarten explizit ausgeschlossen. Quelle:
[Back up user data with Auto Backup](https://developer.android.com/identity/data/autobackup),
abgerufen 2026-11-09. Keine umfassende Aussage über eigenständige Datenverarbeitung
des Betriebssystems daraus ableiten.

## Unsigniertes Review-Bundle

Ohne die unten genannten Signierungsvariablen bleibt der Release-Build
unsigniert. Es gibt keinen Debug-Key-Fallback und keine automatische Suche nach
`android/key.properties`. Vor einem unsignierten Build dürfen im Prozess keine
`DEAD_BUTTON_*`-Signierungswerte gesetzt sein; Teilkonfigurationen brechen ab.
Die Flutter-/Android-Werkzeuge und Abhängigkeiten müssen vorher eingerichtet sein.

```sh
flutter pub get
flutter build appbundle --release
python3 tool/verify_release.py --aab build/app/outputs/bundle/release/app-release.aab
```

Der AAB-Pfad ist der erwartete Flutter-Standardpfad und muss nach dem Build
tatsächlich existieren. Ein unsigniertes AAB ist ein Review-Artefakt: Es ist
weder direkt installierbar noch als Play-Upload verwendbar. Der Python-Check
prüft ZIP-Struktur, Integrität und das Fehlen von JAR-Signaturdateien; er ersetzt
keine Bundle-Validierung. Mit einer separat bezogenen, geprüften offiziellen
[bundletool-Version](https://github.com/google/bundletool/releases):

```sh
java -jar "$BUNDLETOOL_JAR" validate --bundle=build/app/outputs/bundle/release/app-release.aab
java -jar "$BUNDLETOOL_JAR" dump manifest --bundle=build/app/outputs/bundle/release/app-release.aab --module=base > /tmp/dead-button-release-manifest.xml
python3 tool/verify_release.py --application-id ch.nemeda.deadbutton --merged-manifest /tmp/dead-button-release-manifest.xml --aab build/app/outputs/bundle/release/app-release.aab
sha256sum build/app/outputs/bundle/release/app-release.aab
```

`BUNDLETOOL_JAR` ist ein lokaler Pfad zu einem zuvor auf Herkunft/Version/Hash
geprüften Werkzeug, kein im Repository enthaltener Download. Bundletool darf bei
diesen Befehlen keine Schlüssel erzeugen oder verwenden. Ein alternativ geprüftes
XML aus `processReleaseMainManifest` muss eindeutig aus dem aktuellen Release-Build
stammen. Ein Quellmanifest oder eine Debug-Variante ist dafür kein Ersatz.
Der Python-Check erwartet standardmäßig VersionName `1.0.0` und VersionCode `100`;
bewusste spätere Änderungen über `--version`/`--version-code` mitgeben. Ob ein
VersionCode in Play Console noch unbenutzt ist, muss der Eigentümer separat prüfen.

## Signierung: separater Auftrag des Eigentümers

Das aktuelle Mandat umfasst **keine** Produktionssignierung. Erst ein gesonderter
ausdrücklicher Auftrag des Eigentümers erlaubt die folgenden Einstellungen.
Es werden hier weder Keystores noch Dummy-/Testschlüssel bereitgestellt.

Die Konfiguration akzeptiert ausschließlich explizite Umgebungswerte oder eine
explizite externe Properties-Datei. Datei **und** Keystore müssen absolute,
existierende Pfade außerhalb des Repositorys sein; Symlinks werden aufgelöst.
Ein ignorierter Pfad innerhalb des Repositorys ist ebenfalls verboten.

| Eingabe | Bedeutung |
| --- | --- |
| `DEAD_BUTTON_RELEASE_SIGNING_AUTHORIZED` | Muss nach Eigentümerfreigabe exakt `I_AUTHORIZE_RELEASE_SIGNING` sein. Credentials allein erlauben keine Signierung. |
| `DEAD_BUTTON_SIGNING_PROPERTIES` | Absoluter Pfad zu einer externen Java-Properties-Datei mit exakt den vier unten genannten Eigenschaften. |
| alternativ: `DEAD_BUTTON_KEYSTORE` | Absoluter externer Pfad zum vorhandenen, vom Eigentümer verwalteten Upload-Keystore. |
| `DEAD_BUTTON_STORE_PASSWORD` | Explizit aus der sicheren Umgebung bereitgestelltes Keystore-Passwort. |
| `DEAD_BUTTON_KEY_ALIAS` | Alias des bestätigten Upload-Schlüssels. |
| `DEAD_BUTTON_KEY_PASSWORD` | Explizit bereitgestelltes Schlüsselpasswort. |

Die externe Properties-Datei enthält genau `storeFile`, `storePassword`,
`keyAlias`, `keyPassword`; Werte werden hier absichtlich nicht als Muster
abgelegt. `storeFile` muss auch dort ein absoluter externer Pfad sein.
Datei- und direkte Credential-Variablen dürfen nicht gemischt werden. Java-Properties-
Escaping beachten; Geheimnisse weder in Shell-History, Logs, Tickets noch Chat
kopieren. Lokale restriktive Dateirechte und einen geeigneten Secret-Store nutzen.

Fehlende Autorisierung, unvollständige Werte, Repository-Pfade, `debug.keystore`
oder Alias `androiddebugkey` führen zum Abbruch. Diese Namensprüfung kann nicht
beweisen, dass ein anders benannter Schlüssel produktiv ist: Der Eigentümer
muss Zertifikat-Fingerabdruck, Upload-Zertifikat in Play Console und Key-Herkunft
unabhängig abgleichen. Die Anwendung darf nie mit einem Test-/Debug-Schlüssel
veröffentlicht werden. Keine Kennwörter als `-P`-Argumente weiterreichen.

Nach separat autorisiertem Signieren das AAB mit `jarsigner -verify -verbose -certs`
prüfen: eine erfolgreiche Signaturbestätigung beobachten, nicht nur den Exitcode
(ein unsigniertes JAR kann ohne Prozessfehler gemeldet werden). Mit
`keytool -printcert -jarfile <upload.aab>` das öffentliche Zertifikat lesen und
seinen SHA-256-Fingerabdruck mit dem erwarteten Upload-Zertifikat in Play Console
vergleichen. Dabei wird kein Keystore geöffnet oder Schlüssel erzeugt.
`verify_release.py --aab` ist bewusst für **unsignierte**
Review-Bundles gedacht und lehnt signierte Upload-Artefakte ab. Identität,
Version, Merge-Manifest und Hash eines neu signierten Builds erneut prüfen.
Ein signierter Build erteilt keine Erlaubnis zum Upload oder Veröffentlichen.

## Play App Signing

Neue Apps nutzen Play App Signing mit Android App Bundles. Google verwaltet den
App-Signaturschlüssel für ausgelieferte APKs; der Eigentümer schützt den separaten
Upload-Schlüssel für das hochgeladene AAB. Die Zertifikate haben unterschiedliche
Aufgaben. Upload-Key-Reset und App-Signing-Key-Upgrade sind unterschiedliche
Vorgänge. Die Auswahl, Schlüsselverwaltung, Backups und Wiederherstellungsrechte
bleiben beim Eigentümer; dieser Auftrag trifft oder vollzieht sie nicht.

Offizielle Anleitung: [Sign your app](https://developer.android.com/studio/publish/app-signing),
Seitenstand 2026-03-06 UTC, abgerufen 2026-11-09.
