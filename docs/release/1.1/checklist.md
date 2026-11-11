# Release-Checkliste · 1.1.0+110

Stand: **2026-11-10 UTC**. Abgehakte Punkte betreffen ausschließlich tatsächlich
ausgeführte Prüfungen dieses Teilumfangs. Leere Kästchen sind offene Nachweise,
keine vermuteten Fehler. Laut Inhaber gibt es noch keine veröffentlichte
Play-Fassung. Keine Produktionssignierung, kein Upload und kein Rollout wurden
durch diese Vorbereitung beauftragt oder ausgeführt.

## Quellen und lokale Release-Gates

- [x] Offizielle aktuelle Anforderungen per HTTPS geprüft: mobile Einreichungen
  benötigen API 36. Quellen und Abrufstand in [requirements.md](requirements.md).
- [x] Versionzeile auf `1.1.0+110`, Verifier-Standard auf `1.1.0` / `110` gesetzt;
  finale ID-Erwartung bleibt `ch.nemeda.deadbutton`.
- [x] 27 Verifier-Tests und gesamte Python-Suite mit 30 Tests bestanden.
- [x] Quellmanifest-/Backup-/Store-Längen-/Template-Check bestanden;
  nicht gelieferte Build-Artefakte werden ausdrücklich als ungeprüft gemeldet.
- [x] Storydatei-Hash erneut als
  `8fca1559f913e1fa28d4b9f0bf80139f5b73a107568353a5b2e26c6493d51e8b`
  beobachtet.
- [x] DE/EN-Release-Notes vorbereitet, jeweils unter 500 Unicode-Zeichen.
- [x] CI-Aufruf für 1000 Kandidaten und Upload von `build/reports/` vorbereitet.
- [x] [Integrierten 1.1-Prüfbericht](../../verification-1.1.md) abgleichen: Formatierung, Analyze,
  vollständige Flutter-Suite, Python-Suite und deren tatsächliche Ausgaben.
- [x] Tatsächlichen 1000er-Generator-/Solver-Lauf prüfen: gezählte Kandidaten,
  akzeptierte/verworfene Aufgaben, Ablehnungsgründe, Laufzeit, Schwierigkeit,
  Werkzeugfolgen, Wiederholungen und Lösungsaudit dokumentieren. Weder Anzahl
  noch Erfolgsquote aus dem CI-Befehl ableiten.
- [x] Alle 366 Daily-Einträge und Fallbacks mit derselben produktiven Simulation
  prüfen; Katalog, Seed, Generator-/Konfigurationsversion archivieren.
- [x] Legacy-Story-Snapshots, bestehende Spielstände/Einstellungen und getrennten
  Modespeicher einschließlich beschädigter/zukünftiger Daten nachweisen.

## Aktuelle Android-Artefakte

- [x] Installierbare Profile-Test-APK und unsigniertes Release-AAB aus dem finalen 1.1-Stand erfolgreich
  bauen. Vorher vorhandene Signierungswerte im Build-Prozess ausschließen;
  keine Debug-Signierung als Produktionssignierung verwenden.
- [x] Herkunft, Toolversionen, Builddatum und SHA-256 des tatsächlichen AAB sichern.
- [x] Bundletool-Validierung und Manifest-Dump aus genau diesem AAB prüfen.
- [x] Aktuelles Merge-Manifest und AAB gegen die Standards prüfen:

  ```sh
  python3 tool/verify_release.py --merged-manifest build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml --aab build/app/outputs/bundle/release/app-release.aab
  ```

  Erwartet: `ch.nemeda.deadbutton`, `1.1.0`, Code `110`, Target mindestens `36`,
  keine neue Netzwerk-/öffentliche Permission, ausgeschaltete Backups und keine
  unerwarteten exportierten Komponenten. Nur die deklarierte paketbezogene
  AndroidX-Signatur-Permission und der konkret durch `android.permission.DUMP`
  geschützte `ProfileInstallReceiver` sind zusätzliche enge Ausnahmen; DUMP
  wird nicht als App-Permission angefordert.
- [x] Bundle-`PAGE_ALIGNMENT_16K`, 64-Bit-ELF-LOAD/GNU_RELRO und Test-APK-`zipalign`
  tatsächlich prüfen; statische Ergebnisse getrennt von Runtime dokumentieren.
- [ ] Erfolgreichen Lauf auf Android 16/API 36 sowie auf einem bestätigten
  16-KB-System (`adb shell getconf PAGE_SIZE` = `16384`) dokumentieren.

## Native Funktions- und Bedienabnahme

Frühere Software-Emulatorversuche scheiterten vor einem App-Start. Diese Sitzung
erreichte einen tatsächlichen begrenzten API36-Smoke einschließlich gesäter
1.0→1.1-Upgradefixture; Details im integrierten Prüfbericht. Das ersetzt keine
physische 1.1-Abnahme oder Messung der Bildrate.

- [ ] Offline-Kaltstart; alle 20 Story-Level; INFINITE-Start/Fortschritt/Replay;
  DAILY inklusive UTC-Tageswechsel, archivierter Tage und 366er-Wiederholung.
- [ ] Begrenzte Generierung, Timeout/Fehler/Fallback, Erneutversuchen und schnelle
  Navigation ohne Blockade oder veraltete Fortschrittsänderungen prüfen.
- [ ] PAUSE, REWIND und RESET einschließlich Rotation; tatsächliche Versuche,
  Sieg, gespeicherte Sitzung, Neustart und Fortsetzen prüfen.
- [ ] Hintergrund/Vordergrund, Prozessverlust, Audio, Haptik, Back-Navigation,
  Tablet/Telefon, kleine Displays, Landscape, Textskalierung, TalkBack,
  Dark/Light Theme und Reduce Motion prüfen.
- [ ] Spielstandreset für beide Speicherbereiche und Erhalt der Einstellungen
  nativ prüfen.
- [x] Sieben tatsächliche native Telefon-Aufnahmen des finalen App-Codes und
  fertige Icon-/Feature-PNGs bereitgestellt; [manuelle Übergabe](manual-handoff.md).
  Die visuelle Aufnahme ersetzt keine vollständige physische Geräteabnahme.

## Offene Inhaber-/Console-Schritte

- [ ] Finale Anbieter-/Kontaktangaben und Datenschutzdatum ausfüllen,
  1.1-Speicherumfang ergänzen, öffentliche Datenschutz-URL bereitstellen und
  die App-/Console-Angaben damit abgleichen.
- [ ] Store-Beschreibungen und echte Grafiken/Screenshots gegen 1.1 abgleichen;
  DE/EN-Release-Notes erst nach Funktionsabnahme übernehmen. Keine unbegrenzte
  Daily-Einzigartigkeit oder globale Wettbewerbsfairness bewerben.
- [ ] Kontotyp/-datum, ggf. 12-Tester-/14-Tage-Pflicht und Produktionszugang in
  Console prüfen; App-Zugriff ohne Konto, Ads-Erklärung, Inhaltsbewertung,
  Zielgruppe, Länder und Data safety vollständig und wahrheitsgemäß beantworten.
- [ ] VersionCode `110` vor einem ersten Upload in Console auf Verwendbarkeit
  prüfen. Die Inhaberaussage „keine Fassung veröffentlicht“ beweist nicht, dass
  noch kein Code in einem unveröffentlichten Track verwendet wurde.
- [ ] Separaten ausdrücklichen Auftrag zur Produktionssignierung einholen;
  extern verwalteten Upload-Schlüssel und erwarteten Zertifikat-Fingerabdruck
  unabhängig bestätigen. Die aktuelle Vorbereitung erzeugt/verwendet ihn nicht.
- [ ] Nach separat autorisiertem Signieren Signatur, Upload-Zertifikat,
  Identität/Version, Manifest und neuen Artefakt-Hash prüfen. `--aab` dieses
  Verifiers bleibt bewusst ein Gate für **unsignierte** Review-Artefakte.
- [ ] Erst nach eigenständigem Auftrag Upload/Testtrack durchführen, Pre-launch-
  Report prüfen und Befunde beheben; vor Produktion gesonderte Rollout-Freigabe.
