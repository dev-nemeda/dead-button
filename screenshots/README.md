# Android-Screenshots für Google Play

Die sieben PNG-Dateien im Ordner `phone/` kannst du im Store-Eintrag als
Telefon-Screenshots hochladen. Alle haben 1080×1920 Pixel, RGB/24 Bit ohne Alpha.
Die tatsächliche App-Oberfläche ist deutsch; die englische Store-Beschreibung
weist darauf hin. Für beide Store-Sprachen können dieselben Bilder verwendet werden.

-01-home.png: Startbildschirm
-02-story.png: Story-Levelauswahl
-03-freeze.png: PAUSE mit tatsächlichem Restzeitring
-04-rewind.png: REWIND und aufgezeichneter Objektzustand
-05-combine.png: alle Werkzeuge, REWIND-Zielwahl bei stillstehender Zeit
-06-infinite.png: INFINITE-Auswahl
-07-daily.png: tatsächlicher DAILY-Raum vom 11.11.2026 UTC

Empfohlene Reihenfolge im Store: zuerst 03, 04, 05 als Spielbilder, danach 07, 06, 02, 01.

Echte native Android-Aufnahmen der unveränderten 1.1.0/code110-Test-APK. Keine
Gameplay-Bilder generiert, nichts beschnitten, gestreckt, hochskaliert oder
zusammenmontiert. Die einzige technische Umwandlung ist PNG24 statt Alpha-PNG;
alle RGB-Pixel sind nachweislich gleich zur jeweiligen Rohaufnahme.

Testfortschritt und erreichbare Simulationszustände wurden für die Aufnahme
vorbereitet. COMBINE-Zielwahl und DAILY wurden über die echte App bedient.
Das ist kein Nachweis natürlich erspielter Erfolge. Das vollständige Manifest
nennt Dateihashes, Gerät, Zeitpunkt und die jeweiligen Testzustände.

Aufnahmegerät: emuliertes Android 16/API 36, native 1080×1920 bei 320 dpi,
AOSP-ATD x86_64/SwiftShader. Keine physische Geräte- oder FPS-/16-KB-Abnahme.
Alle Bilder visuell geprüft. Rohbilder verbleiben im lokalen QA-Verzeichnis
laut CAPTURE-MANIFEST.json und werden zur Vermeidung falscher Uploads nicht mitgeliefert.
