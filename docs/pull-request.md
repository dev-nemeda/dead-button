# DEAD BUTTON1.0.0: vollständige Offline-Kampagne und Release-Vorbereitung

PULSE läuft automatisch; Spieler beeinflussen gezielt einzelne Objekte mit
PAUSE(3s), REWIND(echte2s-Historie) und RESET(Anfangszustand).20handgestaltete,
dokumentierte Levels in FREEZE/REWIND/RESET/COMBINE erweitern die bestehende
Flutter-/Flame-Architektur. Alle Lösungen werden vom tatsächlichen60Hz-Domainkern
inklusive Kosten und fairer Zeitfenster getestet; kein Generator enthalten.

Material3-Oberflächen mit nativen Drag-/Tap-Zielen,48dp-Treffflächen, Restzeitring,
Kapitel-Fortschritt, Snapshot-Wiederaufnahme, versionierter Speichermigration,
Steuerungsoptionen, lokalen Effekten und offline lesbarem Datenschutz.
Kostenlos, werbefrei, kein Tracking/Konto/Backend/IAP.

## Verifikation

- Integrierte Flutter-Suite zuletzt181Tests erfolgreich, Analyze sauber; letzte
  UI-/Review-Regressionsprüfungen im finalen Prüfbericht dokumentiert.
-125Kampagnen-Tests:20Lösungen, Nichtstun, ausgelassene Aktionen, Zeitfenster und
  kombinierte Grenzfälle.
-22Pythonchecks sowie echte Gradle-Konfiguration/Signierungs-Guards erfolgreich.
- Debug-APK und unsigniertes Release-AAB gebaut; offizielles bundletool validiert.
- Tatsächliches Release-Manifest, Version1.0.0/100, Target36 und statische16KB-
  Ausrichtung aller8 ARM64/x64-Bibliotheken geprüft.

## Veröffentlichung bleibt gesperrt

Beide Software-Android-Emulatoren scheiterten vor stabilem App-Start an Framework-
Watchdogs; **keine nativen App-/Geräte-/60FPS-Tests als bestanden behauptet**.
Ein beschleunigter Emulator/physisches Gerät ist Voraussetzung für die Abnahme.
Application-ID, öffentliche Betreiber-/Datenschutzangaben, echte Storebilder,
Console-/Data-Safety-Freigabe und explizit autorisierte Produktionssignierung sind
offen. Standard-AAB bleibt unsigniert; keine Debug-Schlüssel für Produktionsrelease.

Details: docs/verification.md, docs/levels.md, docs/release/checklist.md und store/README.md.
Bis zur nativen/inhaberbezogenen Abnahme als **Draft** behandeln. Kein Merge oder
Store-/Cloud-Publish Bestandteil dieses PRs.
