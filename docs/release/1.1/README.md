# DEAD BUTTON 1.1 · Release-Vorbereitung

Aktuelle [manuelle Dateiübergabe vom 11. November 2026](manual-handoff.md): AAB,
sieben native Screenshots, fertige PNG-Grafiken, Storetexte und Signierhilfen.
Der Inhaber veröffentlicht selbst; keine weitere API-Einrichtung erforderlich.

Stand: **2026-11-10 UTC**. Ziel ist `1.1.0+110` mit unveränderter
Application-ID `ch.nemeda.deadbutton`. Laut Inhaber ist noch keine Fassung in
Play Console veröffentlicht. `110` liegt über dem bisherigen lokalen Code
`100`; das ist kein Nachweis eines Console-Uploads oder einer Store-Freigabe.

Diese Unterlagen ergänzen die historischen 1.0-Unterlagen im übergeordneten
Verzeichnis. Deren damalige Prüfstände und Artefakt-Hashes bleiben erhalten.
Für 1.1 gelten die [aktuellen Anforderungen](requirements.md), die
[Checkliste](checklist.md) und der [tatsächliche Teilprüfstand](verification.md).
Der [Projektprüfbericht](../../verification-1.1.md) hält die integrierten App-Prüfungen
fest; Ergebnisse von 1.0 ersetzen keine 1.1-Prüfung.

## Inhalt und Datenschutz

- **INFINITE:** generierte Rätsel mit lokalem Fortschritt und gespeicherten
  Levelaufzeichnungen. Die Generierung ist begrenzt; geprüfte, mitgelieferte
  Aufgaben dienen als Fallback. Keine unbegrenzt einzigartigen Rätsel versprechen.
- **DAILY:** vollständig offline, Zuordnung nach UTC-Kalendertag zu einem festen
  Katalog mit **366 zyklisch wiederkehrenden Aufgaben**. Generatorversion und
  gespeicherte Tagesaufzeichnungen bleiben archiviert. Keine globale Rangliste,
  synchronisierte Uhr oder globale Wettbewerbsfairness versprechen.
- **STORY:** die 20 handgestalteten Level bleiben erhalten. Erwarteter und in
  diesem Teilumfang erneut beobachteter SHA-256 von `assets/levels/campaign.json`:
  `8fca1559f913e1fa28d4b9f0bf80139f5b73a107568353a5b2e26c6493d51e8b`.
  Bestehende Spielstände und Einstellungen müssen im integrierten Regressionstest
  zusätzlich geprüft werden.
- **Lokale Daten:** Seeds, Generator-/Konfigurationsversion, Leveldefinitionen,
  Lösung, Tagesdatum, Versuche, Fortschritt und laufende Sitzung ergänzen den
  lokalen Modespeicher. Keine zusätzliche Datenerhebung oder Weitergabe durch
  die App ist vorgesehen; kein Konto, Backend, Tracking, Werbung oder Cloud-Sync.
  Die finalen Abhängigkeiten und das Release-Merge-Manifest bleiben zu prüfen.

Vorbereitete Release-Notes: [Deutsch](../../../store/release-notes/1.1.0/de-DE.txt)
und [Englisch](../../../store/release-notes/1.1.0/en-US.txt). Beide Texte sind
Entwürfe für den tatsächlich abgenommenen 1.1-Build. Sie erlauben keinen Upload.
Die Store-Beschreibungen und Datenschutzentwürfe enthalten die 1.1-Modi und ihren
lokalen Speicherumfang. Anbieterangaben, URL und finale Abnahme bleiben offen.

## Artefakt- und Freigabegrenze

Die vorhandene Signierungskonfiguration bleibt erhalten; ohne gesondert
autorisierte externe Signierungswerte wird ein **unsigniertes Review-AAB**
erwartet. In dieser Vorbereitung werden keine Produktionsschlüssel erzeugt oder
verwendet und keine Console-Aktionen ausgeführt. Ein unsigniertes AAB ist kein
installierbares oder hochladbares Release.

`tool/verify_release.py` erwartet jetzt standardmäßig `1.1.0` / `110` und
`ch.nemeda.deadbutton`. Die engen AndroidX-Ausnahmen und die Ablehnung signierter
Dateien durch `--aab` bleiben bestehen. Bei bewusster Nachprüfung alter lokaler
1.0-Artefakte müssen `--version 1.0.0 --version-code 100` explizit angegeben werden.
Dadurch werden alte Prüfdaten nicht zu 1.1-Nachweisen.

CI führt nach der Flutter-Suite den echten Generator-/Solver-Lauf aus:

```sh
dart run tool/generation_benchmark.dart --count 1000 --output build/reports/generation-benchmark.json
```

`build/reports/`, Coverage und die Android-Prüfartefakte werden unter
`dead-button-1.1-checks` gesichert, auch bei späteren Fehlschlägen. Das Job-Limit
beträgt 60 Minuten, das Benchmark-Limit 15 Minuten. Das Konfigurieren dieses
Schritts behauptet keinen bereits erfolgreichen CI- oder Benchmark-Lauf.
