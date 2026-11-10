# DEAD BUTTON 1.0.0: Offline-Kampagne und Android-Release-Vorbereitung

PULSE läuft automatisch; Spieler beeinflussen gezielt einzelne Objekte mit
PAUSE (3 s), REWIND (echte 2-s-Historie) und RESET (Anfangszustand). 20 handgestaltete,
dokumentierte Levels in FREEZE/REWIND/RESET/COMBINE erweitern die bestehende
Flutter-/Flame-Architektur. Alle Lösungen werden vom tatsächlichen 60-Hz-Domainkern
inklusive Kosten und fairer Zeitfenster getestet; kein Generator enthalten.

Material-3-Oberflächen mit nativen Drag-/Tap-Zielen, 48-dp-Treffflächen, Restzeitring,
Kapitel-Fortschritt, Snapshot-Wiederaufnahme, versionierter Speichermigration,
Steuerungsoptionen, lokalen Effekten und offline lesbarem Datenschutz.
Kostenlos, werbefrei, kein Tracking/Konto/Backend/IAP.

## Verifikation

- Finale Flutter-Suite: **188 Tests erfolgreich**, Analyze und Formatprüfung sauber.
  Unabhängige Reviewbefunde zu Routen-Checkpoints und Levelwiederholungen behoben;
  Regressionen einschließlich WEITER-Navigation und realistischer Safe Area bestanden.
- 125 Kampagnen-Tests: 20 Lösungen, Nichtstun, ausgelassene Aktionen, Zeitfenster und
  kombinierte Grenzfälle.
- 26 Pythonchecks sowie echte Gradle-Konfiguration/Signierungs-Guards erfolgreich.
- Debug-APK und unsigniertes Release-AAB nach allen Codekorrekturen gebaut;
  offizielles bundletool validiert. Hashes im Prüfbericht dokumentiert.
- Merge-Manifest und aus dem AAB ausgelesenes Manifest geprüft: Version 1.0.0/100,
  finale ID `ch.nemeda.deadbutton`, Target 36, kein INTERNET.
  PAGE_ALIGNMENT_16K und statische PT_LOAD-Ausrichtung
  aller 8 ARM64/x64-Bibliotheken geprüft; kein 16-KB-Laufzeitnachweis.
- Sieben klar bezeichnete headless Widget-Renderings geprüft; keine nativen Screenshots.

## Veröffentlichung bleibt gesperrt

Beide Software-Android-Emulatoren scheiterten vor stabilem App-Start an Framework-
Watchdogs; **keine nativen App-/Geräte-/60FPS-Tests als bestanden behauptet**.
Ein beschleunigter Emulator/physisches Gerät ist Voraussetzung für die Abnahme.
Play-Console-Verfügbarkeit der finalen ID `ch.nemeda.deadbutton`,
öffentliche Betreiber-/Datenschutzangaben, echte Storebilder,
Console-/Data-Safety-Freigabe und explizit autorisierte Produktionssignierung sind
offen. Standard-AAB bleibt unsigniert; keine Debug-Schlüssel für Produktionsrelease.

Details: [Prüfbericht](https://github.com/dev-nemeda/dead-button/blob/feat/release-1.0/docs/verification.md),
[Lösungen](https://github.com/dev-nemeda/dead-button/blob/feat/release-1.0/docs/levels.md),
[Review](https://github.com/dev-nemeda/dead-button/blob/feat/release-1.0/docs/review.md),
[Release-Checkliste](https://github.com/dev-nemeda/dead-button/blob/feat/release-1.0/docs/release/checklist.md)
und [Store-Unterlagen](https://github.com/dev-nemeda/dead-button/blob/feat/release-1.0/store/README.md).
Bis zur nativen/inhaberbezogenen Abnahme als **Draft** behandeln. Kein Merge oder
Store-/Cloud-Publish Bestandteil dieses PRs.
