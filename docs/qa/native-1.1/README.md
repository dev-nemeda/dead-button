# Tatsächlicher Android-Smoke · 1.1

2026-11-10 UTC, API 36/Android 16, AOSP-ATD x86_64, Softwareemulation ohne KVM.
`getconf PAGE_SIZE` = **4096**: kein 16-KB-Gerät. Die tatsächlichen Bilder haben
720×1560 Pixel. Dies ist begrenzte Installations-/UI-Evidenz; keine physische
Funktions-, Audio-/Haptik-, Performance- oder Store-Abnahme.

## Beobachtet

1. Lokale 1.0-Profile-APK (Code 100) installiert und echte Startseite sichtbar.
2. Eine ausdrücklich gesäte Schema-2-Fixture brachte Level 1 abgeschlossen, Level 2
   freigeschaltet/ausgewählt, Dunkel, Nur Tippen, Audio/Haptik aus, Animationen reduzieren an.
   Die alte App zeigte Dunkel und 1/20 mit Level 02 tatsächlich. Das ist kein
   erspielter Sieg. `tempo:original` war ein zusätzliches unbekanntes Feld für 1.0;
   die alte App hatte keinen solchen Regler. Seine 1.1-Anzeige beweist deshalb
   keine 1.0-Tempoeinstellung. Legacy-JSON ohne dieses Feld wird automatisiert geprüft.
3. Upgrade ohne Deinstallation/Datenlöschung mit `adb install -r` auf 110.
   Gleiche Application-ID und Testsignatur, Fixture vor/nach Start identisch.
4. **05c9206**, APK-SHA256
   `9c28f0f30bdbbe251b97a7e94e88c254cb019907ea2fea6f64aff3852c8d3967`:
   native Startseite, Einstellungen, Story-Auswahl und INFINITE-Reiter sichtbar;
   eine echte DAILY-Aufgabe 2026-11-10 geöffnet und im Zustand Bereit dargestellt.
   HOME/Resume mit Android-Pause-/Resume-Events und derselben App-PID beobachtet.
   Dies war keine Unterbrechung eines laufenden Rätsels.
5. **45ff060**, finale Download-APK-SHA256
   `5030d01d190e21e17ddfb4178a86b85db2389ebb4039e637bd78256e5dff3b60`:
   unabhängig hashgeprüft, `install -r` erfolgreich, tatsächliche Home-UI sichtbar,
   Activity RESUMED, identische gesäte Legacy-Fixture erneut gelesen. Die einzige
   Änderung zum vorigen UI-Smoke ist die zusätzlich getestete Routensperre beim
   Back während History-Replay. [Maschinenprotokoll](latest-smoke-result.json).

## Tatsächliche Aufnahmen

- [Alte 1.0 mit gesätem Fortschritt](app-100-seeded-home.png).
- [Finaler 45ff060-Start](app-110-latest-home.png).
- [05c9206-Einstellungen](app-110-final-settings.png).
- [05c9206-INFINITE-Auswahl](app-110-final-infinite-picker.png).
- [05c9206-DAILY im Zustand Bereit](app-110-final-daily-ready.png).

Dateinamen mit `final` stammen teilweise vom vorigen 05c9206-Kandidaten; diese
Zuordnung ist absichtlich explizit und wird nicht als 45ff060-Spieltest umgedeutet.
Bilder sind echte unveränderte ADB-Aufnahmen, keine Headless-Flutter-Renderings.
Sie werden hier als QA-Belege archiviert, nicht als finale Store-Screenshots.

## Fehlgeschlagen/offen

Frühe `am start -W`-Aufrufe meldeten Timeout, bevor die langsame Softwaredarstellung
fertig war. Spätere sichtbare Bilder/RESUMED belegen den Start; ein Shell-Exit 0
allein wurde nicht als UI-Erfolg gewertet. Unabhängige Android-Telefon-/Medien-ANRs
traten auf; die Kern-Systemdienste blieben für diesen begrenzten Smoke stabil.
Die Umgebung eignet sich nicht für 60-FPS- oder Startzeitabnahme.

Nativ nicht ausgeführt: Countdown, Werkzeuganwendung, Levelgewinn, INFINITE-
Generierung/Timeout/Replay, laufendes Spiel im Hintergrund, Audio/Haptik/TalkBack,
alle 20 Story-Siege, Prozessverlust und 16-KB-Runtime. Diese Mechaniken besitzen
automatische Dart-/Widgetprüfungen, ihre Geräteabnahme bleibt offen.

Details/Zeitpunkte/Cleanup im [Agentbericht](SUMMARY.md) und
[JSON-Protokoll](SUMMARY.json). Keine Produktionssignierung, Console-Aktion,
Veröffentlichung oder Änderung am Quellcode durch die native Prüfung.
