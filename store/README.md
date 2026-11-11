# Store-Material · Vorlagen und Textentwürfe

**Nicht veröffentlicht.** Die DE/EN-Texte beschreiben die vorbereitete 1.1-Fassung
mit 20 Story-Levels, INFINITE und zyklischem DAILY. Vor Upload mit dem tatsächlich abgenommenen Build
abgleichen. Anbieter-/Kontaktangaben und öffentliche Datenschutz-URL bleiben
Eigentümeraufgaben. Die Datenschutzdateien enthalten absichtlich sichtbare
Platzhalter und sind nicht unverändert veröffentlichbar.

Die [manuelle Übergabe](handoff/README.md) enthält jetzt das AAB, Signierhilfen
und alle Store-Dateien als Download-ZIP. Fertige PNG-Exporte liegen unter
[final/](final/README.md), sieben echte Android-Aufnahmen unter
[screenshots/phone/](screenshots/phone/). Die folgenden SVG-Vorlagen bleiben als
bearbeitbare Entwurfsquellen erhalten; sie sind nicht die finalen Upload-Dateien.

| Inhalt | Pfad | Status |
| --- | --- | --- |
| Titel, Kurz- und Vollbeschreibung Deutsch | `listing/de-DE/` | Reviewfähiger Textentwurf |
| Titel, Kurz- und Vollbeschreibung Englisch | `listing/en-US/` | Reviewfähiger Textentwurf |
| Datenschutz Deutsch/Englisch | `privacy-policy.de.md`, `privacy-policy.en.md` | Eigentümerdaten und Wirksamkeitsdatum fehlen |
| Store-Icon | `graphics/icon-template.svg` | SVG-Vorlage, sichtbar TEMPLATE |
| Feature-Grafik | `graphics/feature-graphic-template.svg` | SVG-Vorlage, sichtbar TEMPLATE |
| Telefon-/Tablet-Aufnahmeflächen | `graphics/*screenshot-template.svg` | Platzhalter, **keine Screenshots** |

## Finale Grafikdateien

Offizielle Quelle: [Add preview assets to showcase your app](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en),
abgerufen 2026-11-09. Die SVGs sind bearbeitbare Ausgangsvorlagen, keine von Play
akzeptierten Upload-Dateien. Keine externen Fonts/Bilder sind erforderlich.

| Asset | Upload-Anforderung laut Quelle | Vorbereitete Größe |
| --- | --- | --- |
| App-Icon | 512×512 px, 32-Bit-PNG, maximal 1024 KB | 512×512 SVG; nach Review als PNG exportieren |
| Feature-Grafik | 1024×500 px, JPEG oder 24-Bit-PNG ohne Alpha | 1024×500 SVG; vollständig deckend exportieren |
| Screenshots | JPEG oder 24-Bit-PNG ohne Alpha, 320–3840 px je Seite, längste Seite höchstens doppelt so lang wie kürzeste | Telefon 1080×1920, Tablet 1920×1200 als Aufnahmeplanung |

Die Quelle verlangt mindestens zwei Screenshots über Gerätetypen hinweg. Für
Empfehlungsflächen von Spielen nennt sie mindestens drei echte 16:9-Landscape-
Screenshots mit mindestens 1920×1080 oder drei 9:16-Portrait-Screenshots mit
mindestens 1080×1920. Das ist von der bloßen Mindestanzahl zu unterscheiden.
Für große Bildschirme gesonderte native Ansichten aufnehmen; die aktuelle Quelle
nennt für Chromebook/Tablet mindestens vier Aufnahmen. Die tatsächliche Console
und die für die gewählten Formfaktoren geltenden Vorgaben vor Upload prüfen.

TEMPLATE-Markierungen bei Icon/Feature-Grafik erst nach bewusster visueller
Abnahme entfernen. Screenshot-Platzhalter **durch echte Aufnahmen ersetzen**;
das Entfernen ihrer Beschriftung erzeugt keinen Screenshot. Keine generierten
Gameplay-Bilder, Browser-Renderings oder gerahmten Mockups als Android-Aufnahme
ausgeben. Keine Rankings, Preise, Google-Play-Badges oder unbelegten Bewertungen
ergänzen. Finale PNG-/JPEG-Dateien nach Export auf Dimension, Farbtiefe, Alpha,
Dateigröße und Lesbarkeit auf einem Gerät prüfen.

## Plan für echte native Aufnahmen

Aus dem finalen installierbaren, separat autorisierten Release-Kandidaten
aufnehmen. Ein unsigniertes AAB ist nicht installierbar. Den Aufnahme-Build,
Hash, API, Gerät/Emulator, Displaygröße, Locale, Theme und Datum protokollieren.
Aufgeräumtes Testgerät ohne private Benachrichtigungen nutzen. Je Locale planen:

1. Telefon: FREEZE-Szene, echter PAUSE-Einsatz.
2. Telefon: REWIND-Szene während eines tatsächlichen Rückspuleffekts.
3. Telefon: COMBINE-Szene mit PAUSE, REWIND und RESET.
4. Tablet: echte Landscape-Ansicht, Levelauswahl und unterschiedliche Kapitel;
   mindestens vier geeignete Tablet-Aufnahmen für die gewählte Verteilung planen.

Nur tatsächlich vorhandene Inhalte zeigen. Beispiel für die Aufnahme von einem
bereits verbundenen, getesteten Android-Gerät (Befehl hier nicht ausgeführt):

```sh
adb -s "$DEVICE_SERIAL" exec-out screencap -p > /tmp/dead-button-native-phone.png
```

Eine erfolgreiche ADB-Aufnahme beweist keine Spielabnahme. Screenshots visuell
mit der installierten App vergleichen, sinnvoll benennen, passende Alt-Texte
ergänzen und erst dann nach `store/screenshots/<locale>/` übernehmen. Dort sind
seit der manuellen Übergabe echte native Store-Screenshots enthalten; genaue
Herkunft und Prüfungen stehen im [Aufnahmemanifest](screenshots/CAPTURE-MANIFEST.json).
