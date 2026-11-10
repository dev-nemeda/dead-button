# Generierung und Lösungen · g1

Version 1.1 benutzt ausschließlich den produktiven **PulseSimulation**-Kern.
Generator, Solver, Archivtests und Spiel haben dieselben Regeln, Objekthistorien
und Kollisionen. Es gibt keine zweite vereinfachte Gewinnprüfung.

## Reproduzierbare Daten

`LevelGenerator.forVersion('g1')` ist die explizite Registry. g1 verwendet einen
festen Xorshift32, ganzzahlige Weltkoordinaten und feste Entscheidungsreihenfolgen.
Seed (0…2³²−1), Schwierigkeit und Operationslimits bestimmen das Ergebnis.
Stopwatch misst nur Laufzeiten; sie steuert keinen Levelinhalt.
`g1_generator.dart`, `g1_solver.dart` und `g1_quality.dart` bleiben archiviert.
Ein späterer Algorithmus erhält ein neues Modul und eine neue Versionskennung.
Unbekannte Versionen werden abgelehnt, nicht auf die aktuelle umgebogen.

Jeder freigegebene Datensatz enthält Schema, Seed, Generatorversion, komplette
Leveldefinition, Konfiguration/Simulationsparameter, Schwierigkeitsbewertung,
Werkzeugziele/-ticks, nachgewiesene Lösung und mechanischen Fingerprint. Gespeicherte
Definitionen werden bei Wiederaufnahme geladen und nicht neu interpretiert.
Die 20 Storydefinitionen bleiben bytegleich und verwenden ihre bisherige Speicherung.

## Kandidaten und Suche

Vier orthogonale Streckenfamilien kombinieren Positionen, Torperioden/-phasen,
rotierende Kapseln, PULSE-abhängige Aktivierungsabstände und Werkzeugbudgets.
Die Anordnung richtet sich nach Begegnungspunkten auf der Strecke. Alle neuen
Objekte akzeptieren alle drei Werkzeuge, sofern der jeweilige Einsatz gültig ist.
Budgets und tatsächliche Wirkung bestimmen die Lösung; Farbumschläge oder
künstliche Zielsperren gelten nicht als neue Rätsel.

Der g1-Solver untersucht Werkzeugzuweisungen, Ziele und diskrete Einsatzzeitpunkte.
Jeder Versuch läuft über PulseSimulation. Unveränderte Einzelhindernisse müssen
zum Fehlschlag führen; jedes Hindernis benötigt einen Eingriff. Da die Objekte
unabhängig voneinander sind und PULSE seinen festen Weg behält, beweisen n
notwendige Hindernisse plus ein vollständiger n-Aktionen-Sieg hier das Minimum n.
Der Solver ist auf diese Domäne mit einer Aktion pro Objekt spezialisiert,
kein allgemeiner Solver für beliebig gekoppelte oder mehrmals manipulierte Objekte.
Abhängigkeiten entstehen durch PULSE-Aktivierung, Werkzeugbudget und Reihenfolge;
direkte Objekt-zu-Objekt-Kopplungen sind in g1 nicht vorhanden.

Jede freigegebene Lösung besteht eine Gesamtwiedergabe. Für jeden Eingriff werden
alle ganzzahligen Zeitpunkte von −12 bis +12 Ticks geprüft; der Gesamtlauf besteht
zusätzlich die gemeinsamen frühen/späten Grenzfälle. Archivtests prüfen alle
Mischungen der ±12-Grenzen und das Weglassen jeder Aktion. Das ist eine gesicherte
Mindesttoleranz von ±0,2 Simulationssekunden, kein maximal vermessenes Fenster.
Bei 70-%-Tempo entspricht dies mehr realer Zeit; während der Zielwahl steht sie still.
Gültige alternative Lösungen bleiben möglich. Einzigartigkeit wird nicht behauptet.

`noSolutionInSearchDomain` bedeutet nur: im begrenzten Suchraster keine Lösung
gefunden. `budgetExceeded`/Timeout beweisen keine Unlösbarkeit. Kandidaten ohne
geprüfte Lösung werden verworfen. Grenzen pro Kandidat: 250.000 Simulationsschritte,
1.200 Versuche; pro Worker 2 Sekunden, höchstens drei Seedversuche im Service.
Der Isolate wird beendet und seine Ports werden geschlossen. Die UI bleibt bedienbar.

## Schwierigkeit und Ähnlichkeit

| Stufe | Verifizierte Merkmale der g1-Familien |
| --- | --- |
| EINFACH | Ein notwendiger PAUSE-Eingriff, gut beobachtbares Tor |
| MITTEL | Zwei PAUSE-Zeitpunkte oder ein REWIND mit echter Historie |
| SCHWIERIG | Zwei Eingriffe, RESET und REWIND, unterschiedliche Phasen |
| EXPERTE | Drei/vier Hindernisse, alle Werkzeuge, Rotation/Aktivierung und Reihenfolge |

Die Bewertung nutzt nachgewiesene Mindestaktionen, Werkzeugtypen, Historie,
Aktivierungsplanung, Rotation, getestete Reihenfolgeänderungen und das geprüfte
Timingfenster. Sie zählt nicht allein Objekte. INFINITE ordnet Räume 1–5 EINFACH,
6–12 MITTEL, 13–24 SCHWIERIG und ab 25 EXPERTE zu. Das ist eine regelbasierte
Einstufung; eine langfristige Kalibrierung durch Spielertests bleibt sinnvoll.

Der Fingerprint normalisiert Strecke, Anordnung, Bewegungsarten/-phasen,
Werkzeugstrategie und Einsatzzeiten. IDs, Texte, Farben und Seeds beeinflussen
Ähnlichkeit nicht. Der Grenzwert 0,90 verwirft nahe Nachbarn zu den jüngsten Räumen.
Gleiche Werkzeugfolgen können trotzdem vorkommen; der Messbericht zählt sie offen.

## Hybrider Betrieb und lokaler Fortschritt

`assets/generated/g1/` enthält **366** vollständige geprüfte Datensätze und einen
Index. Je Schwierigkeit stehen 32 Blattpfade als Fallback zur Verfügung. Es werden
nur benötigte Blätter geladen; der Challenge-Cache ist auf acht, der Snapshot-Cache
auf neun Einträge begrenzt. Metadaten und bisherige Abschlüsse bleiben gespeichert.
Fallback prüft bis zu 32 Blätter, bevorzugt mechanische Distanz zu jüngsten Räumen
und zeigt eine Reserve-Meldung. Wenn notwendig, darf ein älterer Raum erneut kommen.
Auch INFINITE ist keine Zusage unbegrenzt einzigartiger Aufgaben.

Mode-Schema 1 liegt neben den unveränderten Story-/Settings-Schlüsseln.
Ein vollständiger Leveldatensatz wird vor seinem Indexeintrag gesichert. Checkpoints
schreiben keinen unveränderten Gesamtindex erneut. Zukünftige Schemata bleiben
schreibgeschützt; Fehler bieten Wiederholen. Sitzungstokens verhindern veraltete
Callbacks. Zurücksetzen löscht beide Fortschrittsbereiche und behält Einstellungen.

DAILY benutzt `utc-epoch-day-mod366-g1`: UTC-Tagesordinal modulo 366 wählt einen
festen Archivpfad. Datumsseed und eigentlicher Levelseed sind separat gespeichert.
Gleiches Datum und g1 ergeben überall dieselbe Aufgabe, ohne Netzwerk. Nach 366
Tagen wiederholt sich der Katalog. Bereits geöffnete Tage behalten ihre Definition
auch über Mitternacht; Karte und neue Öffnungen wechseln zum neuen UTC-Tag.
Geräteuhren können verstellt werden; es gibt keine globale Wettbewerbszusage.

## Archiv und Messung prüfen

```sh
dart run tool/build_generated_assets.dart --verify
dart run tool/generation_benchmark.dart --count 1000 --output build/reports/generation-benchmark.json
flutter test test/generation_test.dart test/generated_assets_test.dart test/generation_service_test.dart test/mode_storage_test.dart
```

Der Builder erzeugte den eingefrorenen Katalog aus 1029 Kandidaten: 366 angenommen,
428 ohne Lösung im Suchraster, 235 zu ähnlich. Ein normaler erneuter Aufruf verweigert
Überschreiben (Exit 64); `--verify` berechnet dieselben Daten und vergleicht Bytes.

Der separate tatsächliche 1000er-Messlauf ergab **393 angenommen, 607 verworfen**
(268 ohne gefundene Rasterlösung, 339 zu ähnlich), **keine Validierungsfehler**.
Der vollständige Rohbericht steht in [qa/generation-benchmark-1.1.json](qa/generation-benchmark-1.1.json),
Einordnung und offene Android-Messungen in [verification-1.1.md](verification-1.1.md).
