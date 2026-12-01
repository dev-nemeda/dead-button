# Spieltest-Feedback: klare Erfolgsaktionen

## Grundlage

Die bestehende Version 1.1 auf `feat/generation-1.1` enthält bereits die
PULSE-Simulation, 20 Storyräume, INFINITE und DAILY. Countdown (3 Sekunden),
ruhiges Standardtempo (70 %) und angehaltene Zeit bei der Zielwahl sind
implementiert und besitzen Regressionstests.

## Entscheidung

Die vorhandenen Tempo- und Zielwahlhilfen bleiben bestehen. Die 20 Storyräume
und der g1-Generator bleiben bytegleich. Gültige alternative Lösungen werden
weiter zugelassen; künstliche Werkzeugverbote ersetzen kein verständliches
Rätsel. Einstiegsräume vermitteln ihre Hauptidee über Einführung und Budget.

Die Erfolgsbedienung folgt dem konkreten Handyfeedback:

- WEITER ersetzt an der Position des Neustarts die dominante Aktion und
  öffnet den nächsten Story-/INFINITE-Raum.
- LEVELS übernimmt die bisherige Weiter-Position als tonale Rückkehraktion.
- Erneutspielen bleibt als getrennte Textaktion erreichbar, nicht als
  benachbartes Neustart-Icon.
- Nach Erfolg werden die deaktivierten Werkzeugbuttons ausgeblendet.
- Nach dem letzten Storyraum und einer DAILY-Aufgabe ist LEVELS die
  Hauptaktion; es wird kein nicht verfügbares Folgerätsel angeboten.
- Während der Generierung bleiben die vorhandenen Schutzmechanismen gegen
  Doppeltippen und verspätete Navigation erhalten. LEVELS bleibt erreichbar.

Das bestehende Material-3-System, Light/Dark, mindestens 48 dp Touch-Ziele,
große Schrift, Systemleisten und Querformat bleiben erhalten. Keine neue
Abhängigkeit, keine Änderung an Physik, Speicherung oder Produktionssignierung.

## Prüfung

Verhaltenstests prüfen die Position der Erfolgsaktionen, den tatsächlichen
Levelwechsel, LEVELS und Erneutspielen, den DAILY-/Story-Endfall sowie kleine
Ansichten mit Schriftfaktor 1.8. Bestehende Countdown-, Tempo- und Zielwahltests
laufen mit. Vor Übergabe: Formatierung, Analyze, gesamte Suite, 1000-Kandidaten-
Messung, Archivprüfung und verfügbare Android-Prüfungen. Änderungen als eigener
PR gegen den bestehenden 1.1-Branch; keine Veröffentlichung oder Produktionssignierung.
