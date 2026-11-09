# Die 20 handgebauten Level

Die Kampagne steht vollständig und explizit in
[`assets/levels/campaign.json`](../assets/levels/campaign.json). Der Katalog hat
Schema 1, jeder enthaltene Level Schema 2. Alle Räume tragen `source: authored`,
`seed: null` und `generatorVersion: null`. Es gibt keinen Generator und keine
zufälligen oder zur Laufzeit erzeugten Rätsel.

## Gemeinsame Regeln und Leseschlüssel

- Welt: 720 × 1000, Ursprung links oben; größere y-Werte liegen weiter unten.
  Die angegebenen Koordinaten sind ganzzahlige Mittelpunkte. PULSE hat Radius 12,
  bewegt sich 4 Einheiten pro Tick und bleibt bei allen Werkzeugen in Bewegung.
- Simulation: 60 Ticks pro Sekunde. Sekundenwerte in diesem Dokument sind auf
  drei Nachkommastellen gerundet; die Tickangabe ist verbindlich. Tick 0 ist die
  Startlage. Eine Aktion am Tick T wirkt vor der Bewegung dieses Ticks.
- PAUSE: Das Ziel bewegt sich ab dem Befehl 180 Ticks lang nicht. Eine aktive
  PAUSE sperrt weitere Werkzeuge auf diesem Ziel, bis sie ausgelaufen ist.
- REWIND: Wiederherstellung einer tatsächlich aufgezeichneten Bewegungsphase und
  Aktivierung bis zu 120 Ticks vor dem zuletzt abgeschlossenen Zustand. Reicht
  die Geschichte nicht so weit, wird ihr ältester verfügbarer Zustand verwendet.
  Jeder dokumentierte REWIND fordert 120 Ticks an. RESET stellt die initiale Phase
  und Aktivierung wieder her. Beide Werkzeuge lassen die Bewegung im Befehlstick
  aus; der unmittelbare Versatz wird nicht als Kollisionsstrecke behandelt.
- Streckenauslöser: `startAfterDistance` wird gegen die PULSE-Distanz vor dem
  jeweiligen Bewegungsschritt geprüft. Bei Distanz D > 0 beginnt eine noch nicht
  beeinflusste Bewegung an Tick D/4 + 1. PAUSE hält auch ein solches Ziel fest;
  nach RESET/REWIND kann der bereits passierte Auslöser wieder aktivieren.
- In den Objekttabellen bezeichnet H die halbe Bewegungsperiode und φ die
  initiale Phase in Ticks. Zwischen Min und Max läuft der Mittelpunkt dreieckig
  hin und her. „Sofort“ bedeutet initial aktiviert. Die erlaubten Werkzeuge sind
  zielbezogen; das Budget ist für den ganzen Raum gemeinsam.

## Nachweis und Timingfenster

[`test/campaign_solution_test.dart`](../test/campaign_solution_test.dart) spielt
alle Lösungen auf demselben `PulseSimulation`-Kern wie das Spiel. Es prüft für
jeden Raum das tatsächliche Ziel, die erwartete Ankunftszeit, akzeptierte Aktionen
und den korrekten Budgetverbrauch. Jeder Raum scheitert ohne Eingriff. Auch das
Weglassen jeder einzelnen dokumentierten Aktion führt zum Scheitern.

Für alle 20 Lösungen gilt eine dokumentierte Toleranz von **±12 Ticks
(±0,200 s)**. Geprüft werden jeder ganzzahlige Versatz einer einzelnen Aktion in
diesem Fenster, jeder gemeinsame Versatz der ganzen Lösung und sämtliche
Kombinationen der unabhängig frühen/späten Fensterränder. Beim Finale sind das
256 Kombinationen seiner acht Aktionen. Die Vergleichsfälle in Level 12 und 14,
echte PAUSE-Geschichte in Level 18 und PAUSE vor Aktivierung in Level 19 haben
zusätzliche gezielte Tests. Die angegebenen Ziel- und Verlustticks stammen aus
dem tatsächlichen Domain-Kern; `maxTicks` lässt danach noch 60 Ticks Prüfreserve.

Ausführen:

```sh
flutter test test/campaign_solution_test.dart
```

Die Abschnitte zeigen eine beabsichtigte Lösung, keine Behauptung, dass dies die
jeweils einzige mögliche Strategie ist.

## 01 · FREEZE — Erstkontakt

**Ausgangslage.** Ein langer Anlauf führt von links unten über einen Knick zur mittleren Querstrecke. A fährt senkrecht durch diese Strecke; die Startlage ist noch nicht der spätere Kollisionszustand.

**Weg:** (100, 820) → (260, 820) → (260, 500) → (620, 500) → (620, 180).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=440, y=220…780; Start (440, 710) | 32 × 120 | 120 / 135 | sofort | PAUSE |

**Budget:** PAUSE 1 · REWIND 0 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 95 | 1.583 s | PAUSE → A |

**Strategie.** A bei Tick 95 oben festhalten. PULSE quert die freie Mitte während der 180 PAUSE-Ticks und erreicht rechts oben das Ziel.

**Erwartet:** Ziel (620, 180) an Tick 290 (4.833 s); ohne Eingriff Verlust an Tick 158 (2.633 s). Prüfgrenze: 350 Ticks.

## 02 · FREEZE — Erst öffnen

**Ausgangslage.** A startet genau auf Höhe der Querstrecke. Sofortiges Einfrieren würde den Weg sperren. Der linke Aufstieg lässt Zeit, erst die freie Lage an der unteren Umkehr abzuwarten.

**Weg:** (100, 860) → (100, 380) → (620, 380) → (620, 180).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=320, y=180…580; Start (320, 380) | 36 × 140 | 90 / 45 | sofort | PAUSE |

**Budget:** PAUSE 1 · REWIND 0 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 45 | 0.750 s | PAUSE → A |

**Strategie.** A zunächst aus der Höhe 380 herausfahren lassen, dann bei Tick 45 nahe der unteren Umkehr einfrieren. Der lange Anlauf gibt Zeit zum Beobachten.

**Erwartet:** Ziel (620, 180) an Tick 300 (5.000 s); ohne Eingriff Verlust an Tick 168 (2.800 s). Prüfgrenze: 360 Ticks.

## 03 · FREEZE — Seitwärts

**Ausgangslage.** Die Route führt erst nach rechts und dann lange nach oben. Ein breites, waagerecht fahrendes Objekt kreuzt diesen Aufstieg. Das sichere Fenster liegt links von der Spur.

**Weg:** (120, 860) → (500, 860) → (500, 200) → (140, 200).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | y=520, x=220…640; Start (411, 520) | 140 × 32 | 160 / 247 | sofort | PAUSE |

**Budget:** PAUSE 1 · REWIND 0 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 110 | 1.833 s | PAUSE → A |

**Strategie.** A bei Tick 110 links anhalten. PULSE passiert seine Höhe bei Tick 180 auf x=500, während A abseits der senkrechten Strecke bleibt.

**Erwartet:** Ziel (140, 200) an Tick 350 (5.833 s); ohne Eingriff Verlust an Tick 173 (2.883 s). Prüfgrenze: 410 Ticks.

## 04 · FREEZE — Zwei Fenster

**Ausgangslage.** Die Route durchläuft drei horizontale Höhen. A bedroht die untere, B die mittlere Passage; die obere Spur liegt außerhalb ihrer Bewegungsbereiche. Zwei getrennte Auswahl- und Zeitfenster sind nötig.

**Weg:** (80, 860) → (620, 860) → (620, 500) → (120, 500) → (120, 160) → (620, 160).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=360, y=620…940; Start (360, 700) | 32 × 90 | 140 / 35 | sofort | PAUSE |
| B (`b2`) | x=280, y=300…650; Start (280, 597) | 36 × 100 | 180 / 153 | sofort | PAUSE |

**Budget:** PAUSE 2 · REWIND 0 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 30 | 0.500 s | PAUSE → A |
| 225 | 3.750 s | PAUSE → B |

**Strategie.** A bei Tick 30 oberhalb der ersten Spur halten. Nach dem rechten Knick B bei Tick 225 oberhalb der mittleren Spur anhalten. Beide Passagen bleiben lange genug frei.

**Erwartet:** Ziel (620, 160) an Tick 560 (9.333 s); ohne Eingriff Verlust an Tick 63 (1.050 s). Prüfgrenze: 620 Ticks.

## 05 · FREEZE — Rückkehr

**Ausgangslage.** Dieselbe senkrechte Barriere kreuzt den Hinweg und den oberen Rückweg. Die erste PAUSE endet, bevor PULSE zurückkehrt. Die letzte kurze Umfahrung auf y=80 liegt über dem Bewegungsbereich.

**Weg:** (80, 760) → (620, 760) → (620, 200) → (80, 200) → (80, 80) → (620, 80).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=360, y=120…920; Start (360, 649) | 36 × 120 | 130 / 86 | sofort | PAUSE |

**Budget:** PAUSE 2 · REWIND 0 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 45 | 0.750 s | PAUSE → A |
| 290 | 4.833 s | PAUSE → A |

**Strategie.** A bei Tick 45 nahe y=920 einfrieren. Nach Ablauf der ersten PAUSE bewegt A sich wieder. Bei Tick 290 erneut festhalten, diesmal zwischen den beiden wichtigen Querstrecken. Der letzte Bogen auf y=80 bleibt frei.

**Erwartet:** Ziel (620, 80) an Tick 575 (9.583 s); ohne Eingriff Verlust an Tick 63 (1.050 s). Prüfgrenze: 635 Ticks.

## 06 · REWIND — Zwei Sekunden zurück

**Ausgangslage.** Ein linker Aufstieg endet vor einer langen Querstrecke. A schließt diese Strecke bei der Ankunft. Seine aufgezeichnete frühere Lage liegt deutlich oberhalb des Wegs.

**Weg:** (80, 880) → (80, 560) → (620, 560) → (620, 160).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=440, y=260…860; Start (440, 385) | 36 × 120 | 240 / 430 | sofort | REWIND |

**Budget:** PAUSE 0 · REWIND 1 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 145 | 2.417 s | REWIND → A (120 Ticks) |

**Strategie.** A bei Tick 145 um 120 Ticks zurückspulen. Die frühere Phase liegt oberhalb der Spur und öffnet sich weiter, während PULSE die Querung bei Tick 170 erreicht.

**Erwartet:** Ziel (620, 160) an Tick 315 (5.250 s); ohne Eingriff Verlust an Tick 163 (2.717 s). Prüfgrenze: 375 Ticks.

## 07 · REWIND — Gegenrichtung

**Ausgangslage.** Die Route steigt auf x=260. A nähert sich von rechts; seine frühere Bewegungsphase führt erst noch weiter nach rechts zur Umkehr. REWIND stellt diese Phase und Richtung wieder her.

**Weg:** (600, 880) → (260, 880) → (260, 180) → (600, 180).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | y=440, x=100…580; Start (380, 440) | 140 × 32 | 180 / 105 | sofort | REWIND |

**Budget:** PAUSE 0 · REWIND 1 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 170 | 2.833 s | REWIND → A (120 Ticks) |

**Strategie.** A bei Tick 170 in seine frühere Rechtsbewegung zurückholen. Bei der PULSE-Querung an Tick 195 steht A nahe der rechten Umkehr statt auf x=260.

**Erwartet:** Ziel (600, 180) an Tick 345 (5.750 s); ohne Eingriff Verlust an Tick 188 (3.133 s). Prüfgrenze: 405 Ticks.

## 08 · REWIND — Geteilte Vergangenheit

**Ausgangslage.** Ein großer umlaufender Weg trifft erst A unten und dann B oben. Die Objekte haben unterschiedliche Perioden und Startphasen. B ist auch auf der letzten Spur auf y=100 noch zu beachten.

**Weg:** (100, 920) → (100, 680) → (620, 680) → (620, 240) → (140, 240) → (140, 100) → (580, 100).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=500, y=500…920; Start (500, 738) | 36 × 100 | 160 / 91 | sofort | REWIND |
| B (`b2`) | x=360, y=80…420; Start (360, 180) | 36 × 100 | 200 / 341 | sofort | REWIND |

**Budget:** PAUSE 0 · REWIND 2 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 135 | 2.250 s | REWIND → A (120 Ticks) |
| 330 | 5.500 s | REWIND → B (120 Ticks) |

**Strategie.** A bei Tick 135 zurückspulen, damit die untere Querung frei wird. B bei Tick 330 unabhängig zurückspulen. Seine neue Phase hält auch genügend Abstand zur letzten Spur auf y=100.

**Erwartet:** Ziel (580, 100) an Tick 565 (9.417 s); ohne Eingriff Verlust an Tick 153 (2.550 s). Prüfgrenze: 625 Ticks.

## 09 · REWIND — Den Takt halten

**Ausgangslage.** Zwei breite Querstrecken folgen aufeinander. A erhält eine kurze frühe Beobachtung mit PAUSE; B braucht später seine eigene aufgezeichnete Phase. Ein Eingriff ändert die Uhr des anderen Objekts nicht.

**Weg:** (80, 860) → (620, 860) → (620, 520) → (100, 520) → (100, 160) → (620, 160).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=340, y=620…940; Start (340, 744) | 32 × 80 | 180 / 70 | sofort | PAUSE |
| B (`b2`) | x=360, y=300…700; Start (360, 405) | 36 × 120 | 240 / 63 | sofort | REWIND |

**Budget:** PAUSE 1 · REWIND 1 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 20 | 0.333 s | PAUSE → A |
| 250 | 4.167 s | REWIND → B (120 Ticks) |

**Strategie.** A schon bei Tick 20 oberhalb der unteren Spur einfrieren. Auf dem Rückweg B bei Tick 250 zurückspulen. PULSE bleibt im selben Takt, obwohl die beiden Objektuhren unterschiedlich verändert werden.

**Erwartet:** Ziel (620, 160) an Tick 570 (9.500 s); ohne Eingriff Verlust an Tick 58 (0.967 s). Prüfgrenze: 630 Ticks.

## 10 · REWIND — Drei Uhren

**Ausgangslage.** Drei Engstellen liegen abwechselnd auf senkrechten und waagerechten Wegteilen. A und B benötigen frühere Phasen; C muss am linken Aufstieg festgehalten werden. Ein REWIND vor 120 vergangenen Ticks nutzt nur die vorhandene Geschichte.

**Weg:** (120, 880) → (540, 880) → (540, 600) → (180, 600) → (180, 300) → (600, 300) → (600, 120).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | y=740, x=300…660; Start (312, 740) | 100 × 32 | 200 / 393 | sofort | REWIND |
| B (`b2`) | x=440, y=440…780; Start (440, 666) | 32 × 100 | 180 / 240 | sofort | REWIND |
| C (`b3`) | y=440, x=60…360; Start (208, 440) | 100 × 32 | 160 / 79 | sofort | PAUSE |

**Budget:** PAUSE 1 · REWIND 2 · RESET 0.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 110 | 1.833 s | REWIND → A (120 Ticks) |
| 165 | 2.750 s | REWIND → B (120 Ticks) |
| 240 | 4.000 s | PAUSE → C |

**Strategie.** A bei Tick 110 nach links zurückholen. B bei Tick 165 auf der mittleren Spur zurückspulen. C bei Tick 240 links der Steigung anhalten. Die drei Eingriffe wirken auf getrennte Objekte und öffnen nacheinander die drei kritischen Stellen.

**Erwartet:** Ziel (600, 120) an Tick 490 (8.167 s); ohne Eingriff Verlust an Tick 133 (2.217 s). Prüfgrenze: 550 Ticks.

## 11 · RESET — Zurück zum Anfang

**Ausgangslage.** A fährt langsam aus einer offenen oberen Startlage in die Querstrecke. RESET öffnet diese Lage wieder, während PULSE auf seinem bestehenden Anlauf bleibt.

**Weg:** (100, 920) → (100, 440) → (620, 440) → (620, 120).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=420, y=200…440; Start (420, 200) | 36 × 120 | 200 / 0 | sofort | RESET |

**Budget:** PAUSE 0 · REWIND 0 · RESET 1.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 160 | 2.667 s | RESET → A |

**Strategie.** A bei Tick 160 auf y=200 zurücksetzen. Es beginnt danach erneut zu fahren, erreicht die Querstrecke aber erst lange nach PULSE. Das Ziel liegt rechts oben.

**Erwartet:** Ziel (620, 120) an Tick 330 (5.500 s); ohne Eingriff Verlust an Tick 193 (3.217 s). Prüfgrenze: 390 Ticks.

## 12 · RESET — Start statt gestern

**Ausgangslage.** Die Startlage des sehr breiten Querläufers liegt ganz rechts. Seine jüngere Geschichte reicht noch in den Aufstieg auf x=240. RESET und REWIND sind beide auswählbar, aber nur RESET schafft an der dokumentierten Stelle genug Abstand.

**Weg:** (620, 900) → (240, 900) → (240, 160) → (600, 160).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | y=500, x=160…560; Start (560, 500) | 300 × 32 | 180 / 180 | sofort | REWIND, RESET |

**Budget:** PAUSE 0 · REWIND 1 · RESET 1.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 155 | 2.583 s | RESET → A |

**Strategie.** A bei Tick 155 in seine rechte Startlage zurücksetzen. Ein REWIND am selben Zeitpunkt reicht bei diesem breiten Objekt nicht: Seine frühere Phase schneidet weiterhin die Spur auf x=240.

**Erwartet:** Ziel (600, 160) an Tick 370 (6.167 s); ohne Eingriff Verlust an Tick 188 (3.133 s). Prüfgrenze: 430 Ticks.

## 13 · RESET — Verschiedene Startlagen

**Ausgangslage.** A startet an seinem Maximalwert unten, B an seinem Minimalwert links. Der erste Neustart von A öffnet den Hinweg, bringt A später aber in die mittlere Rückfahrt. Deshalb muss A noch einmal zurückgesetzt werden.

**Weg:** (100, 760) → (620, 760) → (620, 520) → (100, 520) → (100, 200) → (620, 200).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=400, y=420…940; Start (400, 940) | 36 × 100 | 240 / 240 | sofort | RESET |
| B (`b2`) | y=620, x=300…660; Start (300, 620) | 100 × 32 | 180 / 0 | sofort | RESET |

**Budget:** PAUSE 0 · REWIND 0 · RESET 3.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 40 | 0.667 s | RESET → A |
| 125 | 2.083 s | RESET → B |
| 210 | 3.500 s | RESET → A |

**Strategie.** A bei Tick 40 zur unteren Startlage y=940 schicken. B bei Tick 125 nach links auf x=300 zurücksetzen. A bei Tick 210 für den Rückweg erneut nach unten setzen. Die letzte obere Spur liegt außerhalb beider Bewegungsbereiche.

**Erwartet:** Ziel (620, 200) an Tick 530 (8.833 s); ohne Eingriff Verlust an Tick 68 (1.133 s). Prüfgrenze: 590 Ticks.

## 14 · RESET — Vergangenheit behalten

**Ausgangslage.** PULSE trifft A auf drei Höhen. Die ersten zwei Passagen sind bereits frei; erst die dritte würde mit A kollidieren. A startet auf dieser letzten Spur, während eine später durchlaufene Phase offen ist. B braucht unterwegs einen eigenen RESET.

**Weg:** (80, 900) → (620, 900) → (620, 700) → (100, 700) → (100, 600) → (500, 600) → (500, 140).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=340, y=600…900; Start (340, 600) | 32 × 100 | 200 / 0 | sofort | REWIND, RESET |
| B (`b2`) | y=800, x=300…660; Start (300, 800) | 100 × 32 | 180 / 0 | sofort | RESET |

**Budget:** PAUSE 0 · REWIND 1 · RESET 2.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 120 | 2.000 s | RESET → B |
| 360 | 6.000 s | REWIND → A (120 Ticks) |

**Strategie.** B bei Tick 120 nach links zurücksetzen. Die ersten zwei Querungen von A bleiben von selbst frei. Für die dritte Querung A bei Tick 360 zurückspulen: Die aufgezeichnete Lage ist unten offen; ein RESET würde A auf die Spur y=600 setzen. Ein zusätzlicher RESET bleibt als bewusst ungeeignete Wahl verfügbar.

**Erwartet:** Ziel (500, 140) an Tick 555 (9.250 s); ohne Eingriff Verlust an Tick 153 (2.550 s). Prüfgrenze: 615 Ticks.

## 15 · RESET — Neustart mit Geschichte

**Ausgangslage.** Drei verschiedene Startphasen sichern zunächst drei Engstellen. C wird auf dem oberen Rückweg erneut kritisch. Sein REWIND greift auf eine echte, nach dem vorigen RESET aufgezeichnete Phase zurück.

**Weg:** (80, 900) → (640, 900) → (640, 640) → (120, 640) → (120, 340) → (580, 340) → (580, 120).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=360, y=700…940; Start (360, 700) | 32 × 100 | 90 / 0 | sofort | RESET |
| B (`b2`) | y=780, x=360…680; Start (386, 780) | 80 × 32 | 220 / 18 | sofort | RESET |
| C (`b3`) | x=340, y=180…760; Start (340, 267) | 32 × 120 | 106 / 16 | sofort | REWIND, RESET |

**Budget:** PAUSE 0 · REWIND 1 · RESET 3.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 40 | 0.667 s | RESET → A |
| 135 | 2.250 s | RESET → B |
| 250 | 4.167 s | RESET → C |
| 430 | 7.167 s | REWIND → C (120 Ticks) |

**Strategie.** A bei Tick 40 und B bei Tick 135 zurücksetzen. C bei Tick 250 für die mittlere Querung neu starten. Auf der oberen Rückfahrt C bei Tick 430 zurückspulen. Dabei wird eine nach seinem RESET tatsächlich durchlaufene Phase wiederhergestellt, nicht einfach eine Tickzahl von der aktuellen Phase abgezogen.

**Erwartet:** Ziel (580, 120) an Tick 580 (9.667 s); ohne Eingriff Verlust an Tick 63 (1.050 s). Prüfgrenze: 640 Ticks.

## 16 · COMBINE — Staffelstart

**Ausgangslage.** Vier Objekte beginnen erst nach verschiedenen PULSE-Distanzen. Die Auslöser liegen im bestehenden Weg; sie verändern weder Tempo noch Strecke von PULSE. Werkzeuge verschieben die Objektuhren in vier unterschiedlichen Situationen.

**Weg:** (80, 920) → (600, 920) → (600, 660) → (140, 660) → (140, 360) → (600, 360) → (600, 120).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | y=800, x=300…660; Start (360, 800) | 100 × 32 | 120 / 20 | D=320 / Tick 81 | PAUSE, REWIND, RESET |
| B (`b2`) | x=360, y=420…900; Start (360, 420) | 36 × 100 | 200 / 0 | D=620 / Tick 156 | PAUSE, REWIND, RESET |
| C (`b3`) | y=500, x=60…360; Start (328, 500) | 100 × 32 | 160 / 177 | D=1000 / Tick 251 | PAUSE, REWIND, RESET |
| D (`b4`) | x=380, y=180…540; Start (380, 190) | 36 × 80 | 180 / 355 | D=1400 / Tick 351 | PAUSE, REWIND, RESET |

**Budget:** PAUSE 2 · REWIND 1 · RESET 1.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 115 | 1.917 s | PAUSE → A |
| 220 | 3.667 s | RESET → B |
| 315 | 5.250 s | REWIND → C (120 Ticks) |
| 390 | 6.500 s | PAUSE → D |

**Strategie.** A nach seinem Streckenstart bei Tick 115 anhalten. B bei Tick 220 neu starten. C bei Tick 315 in seine noch ruhende Geschichte zurückspulen; weil PULSE den Auslöser schon passiert hat, setzt seine Bewegung im nächsten Tick wieder ein. D bei Tick 390 für die letzte Querung anhalten.

**Erwartet:** Ziel (600, 120) an Tick 560 (9.333 s); ohne Eingriff Verlust an Tick 153 (2.550 s). Prüfgrenze: 620 Ticks.

## 17 · COMBINE — Andere Reihenfolge

**Ausgangslage.** Der Start liegt rechts unten und das Ziel links oben. A beginnt sofort, B bis D nach Streckenauslösern. Die Reihenfolge RESET, PAUSE, REWIND, RESET ergibt sich aus dem Raum und seinem Rückweg.

**Weg:** (620, 920) → (620, 760) → (160, 760) → (160, 540) → (600, 540) → (600, 320) → (120, 320) → (120, 100) → (300, 100).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=400, y=480…920; Start (400, 480) | 36 × 100 | 140 / 0 | sofort | PAUSE, REWIND, RESET |
| B (`b2`) | y=640, x=60…360; Start (120, 640) | 80 × 32 | 160 / 288 | D=400 / Tick 101 | PAUSE, REWIND, RESET |
| C (`b3`) | x=360, y=120…700; Start (360, 192) | 36 × 100 | 200 / 25 | D=600 / Tick 151 | PAUSE, REWIND, RESET |
| D (`b4`) | y=400, x=300…660; Start (400, 400) | 100 × 32 | 180 / 50 | D=1000 / Tick 251 | PAUSE, REWIND, RESET |

**Budget:** PAUSE 1 · REWIND 1 · RESET 2.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 60 | 1.000 s | RESET → A |
| 140 | 2.333 s | PAUSE → B |
| 235 | 3.917 s | REWIND → C (120 Ticks) |
| 315 | 5.250 s | RESET → D |

**Strategie.** A bei Tick 60 zurücksetzen; seine spätere Lage öffnet auch die Rückfahrt. B erst nach seinem Streckenstart bei Tick 140 links festhalten. C bei Tick 235 zurückspulen und D bei Tick 315 neu starten. Das Ziel liegt diesmal links oben vor x=360.

**Erwartet:** Ziel (300, 100) an Tick 595 (9.917 s); ohne Eingriff Verlust an Tick 88 (1.467 s). Prüfgrenze: 655 Ticks.

## 18 · COMBINE — Archiv der Pause

**Ausgangslage.** A fährt schnell und wird erst eingefroren, dann nach Ablauf der PAUSE erneut gebraucht. Seine Geschichte enthält eine lange unveränderte Bewegungsphase. Drei weitere Ziele teilen sich den Rückweg mit A.

**Weg:** (80, 860) → (620, 860) → (620, 500) → (80, 500) → (80, 180) → (620, 180).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=360, y=300…940; Start (360, 382) | 36 × 100 | 70 / 9 | sofort | PAUSE, REWIND, RESET |
| B (`b2`) | y=680, x=300…660; Start (440, 680) | 80 × 32 | 180 / 70 | D=360 / Tick 91 | PAUSE, REWIND, RESET |
| C (`b3`) | x=400, y=260…700; Start (400, 306) | 36 × 100 | 200 / 379 | D=600 / Tick 151 | PAUSE, REWIND, RESET |
| D (`b4`) | y=340, x=60…360; Start (246, 340) | 80 × 32 | 180 / 248 | D=1200 / Tick 301 | PAUSE, REWIND, RESET |

**Budget:** PAUSE 2 · REWIND 1 · RESET 2.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 30 | 0.500 s | PAUSE → A |
| 150 | 2.500 s | RESET → B |
| 215 | 3.583 s | RESET → C |
| 250 | 4.167 s | REWIND → A (120 Ticks) |
| 350 | 5.833 s | PAUSE → D |

**Strategie.** A bei Tick 30 einfrieren. B bei Tick 150 und C bei Tick 215 zurücksetzen. Nach Ablauf der PAUSE A bei Tick 250 zurückspulen: Die aufgezeichnete Phase stammt aus seiner eingefrorenen Zeit. D bei Tick 350 rechts von der letzten Steigung festhalten. A bleibt auf der letzten oberen Spur außer Reichweite.

**Erwartet:** Ziel (620, 180) an Tick 575 (9.583 s); ohne Eingriff Verlust an Tick 64 (1.067 s). Prüfgrenze: 635 Ticks.

## 19 · COMBINE — Vor dem Weckruf

**Ausgangslage.** B beginnt erst nach 240 Streckeneinheiten, lässt sich aber vorher anhalten. A hat beim frühen REWIND noch keine zwei Sekunden Geschichte. C bis E werden später durch den Weg geweckt; die obere Schlussrunde bleibt nach den Eingriffen frei.

**Weg:** (100, 920) → (620, 920) → (620, 720) → (160, 720) → (160, 440) → (600, 440) → (600, 180) → (100, 180).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=380, y=780…960; Start (380, 840) | 32 × 40 | 160 / 54 | sofort | PAUSE, REWIND, RESET |
| B (`b2`) | y=800, x=300…660; Start (430, 800) | 100 × 32 | 180 / 65 | D=240 / Tick 61 | PAUSE, REWIND, RESET |
| C (`b3`) | x=360, y=500…900; Start (360, 602) | 36 × 100 | 180 / 314 | D=400 / Tick 101 | PAUSE, REWIND, RESET |
| D (`b4`) | y=480, x=60…360; Start (354, 480) | 100 × 32 | 160 / 157 | D=880 / Tick 221 | PAUSE, REWIND, RESET |
| E (`b5`) | x=380, y=80…600; Start (380, 126) | 36 × 80 | 200 / 18 | D=1200 / Tick 301 | PAUSE, REWIND, RESET |

**Budget:** PAUSE 1 · REWIND 2 · RESET 2.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 20 | 0.333 s | PAUSE → B |
| 45 | 0.750 s | REWIND → A (120 Ticks) |
| 210 | 3.500 s | RESET → C |
| 310 | 5.167 s | REWIND → D (120 Ticks) |
| 385 | 6.417 s | RESET → E |

**Strategie.** B bei Tick 20 vor seiner Aktivierung anhalten. A bei Tick 45 bis zur tatsächlich vorhandenen Startgeschichte zurückholen. C bei Tick 210 neu starten, D bei Tick 310 in seine ruhende Vergangenheit zurückspulen und E bei Tick 385 zurücksetzen. Die danach erreichten Phasen lassen auch die lange obere Rückfahrt frei.

**Erwartet:** Ziel (100, 180) an Tick 665 (11.083 s); ohne Eingriff Verlust an Tick 63 (1.050 s). Prüfgrenze: 725 Ticks.

## 20 · COMBINE — Alle Zeiten

**Ausgangslage.** Die Route enthält eine zusätzliche rechte Schleife und vier kritische Querhöhen. A wird auf drei Passagen wiedergetroffen und braucht PAUSE, REWIND und RESET; D kehrt auf einer späteren Höhe zurück. B, C und E sichern die Zwischenwege. Alle fünf Objekte bleiben voneinander unabhängige Ziele.

**Weg:** (80, 920) → (640, 920) → (640, 620) → (520, 620) → (520, 860) → (120, 860) → (120, 560) → (600, 560) → (600, 300) → (160, 300) → (160, 100) → (620, 100).

| Objekt | Bewegung und Startmittelpunkt | Größe | H / φ | Aktivierung | Erlaubt |
| --- | --- | --- | --- | --- | --- |
| A (`b1`) | x=360, y=500…960; Start (360, 789) | 32 × 50 | 246 / 155 | sofort | PAUSE, REWIND, RESET |
| B (`b2`) | y=760, x=400…680; Start (499, 760) | 80 × 32 | 160 / 57 | D=400 / Tick 101 | PAUSE, REWIND, RESET |
| C (`b3`) | y=720, x=280…660; Start (348, 720) | 100 × 32 | 200 / 36 | D=720 / Tick 181 | PAUSE, REWIND, RESET |
| D (`b4`) | x=360, y=300…900; Start (360, 546) | 36 × 100 | 200 / 82 | D=960 / Tick 241 | PAUSE, REWIND, RESET |
| E (`b5`) | y=440, x=300…660; Start (339, 440) | 100 × 32 | 200 / 22 | D=2000 / Tick 501 | PAUSE, REWIND, RESET |

**Budget:** PAUSE 2 · REWIND 3 · RESET 3.

| Tick | Sekunden | Eingriff |
| ---: | ---: | --- |
| 30 | 0.500 s | PAUSE → A |
| 150 | 2.500 s | RESET → B |
| 240 | 4.000 s | REWIND → C (120 Ticks) |
| 285 | 4.750 s | REWIND → A (120 Ticks) |
| 300 | 5.000 s | PAUSE → D |
| 500 | 8.333 s | RESET → A |
| 600 | 10.000 s | RESET → E |
| 695 | 11.583 s | REWIND → D (120 Ticks) |

**Strategie.** A bei Tick 30 für die erste Querung einfrieren. B bei Tick 150 neu starten und C bei Tick 240 zurückspulen, damit die rechte Schleife frei bleibt. A bei Tick 285 in seine zuvor eingefrorene Geschichte zurückholen; D bei Tick 300 für dieselbe Rückfahrt anhalten. A bei Tick 500 für die mittlere Spur neu starten, E bei Tick 600 auf der rechten Steigung zurücksetzen und D bei Tick 695 für die obere Rückfahrt zurückspulen. Die letzte Spur auf y=100 benötigt keinen weiteren Eingriff.

**Erwartet:** Ziel (620, 100) an Tick 940 (15.667 s); ohne Eingriff Verlust an Tick 63 (1.050 s). Prüfgrenze: 1000 Ticks.
