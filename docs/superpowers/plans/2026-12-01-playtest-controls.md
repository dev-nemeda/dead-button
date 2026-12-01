# Playtest Controls Implementation Plan

> **For agentic workers:** Execute inline with superpowers:executing-plans.

**Goal:** Das Handyfeedback im bestehenden PULSE-Spiel durch klare Erfolgsaktionen umsetzen.

**Architecture:** Nur native Material-3-Präsentation ändern. GameSession und
PulseSimulation bleiben die Quelle für Zustand, Zeitfluss und Werkzeugregeln.

**Tech Stack:** Gepinntes Flutter 3.47.9 / Dart 3.13.7, Flame, Material 3, JDK 21.

**Spec:** `docs/superpowers/specs/2026-12-01-playtest-controls.md`.

## Global Constraints

- Vorhandenen Countdown, 70-%-Tempo und Zielwahl-Pause erhalten.
- Story-Level und g1-Archiv bytegleich lassen.
- Keine neue Abhängigkeit und keine produktive Signierung/Veröffentlichung.
- Mindestens 48 dp, Light/Dark, große Schrift, schmale und niedrige Ansichten.

## Review Focus

- Erfolg darf keinen versehentlichen Neustart über das bisherige Icon auslösen.
- STORY und INFINITE wechseln wirklich zum nächsten Raum.
- DAILY und letzter Storyraum bieten ausschließlich verfügbare Ziele.
- Während verzögerter Generierung bleiben Zurück/LEVELS und Doppeltipp-Schutz korrekt.
- Kompakte Erfolgsaktionen passen bei Schriftfaktor 1.8 und Safe Areas.

### Task 1: Erfolgssteuerung und Regressionen

**Files:** `lib/screens/game_screen.dart`, `test/app_test.dart`,
`test/mode_ui_test.dart`, `test/game_interaction_test.dart`.

**Interfaces:** `primary-game-action` bleibt die kontextabhängige Hauptaktion;
`success-levels-action` und `replay-game-action` kennzeichnen die Nebenaktionen.
Vorhandene `_continueAfterWin`, `_showLevels` und `GameSession.restart` verwenden.

- [x] Neue Verhaltensassertionen zuerst schreiben und rot beobachten.
- [x] Tonale LEVELS-Aktion links, primäres WEITER rechts statt Neustart-Icon.
- [x] Erneutspielen separat erhalten; nach Erfolg Werkzeugbuttons ausblenden.
- [x] Endfälle, tatsächliche Navigation und kompakte Layouts grün prüfen.

### Task 2: Gesamtprüfung und Übergabe

**Files:** `DESIGN.md`, `docs/qa/`, neue Prüfnotiz und PR-Beschreibung.

- [x] Formatierung, Analyze und gesamte Flutter-Suite ausführen.
- [x] 1000 Kandidaten messen, g1-Archiv und unveränderte Storydaten prüfen.
- [x] Verfügbare Android-Build-/Installationsprüfungen ehrlich dokumentieren.
- [x] Änderungen prüfen und Draft-PR gegen 1.1 zur Übergabe vorbereiten.

## Nachweise

645 Flutter-Tests, 30 Python-Tests, Analyze und Formatierung bestanden. Der
1000er-Lauf, bytegleiches Archiv, Test-APK, unsigniertes AAB und tatsächlicher
Android-Story-Sieg mit Weiterwechsel sind im
[Prüfbericht](../../verification-playtest-ux.md) dokumentiert. Produktionssignierung,
physische Geräteabnahme und die dort benannten nativen Einzelprüfungen bleiben offen.
