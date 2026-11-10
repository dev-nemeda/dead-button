## Ergebnis

DEAD BUTTON erweitert die unveränderten 20 Story-Räume um offline generierte,
mit derselben PulseSimulation geprüfte INFINITE-Rätsel und einen versionierten
DAILY-Katalog. Seeds, Definitionen und Lösungen bleiben gespeichert; begrenzte
Isolates und geprüfte Fallbacks halten die UI bedienbar. g1 ist archiviert, DAILY
wiederholt 366 Aufgaben zyklisch. Kein Backend, Tracking, Werbung oder neue Abhängigkeit.

Das reale Handyfeedback ist berücksichtigt: 3-s-Countdown, ruhiges Standardtempo,
stillstehende Zeit während der Zielwahl und WEITER als Hauptaktion nach Erfolg.
Gültige Alternativlösungen bleiben erlaubt. Alte Story-Saves/Settings/App-ID und
Signierungskonfiguration bleiben erhalten; Ziel 1.1.0+110.

## Nachweis

- 643 Flutter-Tests mit Coverage, Analyze ohne Befunde; 30 Python-Tests bestanden.
- 1000 Kandidaten: 393 validiert, 607 verworfen (268 ohne Rasterlösung, 339 ähnlich),
  keine Validierungsfehler; echte Rohwerte und wiederkehrende Strategien dokumentiert.
- Alle 366 Archivlösungen, gemischte ±12-Tick-Grenzen, ausgelassene Aktionen,
  Timeout/Fallback, Speicherung, Legacy-Snapshot und 20 Storyräume geprüft.
- Profile-APK und unsigniertes Release-AAB gebaut; Identität/Manifest,
  bundletool und statische 16-KB-/ZIP-Ausrichtung tatsächlich geprüft.
- Unabhängiger Review: drei konkrete Befunde behoben, Regressionen RED→GREEN.
- Tatsächlicher Software-ATD-Smoke und gesäte Upgradefixture separat dokumentiert;
  keine erfundenen physischen Tests oder Performancewerte.

[Integrierter Prüfbericht](https://github.com/dev-nemeda/dead-button/blob/feat/generation-1.1/docs/verification-1.1.md) ·
[Generator und Grenzen](https://github.com/dev-nemeda/dead-button/blob/feat/generation-1.1/docs/generation.md) ·
[Release-Checkliste](https://github.com/dev-nemeda/dead-button/blob/feat/generation-1.1/docs/release/1.1/checklist.md)

## Noch vor Google Play

Physische Abnahme/60-FPS-/16-KB-Laufzeit, finale native Storegrafiken und
Screenshots, Anbieter/Kontakt/öffentliche Datenschutz-URL, Console-Angaben und
gegebenenfalls Testtrack, ausdrückliche Produktionssignier- und Rolloutfreigabe.
Laut Inhaber wurde noch keine Version in Play veröffentlicht. Keine Signierung
mit Produktionsschlüssel, kein Console-Upload, kein Merge oder Cloud-Release.

Dieser Draft baut auf dem noch offenen 1.0-Draft #1 (`feat/release-1.0`) auf.
Der Eingangscommit 9137e54 bewahrt die bereits lokal finalisierte Schweizer
Application-ID und die 1.0-Testübergabe; der eigentliche Generator folgt separat.
Der Basisbranch macht den Phase-3-Diff separat prüfbar. Vor einem späteren Merge
beide Drafts in Reihenfolge integrieren beziehungsweise diesen PR auf main umstellen.
