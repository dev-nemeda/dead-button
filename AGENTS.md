# Verbindliche Projektregeln

- DEAD BUTTON ist ein vollständig offline funktionierendes Android-Spiel. Flutter und Dart sind die Grundlage, Flame rendert die 2D-Szene.
- Material Design 3 konsequent für Navigation, Controls, Dialoge, Typografie, Farben und Zustände verwenden. Dark und Light Theme, Safe Areas, Textskalierung und mindestens 48 dp Touch-Ziele erhalten.
- Keine unnötigen Abhängigkeiten. Jede zusätzliche Bibliothek muss ein konkretes Problem lösen und mit der gepinnten stabilen Flutter-Version kompatibel sein.
- Keine geheimen Schlüssel, Passwörter, Tokens, Signierdateien oder lokalen SDK-Pfade im Repository. Keine Produktionssignierung mit Debug-Schlüsseln veröffentlichen.
- Keine Werbung, Monetarisierung, Tracking-SDKs oder Analyse-Telemetrie. Keine Cloud-, Netzwerk- oder Backendpflicht. Medien und Fonts lokal oder vom System beziehen.
- Spielregeln gehören ausschließlich in den reinen Dart-Domainkern, nicht in Widgets oder Flame-Komponenten. Simulation: exakt 60 Ticks pro Sekunde, ganzzahlige Weltkoordinaten, tickgebundene Eingaben. Keine Zufalls- oder Wallclock-Abhängigkeiten im Kern.
- Leveldaten versionieren. Generierte Level müssen künftig Seed und Generatorversion tragen. Noch keinen Generator und keine Sammlung von 20 Levels implementieren.
- Alle neuen Funktionen automatisiert testen. Simulations-, Persistenz- und Widget-Tests ergänzen; vor Übergabe Formatierung, `flutter analyze` und `flutter test` ausführen, sofern die Werkzeuge verfügbar sind.
- Keine fiktiven Testergebnisse oder unvollständigen Implementierungen als fertig ausgeben. Nicht ausgeführte Prüfungen und fehlende Geräte-/SDK-Voraussetzungen ausdrücklich dokumentieren.
- Lokale Änderungen erhalten. Im vorhandenen isolierten Checkout arbeiten; keinen zusätzlichen Git-Worktree anlegen, sofern nicht ausdrücklich verlangt.
- Kein Merge, Store-Release oder Veröffentlichen der Cloud-Umgebung ohne ausdrücklichen Auftrag. Änderungen als nachvollziehbaren PR vorbereiten.
