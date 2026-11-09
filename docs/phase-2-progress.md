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
