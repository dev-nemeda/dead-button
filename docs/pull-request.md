# DEAD BUTTON 0.1.0: Flutter/Flame-Grundlage und erste Puzzle-Szene

## Änderung

Initialisiert ein echtes Android-Flutter-Projekt. PULSE folgt einem festen Weg;
PAUSE hält eine bewegliche Barriere an. Ohne Eingriff endet der Lauf in einer
Kollision, mit passendem Timing erreicht PULSE das Ziel. Neustart löscht den
Spielzustand und ausstehende Befehle.

Reiner Dart-Simulationskern mit festen 60-Hz-Ticks, Flame-Rendering, Material-3-
Startbildschirm, Levelauswahl, lokal gespeicherten Einstellungen/Fortschritt,
lokalen Audioassets und automatisierten Unit-/Widget-Tests. Dark/Light/System-
Design, Safe Areas, große Touch-Ziele und reduzierte Menüanimationen sind vorgesehen.
Keine Werbung, Tracking, Backendpflicht, Levelgenerierung oder REWIND.

## Prüfung und Einschränkungen

- JSON, Android-XML, WAV, Shell-Syntax und Android-Ressourcenkompilierung mit aapt2 geprüft.
- Android SDK 36/Build Tools 36.0.0 installiert, Gradle-Wrapper mit Prüfsumme verifiziert.
- **Flutter analyze, Tests und APK-Build nicht ausgeführt:** Dart-SDK-Download
  wird in der aktuellen Cloud-Umgebung mit Proxy-CONNECT HTTP 403 blockiert.
- `pubspec.lock` muss nach erstem erfolgreichen `flutter pub get` ergänzt werden.
- CI ist eingerichtet; ein erfolgreicher Lauf wurde noch nicht beobachtet.
- **Android-Emulator-/Gerätetests und native visuelle Abnahme ausdrücklich offen.**
- Unabhängiger Source-Review durchgeführt; Gameplay-Layout und dynamische
  Reduced-Motion-Übergänge angepasst. Die neuen Regressionstests sind noch nicht ausgeführt.
- Offenes kleines Review-Thema: Canvas-Labels auf kleinen Szenen skalieren nicht mit der Systemschrift.

Dies ist ein **Draft-PR** bis zur erfolgreichen Ausführung dieser Prüfungen.
Details: `docs/verification.md`. Voraussetzungen für die nächste Phase:
`docs/phase-2.md`.
