# Tatsächlicher Teilprüfstand · Release 1.1

Historischer Teilstand vor der Root-Integration. Aktuelle vollständige Ergebnisse,
643 Flutter-Tests, 1000er-Messung und tatsächliche 1.1-Artefakte stehen im
[integrierten 1.1-Prüfbericht](../../verification-1.1.md).
Die Release-Notes wurden danach um Bedienungsänderungen ergänzt und erneut
gemessen: Deutsch 343, Englisch 327 Zeichen, jeweils unter 500.

Stand: **2026-11-10 UTC**. Diese Ergebnisse stammen aus der abgegrenzten
Release-Vorbereitung. Toolchain-Umgebung wurde aus der vorhandenen lokalen
Einrichtung geladen; keine SDK-Pfade werden dafür neu ins Repository geschrieben.
Flutter-/Android-Builds und der Generator-Benchmark werden von der Integration
ausgeführt und hier nicht als bereits bestanden ausgegeben.

| Tatsächlich ausgeführte Prüfung | Beobachtetes Ergebnis |
| --- | --- |
| Baseline `python 3 -m unittest discover -s tool -p test_verify_release.py` | **23 Tests bestanden**, Exit **0**. |
| Neue 1.1-Fixture/Regressionsfälle vor Änderung der Verifier-Standards | **27 Tests**, **9 erwartete Fehlschläge**, Exit **1**: 1.1 noch abgelehnt und die alte lokale Fassung noch standardmäßig angenommen. |
| `python 3 -m unittest discover -s tool -p test_verify_release.py` nach Änderung | **27 Tests bestanden**, Exit **0**. Neue Fälle decken alte lokale Version 1.0.0/100, explizite historische Overrides, paketfremde AndroidX-Permissions und die exakte DUMP-Receiver-Ausnahme ab. Der Test gegen die alte Application-ID bleibt erhalten. |
| `python 3 -m unittest discover -s tool -p 'test_*.py'` | **30 Tests bestanden**, Exit **0**, einschließlich der bestehenden ELF-Gate-Tests. Das ist ein Test von Prüflogik/Fixtures, keine Prüfung eines neuen 1.1-AAB. |
| `python 3 tool/verify_release.py` | Exit **0**. Quellmanifest, Backup-/Transfer-Ausschlüsse, bestehende Store-Textlängen und markierte SVG-Abmessungen bestanden. Ausgabe nennt Merge-Manifest, AAB, Upload-Zertifikat, Console, 16-KB-Runtime und native Geräte ausdrücklich als **nicht geprüft**. |
| `python 3 -m py_compile tool/verify_release.py tool/test_verify_release.py` | Exit **0**. |
| `sha256sum assets/levels/campaign.json` | `8fca1559f913e1fa28d4b9f0bf80139f5b73a107568353a5b2e26c6493d51e8b`, entspricht dem archivierten Story-Hash. |
| Acht offizielle Quellen per HTTPS mit geerbtem Proxy/CA, TLS aktiv | Jeweils HTTP **200**, Rechercheprozesse Exit **0**. URLs, Inhalte und sichtbare Änderungsstände in [requirements.md](requirements.md). |
| DE/EN-Release-Notes mit Python als Unicode-Text gezählt | Deutsch **330**, Englisch **295** Zeichen ohne abschließenden Zeilenumbruch; beide unter 500, Exit **0**. |
| Relative Markdown-Links unter `docs/release/1.1/` geprüft | **11** lokale Zielpfade vorhanden, Exit **0**. |
| Workflow mit vorhandenem PyYAML geparst, Benchmark/Timeouts/Report-Artefakt geprüft | Exit **0**: exakter 1000er-Aufruf, 15-Minuten-Schritt, 60-Minuten-Job, `build/reports/` und `always()`-Upload unter `dead-button-1.1-checks`. Keine CI-Ausführung daraus abgeleitet. |
| `git diff --check` | Exit **0** zum Prüfzeitpunkt. |

Die Tests behalten die Ablehnung von INTERNET und SDK-spezifischen Permissions,
fremden exportierten Komponenten, Target 35, fehlerhafter ID/Version, Backup-/
Debugflags, defektem XML/ZIP und Signaturdateien im unsignierten AAB-Gate bei.
Die enge AndroidX-Permission akzeptiert nur den zur Manifest-Paket-ID passenden
Namen und Signatur-Schutz (`signature` oder den bisherigen Bundletool-Wert
`0x00000002`). Andere Receiver/Services erhalten durch einen DUMP-Eintrag keine
Freigabe. Es wurden keine zusätzlichen Release-Permissions erlaubt.

## Noch nicht in diesem Teilumfang nachgewiesen

Die frühere vollständige 1.0-Basis hatte 188 Flutter- und 26 Python-Tests.
Diese historischen Zahlen werden nicht als 1.1-Ergebnis übernommen. Der
[Projektprüfbericht](../../verification.md) enthält die damaligen Android-
Artefakte und die fehlgeschlagenen Software-Emulatorstarts vor App-Ausführung.
Es liegt dadurch weiterhin keine physische Geräteabnahme vor.

Für diese Teilübergabe wurden kein Flutter-Testlauf, kein Android-Build, kein
1000er-Benchmark, keine 1.1-Bundletool-/ELF-/APK-Ausrichtungsprüfung, keine native
1.1-Laufzeitabnahme und kein erfolgreicher CI-Lauf behauptet. Die Konfiguration
des CI-Benchmarks ist kein Messresultat. Den tatsächlichen integrierten 1.1-Stand
vor Release im Projektprüfbericht ergänzen und mit der
[Checkliste](checklist.md) abgleichen.

Signierungskonfiguration blieb erhalten. Keine Keystores oder Produktionsschlüssel
erzeugt/verwendet, keine Produktionssignierung, kein Console-Upload, kein
Testtrack-/Produktions-Rollout und keine Cloud-Veröffentlichung ausgeführt.
