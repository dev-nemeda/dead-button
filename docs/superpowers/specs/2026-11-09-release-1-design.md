# DEAD BUTTON 1.0.0 · Phase 2

Die bestehende Flutter-/Flame-/Material-3-Architektur bleibt erhalten. Zuerst wird
die Phase-1-Basis tatsächlich analysiert und getestet. Der konkrete Phase-2-Auftrag
autorisiert die Umsetzung einschließlich 20 Levels; die alte Phase-1-Begrenzung
in AGENTS.md wird entsprechend aktualisiert. Kein Generator, Backend oder Tracking.

## Entscheidung und Module

Ein erweiterter reiner Dart-Kern verwaltet mehrere Objekte statt UI-gesteuerter
Einzelbarrieren. Jeder Level definiert Weg, Geometrie, Objektzyklen und Werkzeugbudget.
Flame rendert; Flutter stellt native Material-Touch-/Drag-Ziele, Semantics und Controls.
Dies erweitert die bewährte Trennung. Eine Physik-Engine oder ein neuer State-/Routing-
Stack würde Determinismus und Abhängigkeiten ohne erforderlichen Nutzen verändern.

## Werkzeugvertrag

60 Ticks/s. PAUSE friert ein Objekt exakt 180 Ticks ein. REWIND stellt einen
tatsächlich aufgezeichneten Objektzustand von bis zu 120 Ticks zuvor wieder her,
inklusive Bewegungsphase/Aktivierung (Richtung ist eine Funktion der Phase).
RESET stellt den initialen Objektzustand her. Beide versetzen das Objekt sofort;
der Teleport wird nicht als durchlaufene Kollisionsstrecke behandelt. Bewegung
beginnt im nächsten Tick erneut. PULSE und andere Objekte werden nie zurückgesetzt.
Aktive PAUSE oder zwei Befehle an dasselbe Objekt im selben Tick sperren weitere
Effekte. Abgewiesene Aktionen verbrauchen nichts. Budgets gehören zum Level.

Eingaben werden im nächsten Tick angewandt. Für unmittelbares Feedback werden
Auswahl, mögliche Ziele und reservierte Eingaben vor dem nächsten Frame angezeigt.
Ziehen und Tippen/Tippen sind beide standardmäßig verfügbar; „Nur Tippen“ schaltet
das Ziehen ab. Touch-Ziele werden in Bildschirmkoordinaten auf mindestens48dp
erweitert. Ein Funktionsring zeigt die PAUSE-Restzeit, unabhängig von Reduced Motion.

## Leveldaten, Zustände, Speichern

Level-Schema2 erweitert Schema1 kompatibel: mehrere `objects`, Werkzeugbudgets,
Kapitel/Nummer, Einführungstext und dokumentierte `solution` mit konkreten Tick-
Befehlen. Objektfelder: id,label,axis(vertical/horizontal),fixed,min,max,width,height,
halfPeriodTicks,initialPhase(default0),startAfterDistance(default0),allowedTools.
Die Distanz-Aktivierung ermöglicht voneinander abhängige Abläufe ohne Wallclock.
Alle20Räume werden explizit von Hand definiert; kein Laufzeit-/Zufallsgenerator.
Lösungstests laufen auf demselben PulseSimulation-Kern wie das Spiel. Ohne Eingriff
muss jeder Level scheitern. Zusätzliche Toleranztests prüfen faire Eingabezeitfenster.

Speicherschema2 migriert Schema1-Einstellungen/Fortschritt, speichert freigeschaltete
und absolvierte Level, zuletzt gewählten Level und einen pausierbaren Lauf inklusive
aufgezeichneter Objekthistorie. Serialisierte Schreibzugriffe und Schutz zukünftiger
Schemas bleiben erhalten. Hintergrund-/Navigation speichert und pausiert, kein
Nachholen versteckter Zeit. Spielstand-Reset verlangt einen Material-Bestätigungsdialog.

## Gestaltung und Release

Material-3-Rollen, vorhandene Palette, native Controls, Safe Areas, Roboto/Systemfont.
Kompakte obere Statusleiste, große höhenabhängige Spielfläche, feste Werkzeugleiste.
Wirkungsfeedback: Farbe plus Form/Symbol/Text; keine rein farbliche Unterscheidung.
Lokale Original-Audioassets, alles stumm spielbar. Dekorative Bewegung respektiert
App-/System-Reduce-Motion; keine Änderung der Simulation. Datenschutz offline lesbar.

20Levels/4Kapitel, Storetexte DE/EN, echte Buildprüfungen soweit möglich. App-ID
bleibt konfigurierbar; Festlegung, Produktionssignierung, Play-Console-Daten,
Veröffentlichung und reale Geräteabnahme benötigen den Projektinhaber.
Keine Produktionsschlüssel anlegen/verwenden, keine Veröffentlichung ausführen.
