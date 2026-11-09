# DEAD BUTTON 0.1.0 – Technischer Entwurf

Der detaillierte Auftrag ist die Umsetzungsvorgabe; technische Detailentscheidungen
werden hier festgehalten. Es wird direkt im vorhandenen Checkout gearbeitet.

## Architektur und Abwägung

Ein reiner Dart-Kern statt Regeln in Flame-Komponenten ermöglicht reproduzierbare
Tests ohne UI. Flame übernimmt ausschließlich Zeitschritt-Zufuhr und Rendering.
Ein zusätzlicher State-Management-/Routing-Stack ist für vier Screens unnötig;
ChangeNotifier und Navigator reichen aus. SharedPreferences speichert kleine,
versionierte JSON-Snapshots. Audioplayers spielt ausschließlich lokale WAV-Assets.

Module: app/navigation, design, game/engine, game/simulation, game/objects,
game/tools, levels, progress, settings, audio, storage. UI hängt vom Kern ab,
der Kern kennt weder Flutter noch Flame. Leveldaten tragen Schema, Quelle und
optionale Seed-/Generator-Metadaten. Es existiert nur eine echte Leveldefinition.

## Simulation und Testszene

60 feste Ticks/s; ganzzahlige Wegstrecke und Koordinaten. Ein Akkumulator behält
Teil-Ticks, statt Zeit pro Frame abzuschneiden. Eingaben werden am nächsten Tick
angewandt und als tickgebundene Befehle replaybar. PULSE folgt einem orthogonalen
Polygonzug; eine dreieckförmig bewegte Barriere kreuzt ihn. PAUSE hält nur deren
lokale Uhr an. Gesweepte Kreis-Rechteck-Kollisionen verhindern Tunneling.
Erfolg/Kollision stoppen den Lauf; Neustart leert Zustand und Befehlswarteschlange.
Hintergrundzeit wird nicht nachgeholt. Reduced Motion betrifft dekorative Bewegung,
nicht das Puzzle oder seine Zeitbasis.

## Lokale Daten und Audio

Einstellungen und absolvierte Level lokal mit Schema 1. Defekte/unbekannte Daten
werden sicher geladen; zukünftige Schemata nicht still überschrieben. Schreibzugriffe
werden serialisiert, Fehler sichtbar und erneut speicherbar. Musik, Effekte und
Haptik sind getrennt schaltbar. Alle Audioassets sind lokal und selbst erstellt.

## Abnahme

Determinismus bei verschiedenen Framegrößen, Sieg/Fehlschlag, Neustart,
tickgebundene Eingaben, Geometrievalidierung, Persistenz, Themes, Navigation,
alle Einstellungen und kleine/große Layouts automatisch prüfen. Analyze, Tests
und Android-Build tatsächlich ausführen, wenn SDK/Netzwerk verfügbar sind.
Reale Android-Gerätetests bleiben offen, bis ein Gerät getestet wurde.
