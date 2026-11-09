# Voraussetzungen für Phase 2

1. Zuerst die offenen Prüfungen in `verification.md` ausführen: Flutter installieren,
   `flutter pub get`, Lockdatei prüfen/committen, formatieren, Analyze, vollständige
   Tests und Debug-APK-Build. Kompilierungs- oder Testfehler vor neuen Mechaniken beheben.
2. Native Abnahme auf Telefon und Tablet/Emulator, inklusive Offline-Modus,
   Systemleisten, Textskalierung, Audio, Haptik und Lifecycle. Gerätetests sind offen.
3. Aktuellen PR nach bestandenen Checks prüfen und mergen; keine Branch-/Umgebungs-
   oder Store-Veröffentlichung stillschweigend voraussetzen.
4. REWIND-Spezifikation festlegen: Historienlänge, tickgebundene Eingaben,
   Snapshot-/Replay-Format, Werkzeug-Limits und Verhalten nach Erfolg/Kollision.
   Die unabhängige Simulation ist vorbereitet, REWIND noch nicht implementiert.
5. Fortschritts- und Freischaltregeln, Levelschwierigkeit und zusätzliche Objekttypen
   definieren. Die zwei gesperrten Vorschaukarten sind keine fertigen Levels.
6. Vor einem Generator: Daten-Schema und Kollisionsregeln erweitern, versionierte
   Generator-Metadaten nutzen, Seed-Reproduzierbarkeit und Lösbarkeit testen.
   Noch kein Generator und keine 20 Level in Phase 1.
7. Für spätere kommerzielle Veröffentlichung App-ID-Verfügbarkeit, Produktions-
   signierung, Play-Store-Anforderungen, Rechte an Assets und Gerätequalität klären.
   Keine Monetarisierung, Werbung, Tracking- oder Backendpflicht ergänzen.
