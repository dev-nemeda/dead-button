# DEAD BUTTON 1.1 · verbindlicher Implementierungsentwurf

Der Phase-3-Auftrag ist die Ausführungsvorgabe. Die folgenden technischen Details
sind Implementierungsentscheidungen, keine zusätzlich behaupteten Nutzerfreigaben.

## Bestehende Grundlage

- Flutter 3.47.9, Flame, reine 60-Hz-PulseSimulation, drei objektbezogene Werkzeuge.
- Application-ID ch.nemeda.deadbutton bleibt erhalten. Version 1.1.0+110.
- Laut Inhaber ist noch keine Version in Play Console veröffentlicht. Keine
  Produktionssignierung oder Geräteabnahme aus der Auftragsprämisse ableiten.
- Story-Datei assets/levels/campaign.json bleibt bytegleich:
  8fca1559f913e1fa28d4b9f0bf80139f5b73a107568353a5b2e26c6493d51e8b.
- Vorhandene lokale Änderungen zur finalen 1.0-App-ID erhalten, nicht erneut bauen.

## Ansatz und Alternativen

Ein rein zufälliger Hindernisverteiler liefert schlechte Trefferquoten. Ein
uneingeschränkter globaler Solver ist auf Handys zu teuer. Stattdessen erzeugt
g1 parametrisierte orthogonale Routen mit mechanischen Zeit-/Phasenbedingungen.
Ein begrenzter Solver untersucht Werkzeug/Objekt/Zeit-Kombinationen und spielt
gefundene Gesamtstrategien durch die unveränderte produktive Simulation.

Hybrid: Laufzeitgenerierung in einem abbrechbaren Isolate für INFINITE;
vorab durch denselben Kern geprüfte Level als Fallback. DAILY verwendet einen
versionierten, mitgelieferten Kalenderkatalog (366 Aufgaben, zyklisch). Dadurch
erzeugt ein langsames Gerät nicht eine andere Tagesaufgabe als ein schnelles.
Datumsseed ist der UTC-Kalendertag; Zuordnung und Katalog g1 bleiben archiviert.
Keine Behauptung unbegrenzt einzigartiger Tagesaufgaben oder globaler Fairness.

## Domäne und Nachweise

- Eigener eingefrorener 32-Bit-PRNG statt SDK-Random/Wallclock. Gleicher Seed,
  Schwierigkeitsgrad, Generator-/Konfigurationsversion erzeugt gleiche Daten.
- Generator g1 erzeugt 1–4 relevante Hindernisse, unterschiedliche Routen,
  Bewegungsperioden, Phasen, Aktivierungspunkte und Werkzeugfolgen.
- Rotation ergänzt bestehende ObjectDefinition, ObjectState.motionTick und
  PulseSimulation. JSON motion=rotation; Zentrum (fixed,min), min=max;
  width=Dicke, height=Stablänge, Umlauf=2*halfPeriodTicks. 32 feste ganzzahlige
  Richtungen und konservative Swept-Capsule-Kollisionen. Lineare Altdaten und
  deren toJson/Simulationssignatur bleiben exakt kompatibel.
- Solver projiziert unabhängige Hindernisse auf dieselbe PulseSimulation.
  Kein Objekt-Objekt-Einfluss und keine Steuerung von PULSE: ein unverändert
  kollidierendes Hindernis benötigt mindestens eine eigene Aktion. Wenn eine
  Lösung genau eine Aktion je relevantem Objekt benötigt, ist n ein bewiesenes
  Aktionsminimum. Nur solche Kandidaten werden in g1 freigegeben.
- Systematische Suche in begrenzten Zeitrastern; alle einzelnen Ticks eines
  Fensters von mindestens ±12 Ticks werden durch die echte Simulation geprüft.
  Werkzeugbudgets global berücksichtigen, Gesamtstrategie erneut abspielen.
- Bounded search kann solved, noSolutionFound oder budgetExceeded melden.
  noSolutionFound ist kein mathematischer Unlösbarkeitsbeweis.
- Operationsgrenzen deterministisch; externe Zeitgrenze beendet den Worker,
  niemals heuristisch halbgeprüfte Aufgaben freigeben.
- Bewertung aus bewiesenem Minimum, Werkzeugvielfalt/-folge, Timingfenstern,
  Aktivierung, Rotation und Beobachtungsbedarf. Einfach/Mittel/Schwierig/Experte.
- Jedes neue Objekt lässt sämtliche grundsätzlich verfügbaren Werkzeuge zu.
  Werkzeugbudgets und reale Wirkungen bilden die Aufgabe; alternative korrekte
  Strategien sind erlaubt. Diese Entscheidung folgt dem späteren Nutzerfeedback.
- Ähnlichkeit berücksichtigt normalisierte Route/Anordnung, Bewegung, Werkzeuge
  und Lösung. Keine Farb-/Titel-/Seedunterschiede als spielerische Vielfalt zählen.

## Schnittstellen: Generator (Root)

`lib/generation/generated_level.dart`:

```
enum Difficulty { easy, medium, hard, expert } // .label: deutsche Bezeichnung
class GeneratedLevel {
  LevelDefinition level;
  int seed;
  String generatorVersion;
  Difficulty difficulty;
  List<ToolCommand> solution;
  Map<String, dynamic> assessment;
  Map<String, dynamic> configuration;
  Map<String, dynamic> fingerprint;
  Map<String, dynamic> toJson();
  factory GeneratedLevel.fromJson(Map<String, dynamic> json);
}
class GenerationLimits {
  const GenerationLimits({int maxSimulationSteps=250000, int maxTrials=1200});
}
class GenerationResult {
  GeneratedLevel? level;
  String? rejectionReason;
  Map<String, dynamic> metrics;
  Map<String, dynamic> toJson();
}
```

`lib/generation/level_generator.dart`:

```
class LevelGenerator {
  static const version = 'g1';
  GenerationResult generate({required int seed, required Difficulty difficulty,
    GenerationLimits limits=const GenerationLimits(),
    List<Map<String,dynamic>> recent=const []});
}
```

Eine Funktion erzeugt genau einen Kandidaten. Ein verworfener Kandidat wird nicht
heimlich durch einen anderen ersetzt. Der Service probiert begrenzt weitere Seeds
oder verwendet ein gekennzeichnetes Fallback. Gespeichert werden tatsächlicher
Seed, Version, gesamte Definition, Lösung, Bewertung und Konfiguration.

Assets `assets/generated/g1/index.json`:
```
{"schemaVersion":1,"generatorVersion":"g1",
  "fallbacks":{"easy":["assets/generated/g1/....json"],"medium":[],"hard":[],"expert":[]},
 "daily":["assets/generated/g1/....json", "...366 Einträge..."]}
```
Blätter enthalten GeneratedLevel.toJson; nur Index + benötigtes Blatt laden.
32 archivierte Fallback-Blätter je Schwierigkeitsgrad sind Teil des 366er-Katalogs.
Der Service rotiert ihre Reihenfolge und prüft mechanische Ähnlichkeit.

## Schnittstellen: Modi und Speicher (mode_data)

Eigener versionierter ModeRepository, asynchrones Key/Value-Store-Interface.
Produktivadapter SharedPreferencesAsync aus vorhandener Abhängigkeit; separate
Schlüssel für kompakten Index und einzelne unveränderliche Levelaufzeichnungen.
AppRepository/Story-Schema 1/2 nicht überschreiben oder umdeuten. Zukünftige
Modusschemata schreibgeschützt behandeln, korrupte Modi nie Storydaten löschen.

`lib/modes/mode_controller.dart` exportiert:
```
enum GeneratedMode { infinite, daily }
class GeneratedRun {
 GeneratedLevel challenge; GeneratedMode mode; int? index; String? date; int token;
}
class InfiniteSummary { int index; int seed; String generatorVersion;
 Difficulty difficulty; bool completed; }
class DailySummary { String date; bool completed; int attempts; }
class ModeController extends ChangeNotifier {
 ModeController({required ModeRepository repository, required GenerationService service,
   DateTime Function()? now});
 Future<void> initialize();
 bool get initialized; bool get busy;
 String? get error; String? get notice; String? get saveError;
 int get infiniteUnlocked; Set<int> get infiniteCompleted;
 List<InfiniteSummary> get infiniteHistory; DailySummary get daily;
 Future<GeneratedRun?> openInfinite([int? index]);
 Future<GeneratedRun?> openDaily([String? date]);
 Map<String,dynamic>? snapshotFor(GeneratedRun run);
 void saveRun(GeneratedRun run, Map<String,Object?> snapshot);
 void recordAttempt(GeneratedRun run);
 Future<void> complete(GeneratedRun run);
 Future<GeneratedRun?> next(GeneratedRun run);
 Future<void> resetProgress(); Future<void> retrySave();
}
```

GenerationService besitzt injizierbare Worker-/Assetloader für Tests. Produktiv:
separates Isolate mit Fehlerkanal, harter Zeitgrenze, Kill und Port-Cleanup.
INFINITE: maximal begrenzte Seeds versuchen; Fallback bei Timeout/Fehler; tatsächliche
Herkunft speichern. Bei zuletzt verwendeten Fallbacks andere Aufgabe auswählen.
DAILY: UTC-Datum → Epochentag → festes g1-Katalogblatt. Vergangene Tage und ihre
gespeicherten Aufzeichnungen nicht mit dem aktuellen Algorithmus überschreiben.
Vollständige Levelaufzeichnung pro Level separat; Listen laden nur Metadaten.
Fortschritt schaltet genau den nächsten Infinite-Index frei. Gesperrte Indizes
ablehnen, vergangene Levels über gespeicherte Daten erneut öffnen.
Zähler Attempts steigen bei tatsächlichem Neustart, nicht bei Resume/Navigation.
Stale Callbacks durch Sitzungstoken nach Reset oder neuem Öffnen abweisen. Aktivierte Daily-Läufe bleiben über Mitternacht an ihr Datum gebunden; explizite Datums-Replays dürfen über Mitternacht laden. Nur ein noch laufendes Standard-HEUTE-Laden wird bei Tageswechsel abgewiesen.

## Darstellung (mode_ui)

Optionaler ModeController in DeadButtonApp: bestehende Konstruktoren/Storytests
weiter unterstützen. main erstellt SharedPreferencesAsync-Adapter und Service.
Levels mit STORY/INFINITE-Auswahl und Daily-Karte, klare Schwierigkeit/Status,
gezieltes Laden/Erneutversuchen, vergangene Levels mit begrenzter Seitenlänge.
GameScreen optional GeneratedRun + ModeController. Session-Snapshot/Sieg/Versuch
an den jeweiligen Modus binden; Story-AppController unverändert nutzen.
INFINITE-Erfolg öffnet nächsten generierten Lauf; DAILY-Erfolg zeigt Tagesabschluss.
App-Lifecycle pausiert/speichert auch generierte Läufe, keine Nachholzeit.
Spielstandreset umfasst beide Speicherbereiche; Einstellungen bleiben erhalten.
Material 3, bestehende Palette, Safe Areas, 48 dp, System-Reduce-Motion.
Nach Nutzer-Gerätetest: Start-Countdown 3 reale Sekunden; ruhiges Tempo 0,7× als
persistierter Standard, Originaltempo 1× wählbar. Beim Werkzeug-Zielen hält die
Sessionzeit an; Wirkung bleibt 3 Spielsekunden. Erfolg nutzt Weiter als primäre
Aktion und Levels als klar sichtbare Navigation, Neustart ist sekundär.

## Prüfen und Release

- Baseline vollständig prüfen, Storydatei-Hashes und alte Snapshot-Signatur sichern.
- Unit-/Widgettests für Generator, Budgets, Solver, Zeitfenster, Rotation,
  Schwierigkeitsbewertung, Ähnlichkeit, Fallback, Isolate-Abbruch, Seed-/Modus-
  Speicherung, tägliche Reproduktion und Story-Regression.
- `tool/generation_benchmark.dart --count 1000 --output ...`: tatsächliche Zähler,
  Ablehnungsgründe, Generation-/Solver-Zeiten, Schwierigkeiten und Strategiemuster.
  Keine Sollwerte als Messresultate. Corpus + Fallbacks durch reale Simulation.
- Android-Application-ID/Signing-Konfiguration erhalten. Version 1.1.0+110,
  DE/EN-Release-Notes und aktuelle Play-Anforderungen recherchieren.
- Kein Produktionskey/Store-/Cloud-Publish. PR vorbereiten; offene native Abnahme
  und externe Inhaberschritte wahrheitsgemäß dokumentieren.
