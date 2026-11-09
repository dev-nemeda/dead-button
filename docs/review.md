# Unabhängige Prüfung · Phase 2

Ein separater Reviewer prüfte den Stand `ea1dbe0` gegen den Phase-2-Auftrag:
Domain, Kampagne, UI-Anbindung, Persistenz, Tests, Android-Konfiguration und
Release-Schutz. Er änderte keine Dateien und führte keine Builds oder Gerätetests
aus. Der Phase-1-Bericht liegt im [Archiv](archive/phase-1-review.md).

## Befunde und Korrekturen

**Wichtig: ausgehende Routen konnten einen neuen Lauf überschreiben.**
`WEITER` öffnet die nächste Route vor dem Dispose des bisherigen Bildschirms.
Dessen später Checkpoint konnte den ausgewählten Level und gespeicherten Lauf
zurücksetzen. `AppController` akzeptiert jetzt nur Checkpoints des aktuellen
Levels und des zugehörigen Sitzungstokens. Auch gleichnamige Wiederholungen und
Callbacks nach einem Fortschrittsreset sind dadurch getrennt; verspätete
Abschluss-Callbacks werden ebenfalls verworfen.

**Wichtig: unterbrochene Wiederholungen abgeschlossener Räume gingen verloren.**
Nichtterminale `ready`-/`running`-Snapshots werden jetzt unabhängig vom bisherigen
Levelabschluss gespeichert und geladen. Ein erneuter Sieg entfernt den aktuellen
Lauf, ohne Abschlüsse oder Freischaltungen zu verlieren. Terminale Snapshots
werden nicht als fortsetzbarer Lauf angeboten.

Die neuen Regressionen reproduzierten beide Fehler vor der Korrektur. Danach
bestanden Controller-/Reload-Tests sowie die tatsächliche `WEITER`-Navigation
mit einem gestarteten nächsten Lauf während des ausgehenden Übergangs.

**Ergänzende Layoutprüfung:** Der Reviewer regte realistische Systemleisten in
kleinen Querformat-Tests an. Mit 24 dp oben/unten und Schriftfaktor 1,8 wurde ein
43-Pixel-Überlauf bestätigt. Die seitliche Steuerleiste scrollt nun bei fehlender
Höhe. Tests prüfen Erreichbarkeit von Erfolg, Start und allen mindestens 48 dp
hohen Werkzeugen innerhalb der Safe Area.

Die vollständige abschließende Flutter-Suite bestand mit **188 Tests**; Analyse
und Formatierung waren ohne Befunde. Die Korrekturen wurden durch Tests
verifiziert, nicht durch eine behauptete zweite unabhängige Reviewrunde.

## Gestaltungsprüfung und Grenzen

Sieben headless Flutter-Widget-Renderings wurden erzeugt und betrachtet:
Start in Hell/Dunkel, Spiel am Telefon, kleine Ansicht mit großer Schrift,
Levelübersicht, Einstellungen und Tablet-Spiel. Hierarchie und Beschriftungen
sind lesbar; auf 320 × 568 dp mit großer Schrift ist der eigentliche Raum klein.
Die dynamische Bedienbarkeit mehrerer bewegter Ziele bleibt auf Geräten zu prüfen.
Reproduktion: `flutter test tool/render_review.dart`; Ausgaben liegen ignoriert
unter `.impeccable/review/` und sind ausdrücklich keine Android-/Store-Screenshots.

Kein kritischer Befund und keine weiteren bestätigten Quellcodeprobleme im Review.
Native Startstabilität, Lifecycle/Prozessverlust, echte Gesten, Audio/Haptik,
60 FPS, 16-KB-Laufzeit, subjektive Kampagnenschwierigkeit und Play-Console-
Freigaben bleiben außerhalb dieses Quellcode-Reviews. Die Emulatorfehler vor
Installation sind keine nachgewiesenen App-Abstürze.

Der PR bleibt wegen der offenen nativen und Inhaberabnahme ein **Entwurf**.
Siehe [Prüfbericht](verification.md) und [Release-Checkliste](release/checklist.md).
