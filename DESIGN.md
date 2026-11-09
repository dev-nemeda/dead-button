# Designsystem

## Richtung

Ruhige geometrische Spielkammer, präzise Material-3-Bedienung, großzügiger Freiraum.
Die charakteristische Interaktion ist ein UI-Button, der die Barriere sichtbar
anhält. Keine Web-Integrationen, Verlaufsflächen, Glaseffekte oder dekorativen Schatten.
Impeccable wird als Gestaltungsrichtlinie verwendet, nicht als Flutter-Bibliothek.
Der Cloud-Skill-Launcher ist nicht installiert; die Android-Richtlinie ist die Grundlage.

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
die primäre Timing-Aktion bleibt in einer festen Werkzeugleiste sichtbar.
Native Material-Routen und System-Back bleiben erhalten.
Eine dezente animierte Szene auf dem Startbildschirm; keine Animation bei
„Animationen reduzieren“ oder System-Remove-Animations. Spielzeit bleibt davon
unabhängig. App-Hintergrund pausiert einen Lauf bis zur expliziten Fortsetzung.

## Zustände

Level: gesperrt, verfügbar, abgeschlossen (nicht nur über Farbe unterscheidbar).
Spiel: bereit, läuft, pausiert, Erfolg, Kollision. Speicherfehler bleiben sichtbar
und bieten Wiederholen an. Keine gesperrte Vorschau öffnet eine leere Spielseite.
