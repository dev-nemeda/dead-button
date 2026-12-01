# Designsystem

## Richtung

Ruhige geometrische Spielkammer, präzise Material-3-Bedienung, großzügiger Freiraum.
Die charakteristische Interaktion ist ein UI-Button, der die Barriere sichtbar
anhält. Keine Web-Integrationen, Verlaufsflächen, Glaseffekte oder dekorativen Schatten.
Impeccable wird als Gestaltungsrichtlinie verwendet, nicht als Flutter-Bibliothek.
Die nativen Material-Komponenten bleiben die Grundlage; keine Web-Integration.

## Tokens

- Dunkel: Hintergrund `#10131A`, Fläche `#191E28`, erhöhte Fläche `#242B38`.
- Akzente: Türkis `#7EE3D1`, Violett `#BAA7F5`, Koralle `#F29B8E`.
- Dunkler Vordergrund `#F0F3F6`. Light Theme erhält dunklere, kontrastreiche Akzente.
- `ColorScheme.fromSeed` definiert sämtliche Material-3-Rollen; gezielte Overrides
  erhalten die Markenfarben und passende On-Farben. Widgets nutzen Rollen, keine Hexwerte.
- Roboto/Systemschrift, offline. Material-Typografieskala; keine festen Texthöhen.
- Abstände 8 / 12 / 16 / 24 / 32 / 48 dp. Kartenradius 16 dp; Touch-Ziele ≥48 dp.

## Layout und Bewegung

SafeArea auf allen Screens. Scrollbare Inhalte auch bei kleiner Höhe oder großer
Schrift. Ab 840 dp zweispaltiger Startbereich, sonst einspaltig; Inhalte maximal
1120 dp breit. Die Spielszene passt sich zusätzlich an die verfügbare Höhe an;
die primäre Timing-Aktion liegt in der unteren Werkzeugleiste. Querformat nutzt
eine seitliche Leiste, die bei großer Schrift und knapper Höhe scrollbar wird.
Native Material-Routen und System-Back bleiben erhalten.
Eine dezente animierte Szene auf dem Startbildschirm; keine Animation bei
„Animationen reduzieren“ oder System-Remove-Animations. Spielzeit bleibt davon
unabhängig. App-Hintergrund pausiert einen Lauf bis zur expliziten Fortsetzung.

## Zustände

Level: gesperrt, verfügbar, abgeschlossen (nicht nur über Farbe unterscheidbar).
Spiel: bereit, läuft, pausiert, Erfolg, Kollision. Speicherfehler bleiben sichtbar
und bieten Wiederholen an. Keine gesperrte Vorschau öffnet eine leere Spielseite.

## Phase 2 · tatsächlich übernommene Impeccable-Prinzipien

Die visuelle Welt aus Phase 1 bleibt erhalten; keine Web-Bibliothek wurde integriert.
Der nicht installierte Launcher wurde nicht als ausgeführt dargestellt. Übernommen
und im nativen Flutter-Code umgesetzt wurden:

- Material 3 als Android-Regelwerk: native AppBars, Buttons, Karten, Dropdowns,
  Switches, Dialoge und System-Back statt nachgebauter Web-/iOS-Controls.
- Farben über vollständige M3-Rollen, kontrastreiche On-Farben und bereits getestete
  Light-/Dark-Paare. Keine Verläufe, Glaseffekte oder dekorativen Schatten.
- Typografierollen und Systemschrift; Start-/Zielbeschriftungen werden im Renderer
  in Bildschirmkoordinaten lesbar gehalten, statt immer mit der Welt zu schrumpfen.
- Safe Areas, begrenzte Inhaltsbreite, kompakte Kopfzeile und eigene Werkzeugleiste.
  Kleine Höhe erhält eine eigene Anordnung; auch Erfolg/Fehlschlag bleibt bedienbar.
- Mindestens48 dp große native Ziele; bei überlappenden erweiterten Treffflächen
  entscheidet die Entfernung zum sichtbaren Objekt, nicht die Stack-Reihenfolge.
- Redundantes Feedback: Beschriftung, Symbol, Zustandsform und Farbe. PAUSE hat
  einen funktionalen Restzeitring; invalides Targeting erklärt die Ablehnung.
- Wenige zweckgebundene Bewegungen: Aufnahme/Ablage, Objektwirkungen, Ziel/Kollision
  und Material-Routen. App-/System-Reduce-Motion deaktiviert Dekoration; der
  notwendige Countdown und die deterministische Spielbewegung bleiben erhalten.
- Ehrliche Daten/Assets:20reale Leveldefinitionen, dokumentierte getestete Lösungen,
  selbst synthetisierte lokale Effekte, keine fiktiven Screenshots oder Prüfergebnisse.

Automatische Widget-Prüfungen decken 320×568, 568×320 und 1200×800 mit Schriftfaktor 1.8,
Drag/Tap und Abschlusszustände ab; kleine Spielansichten zusätzlich mit 24 dp
Systemleisten oben/unten. Sieben headless Widget-Renderings wurden betrachtet.
Das ist kein Ersatz für Android-Screenshots oder
physische Geräteabnahme; der tatsächliche native Prüfstand steht im Prüfbericht.

## Phase 3 · Bedienung und Moduswahl

Der Impeccable-Skill wurde als Gestaltungsprüfung angewendet. Übernommen wurden
klare Aktionshierarchie, progressive Offenlegung, kurze Zustandsmeldungen und
funktionale Bewegung. STORY und INFINITE nutzen ein natives SegmentedButton;
DAILY eine einzelne Karte. Seed-/Versionsdetails stehen in der Hilfe, damit die
Spielfläche groß bleibt. Fehler bieten Wiederholen, begrenzte Generierung zeigt
einen Ladezustand, Reduce Motion ersetzt den animierten Loader durch ein Symbol.

Nach einem Erfolg steht WEITER als gefüllte Hauptaktion rechts an der bisherigen
Neustart-Position. LEVELS steht links als tonale Rückkehraktion; ERNEUT SPIELEN
ist darunter eine getrennte Textaktion. Die dann wirkungslosen Werkzeugbuttons
werden ausgeblendet. Am Story-Ende und nach DAILY führt die Hauptaktion zu LEVELS.
Ein abbrechbarer Countdown, 70-%-Tempo und angehaltene Zielwahl lösen das im
Handytest berichtete gleichzeitige Auswählen/Zielen. Originaltempo bleibt wählbar.
Dies verändert den Session-Zeitfluss, nicht Werkzeugdauer oder Physik in Ticks.
Die Werkzeuge bleiben lesbar, Objekte besitzen mindestens 48 dp Treffflächen.

Zusätzliche Widgettests prüfen die Modi und Erfolgsaktionen bei 320×568 und
568×320, Schriftfaktor 1.8 und 24 dp Systemleisten. Betrachtete Headless-Bilder
belegen Layoutzustände; native Aufnahmen und Geräteabnahme werden im
[1.1-Prüfbericht](docs/verification-1.1.md) getrennt ausgewiesen.

Die zusätzliche Prüfung nach dem Handyfeedback ist im
[Prüfbericht zur Erfolgsbedienung](docs/verification-playtest-ux.md) dokumentiert.
