# Phase2 Ausführungsstand

Plan: docs/superpowers/plans/2026-11-09-release-1.md

- Basis a9c5a6c unverändert wiedergefunden; Branch feat/release-1.0 darauf aufgebaut.
- Neue Umgebung unrestricted/enforced. Flutter3.47.9/Dart3.13.7 erfolgreich aktiviert;
  PUB_CACHE und XDG_CONFIG_HOME liegen unter /workspace/scratch/dead-button-tools.
- Baseline-Analyze: keine Probleme (Exit0). Baseline-Tests zunächst21bestanden/4fehlgeschlagen:
  lokalisierter Back-Button vom englischen Testhelper nicht gefunden; nach dessen
  Korrektur noch1zu kurzer Material-Übergang. Beide Testannahmen korrigiert.
- Baseline nach Korrekturen: **25/25Tests bestanden**, vollständige Suite, Exit0.
- Lockdatei erzeugt. Dart-Formatter ausgeführt.
- AndroidSDK36/Java21 vorhanden. ADB benötigt schreibbares ~/.android; Sandbox-
  Doctor-Geräteprüfung scheitert daran. Analyse benötigt ebenfalls ~/.dartServer;
  die erfolgreiche Analyze-Prüfung lief mit genehmigter Sandbox-Eskalation.
- Schreibbereiche: Parent Kern/Storage/UI; Kampagnen-Agent nur JSON/Lösungsdoku/-tests;
  Release-Agent nur Android/Store/Release-Doku/-Checks. Kein Generator oder Publish.

- Domain erweitert, Werkzeug-/Snapshot-/Migrationsprüfungen erfolgreich.20handgebaute
  Levels:125Kampagnen-Tests erfolgreich; keine Aktion rein dekorativ.
- Integrierter Stand nach Annotation-Korrektur:181Flutter-Tests bestanden, Analyze
  ohne Befunde, Formatierung ohne Änderungen.22Python-Release-/ELF-Tests bestanden.
- Debug-APK und unsigniertesAAB real gebaut. bundletool validate Exit0; Manifest
  1.0.0/100/Target36, keine Internetanforderung imRelease.8native64Bit-Libs16KB-ausgerichtet.
- Native Abnahme extern blockiert:2Softwareimages ohneKVM instabil vor Appstart.
  NullAppstarts/-screenshots/-Lifecycleprüfungen; Details docs/qa/.
- UI final eingefroren; optionale headlessWidget-Renderings werden klar als solche
  erzeugt. Nächste Schritte: unabhängiger Code-/Visual-Review, finale inkrementelle
  Builds/Prüfungen, Prüfbericht aktualisieren, PR alsDraft pushen/erstellen.
