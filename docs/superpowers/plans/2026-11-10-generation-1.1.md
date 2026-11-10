# DEAD BUTTON 1.1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans for root implementation. Independent rotation, mode data/UI and release preparation use focused parallel agents with disjoint ownership. Steps use checkbox syntax for tracking.

**Goal:** Offline-Generator/Solver, INFINITE und reproduzierbare Daily Challenge als stabiles 1.1-Update.
**Architecture:** Bestehende PulseSimulation bleibt einzige Regelinstanz; versionierter Generator, begrenzte Suche im Isolate, geprüfte Fallbacks. Separater Modespeicher schützt Story 1.0.
**Tech Stack:** Vorhandenes Flutter/Dart, Flame, Material 3, SharedPreferencesAsync; keine neue Abhängigkeit.
**Spec:** docs/superpowers/specs/2026-11-10-generation-design.md und Phase-3-Auftrag.

## Global Constraints

Application-ID ch.nemeda.deadbutton; Version 1.1.0+110; keine Play-Vorversion laut Inhaber.
60 Hz; PAUSE 180 Ticks, REWIND bis 120 echte Historienticks, RESET objektbezogen.
20 Story-Level bytegleich; bestehende Einstellungen/Spielstände und Signierkonfiguration erhalten.
Offline; keine Werbung, IAP, Accounts, Backend, neue Permissions oder externe KI.
Keine Produktionssignierung, Store-/Cloud-Veröffentlichung oder Merge.

## Review Focus

- Alte laufende Story-Snapshots müssen trotz Erweiterung der Objektdefinition dieselbe Signatur behalten.
- Isolate-Timeout/Fehler, doppelte Aufrufe und Navigation dürfen UI/Ports nicht blockieren oder stale Fortschritt speichern.
- Seed/Version/Config und archivierte Tagesdaten dürfen nach Updates nicht still umgedeutet werden.
- Ungültige/future Modespeicher dürfen Story, Einstellungen und Originalsicherung nicht überschreiben.
- Solver-Budget ist keine Unlösbarkeitsaussage; harte Timing-/Trivialitäts-/Ähnlichkeitsfilter vor Freigabe.

### Task 1: Bestehenden Stand sichern

- [ ] Baseline `flutter test --no-pub` und Python-Suite ausführen; konkrete Fehler beheben.
- [ ] Story-Hashes und Snapshot aus 1.0 als Regression festhalten.
- [ ] Bestehende lokale ID-Änderungen separat erhalten und Featurebranch erstellen.

### Task 2: Rotierende Objekte (rotation agent)

**Files:** lib/levels/level_definition.dart, lib/game/{objects/geometry.dart,simulation/pulse_simulation.dart,engine/scene_renderer.dart}, test/rotation_test.dart.
**Interfaces:** motion=rotation, ObjectDefinition.isRotating, positionAtTick/rectAtTick; MotionTick und Werkzeuge weiterverwenden.
- [ ] RED: Rotation, Pause/Rewind/Reset, Swept-Kollision, Legacy-Snapshot/Story-JSON.
- [ ] Ganzzahlige 32-Richtungsrotation und konservative Capsule-Sweeps implementieren.
- [ ] Gezielte und vollständige Tests ausführen; Resultate berichten.

### Task 3: Generator und Solver (root)

**Files:** lib/generation/{generated_level.dart,level_generator.dart,level_solver.dart,quality.dart}, test/generation_test.dart, test/solver_test.dart.
**Interfaces:** exakte Signaturen im Entwurf; GeneratedLevel.toJson/fromJson für Worker/Speicher.
- [ ] RED: Seed-Gleichheit, unterschiedliche Seeds, Geometrie, Werkzeugbudget, echte Lösung, Grenzen und ehrliche Suchstatus.
- [ ] Mechanische Kandidaten, deterministischer PRNG, produktive Projektion/Suche und Gesamtvalidierung implementieren.
- [ ] Mindestaktionen/Fairness, Schwierigkeitswerte und spielerische Ähnlichkeit prüfen.
- [ ] Tests GREEN; vollständigen Story-Regressionslauf ausführen.

### Task 4: Hybrid-Korpus und Messlauf (root)

**Files:** tool/generation_benchmark.dart, tool/build_generated_assets.dart, assets/generated/g1/, test/generated_assets_test.dart.
- [ ] Geprüfte Fallbacks und 366 eingefrorene Kalendereinträge erzeugen; Blattzugriff testen.
- [ ] Mindestens 1000 Kandidaten durch produktiven Generator/Solver prüfen und reale JSON-/Markdown-Messwerte ausgeben.
- [ ] Wiederkehrende Muster, Ablehnungen, Laufzeiten und Schwierigkeit dokumentieren; keine erfundenen Quoten.

### Task 5: Modespeicher und Service (mode_data agent)

**Files:** lib/modes/, test/mode_storage_test.dart, test/generation_service_test.dart.
**Interfaces:** ModeController/GeneratedRun/GenerationService aus Entwurf, Root-Generatormodelle konsumieren.
- [ ] RED: 1.0-Daten unverändert, Versionsschutz, Seed-Replay, Freischaltung, Daily/Attempts, stale Tokens, Timeout/Fallback.
- [ ] Asynchronen separaten Store, begrenzten Isolate-Service und Coordinator implementieren.
- [ ] Fehlerbehandlung/Retry und Port-Cleanup prüfen; Ergebnisse berichten.

### Task 6: Material-Modi und Spielsitzungen (mode_ui agent)

**Files:** lib/screens/{levels,home,game,settings}_screen.dart, lib/app/dead_button_app.dart, lib/main.dart, lib/game/engine/game_session.dart; test/mode_ui_test.dart und betroffene Widgettests.
- [ ] RED: Story/Infinite/Daily-Navigation, Erfolg/Fortsetzen/Replay, Attempts und Reset beider Bereiche.
- [ ] Bestehende Screens mit ModeController verbinden, Loader/Fehlerfälle, aktuelle Schwierigkeit und paginierte Historie.
- [ ] 320×568/568×320, große Schrift, Insets und Lifecycle testen; vorhandene Storytests erhalten.

### Task 7: Release 1.1 (release agent)

**Files:** pubspec.yaml Versionzeile, tool/{verify_release,test_verify_release}.py, .github/workflows/ci.yml, store/release-notes/, docs/release/1.1/.
- [ ] 1.1.0+110 und korrekte ID-Erwartung prüfen; Signierungskonfiguration erhalten.
- [ ] Aktuelle offizielle Play-Anforderungen recherchieren; DE/EN-Notes, Checkliste und CI-Korpuslauf ergänzen.
- [ ] Checks ausführen und unverifizierte externe Schritte offen lassen.

### Task 8: Integration, Review und Übergabe (root)

- [ ] Alle Tests, Analyze, Formatierung, 1000er-Korpus und Android-APK/AAB prüfen.
- [ ] Story-Bytehash und Legacy-Snapshot erneut prüfen; unabhängigen Review durchführen, wesentliche Befunde beheben.
- [ ] README/AGENTS/Prüfbericht aktualisieren, tatsächliche Limitationen festhalten.
- [ ] Änderungen committen und als nachvollziehbaren GitHub-Draft-PR übergeben.
