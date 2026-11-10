# Phase 2 · Übergabestand

Basis: vorhandene Phase-1-Architektur auf `a9c5a6c`; Arbeit auf
`feat/release-1.0`. Keine Neuentwicklung eines zweiten Frameworks und kein Generator.

- Flutter 3.47.9 / Dart 3.13.7, JDK 21 und Android SDK 36 im Workspace aktiviert.
  Bestehende lokalisierte Navigationstests und Material-Übergangsannahmen vor
  Erweiterung korrigiert: Phase-1-Basis anschließend 25/25 Tests erfolgreich.
- Drei deterministische Objektwerkzeuge, mehrere Hindernisse, echte Historie,
  Swept-Kollisionen und versionierte Snapshot-Wiederaufnahme implementiert.
- 20 handgestaltete Räume in vier Kapiteln, dokumentierte Ziele und Lösungen;
  125 Kampagnen-Prüfungen über denselben Domainkern wie die App.
- Vollständige native Material-3-Oberflächen, Drag/Tippen, alternative Eingabe,
  Fortschritt, Einstellungen, lokale Klänge und Effekte integriert.
- Unabhängiger Review abgeschlossen. Zwei bestätigte Persistenzprobleme und ein
  bei realistischer Safe Area reproduzierter Layoutüberlauf behoben.
- Nach Festlegung von `ch.nemeda.deadbutton`: 188 Flutter- und 26 Python-Tests
  erfolgreich; Analyze sauber. Finale ID im gebauten unsignierten AAB geprüft.
  Debug-APK und unsigniertes Release-AAB real gebaut und geprüft.
- Native Abnahme blockiert: Zwei Software-Emulatorimages ohne KVM scheiterten
  vor einem bestätigten App-Start. Kein Gerätetest als bestanden ausgegeben.
- Keine Produktionssignierung, kein Store-Upload, kein Merge und keine
  Veröffentlichung der Cloud-Umgebung.

Nachweise und offene Freigaben: [verification.md](verification.md),
[review.md](review.md), [Release-Checkliste](release/checklist.md).
Die Codeänderungen sind als [Draft-PR #1](https://github.com/dev-nemeda/dead-button/pull/1)
zur Prüfung übergeben. Phase 3 wird für die vorhandene Kampagne nicht benötigt.
