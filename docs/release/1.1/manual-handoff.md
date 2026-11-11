# Manuelle Play-Übergabe · 11. November 2026

Der Inhaber veröffentlicht selbst. Aktiver Auftrag ist die Bereitstellung der
Dateien; API-Einrichtung, Play-Upload und Rollout durch den Agenten sind beendet.

[Vollständiges ZIP herunterladen](https://github.com/dev-nemeda/dead-button/raw/refs/heads/download/play-store-1.1-2026-11-11/DEAD-BUTTON-1.1.0-PLAY-PAKET.zip)
oder [Dateien einzeln ansehen](https://github.com/dev-nemeda/dead-button/tree/download/play-store-1.1-2026-11-11).
Privates Repository: Anmeldung mit berechtigtem GitHub-Konto erforderlich.

## Inhalt

- Unverändertes Release-AAB `ch.nemeda.deadbutton`, Version `1.1.0+110`,
  **noch unsigniert**. Der eigene Upload-Key wird durch den Inhaber verwendet.
- Sieben echte native Telefon-Screenshots, **1080 × 1920**, RGB-PNG ohne Alpha.
  Start, Story, PAUSE, REWIND, COMBINE mit tatsächlicher Zielwahl, INFINITE und DAILY.
- Fertiges Store-Icon **512 × 512 / PNG32** und Feature-Grafik **1024 × 500 / PNG24**;
  vorhandene Markenfarben/-geometrie, keine TEMPLATE-Bänder in den Exporten.
- DE/EN-Titel, Kurz-/Vollbeschreibung und Release-Notes, bekannte Console-Angaben.
- Signierhilfen ohne API-Zugang: getesteter Bash-/Cloud-Shell-Weg, optionaler
  manuell geprüfter PowerShell-Weg. Optionaler Key-Helfer nur vor dem ersten Upload,
  wenn noch kein Upload-Key registriert ist. Keine Schlüssel oder Passwörter enthalten.
- Test-APK für direkte Handyinstallation, Prüfsummen, Aufnahmeprovenienz,
  ursprünglicher App-Prüfbericht und Generator-Rohmessung.
- Optionale Datenschutzvorlagen. Eigene finale Anbieter-/Kontaktangaben und
  Datenschutz-URL setzt der Inhaber selbst ein; Vorlagen enthalten Platzhalter.

## Tatsächliche Prüfung

Die echte AAB bleibt bei 51.737.202 Bytes und SHA-256
`e454f8748cf8dcccdc75e1b4a264c4fd1708f80ae3360e35bb9f39428af54fd8`.
Aktuelles Merge-Manifest und unsigniertes AAB wurden erneut geprüft.
Neue Store-Texte bestehen die Längengrenzen; 30 Python-Prüfungen bestanden.

Screenshots wurden im unveränderten finalen APK auf einem eigenen API36-ATD-
Emulator mit nativer 1080×1920-Auflösung aufgenommen und vollständig betrachtet.
Alle RGB-Pixel stimmen mit den Rohaufnahmen überein. Keine Skalierung, Ausschnitte,
Komposition oder generierten Gameplay-Bilder. Erreichbare Testzustände/Progress
wurden vorbereitet und dokumentiert. Das ist kein Nachweis natürlich erspielter
Fortschritte. Eigener Emulator und Logcat wurden danach beendet.

Die Bash-Signierhilfen bestanden 39 Prüfungen und der Key-Helfer weitere zehn
mit ausschließlich temporären synthetischen RSA-/EC-Schlüsseln und Testarchiven.
Das echte App-Bundle wurde nicht produktiv signiert. PowerShell-Laufzeit,
Windows/macOS, physische Geräteleistung und 16-KB-Runtime wurden nicht behauptet.

Das ZIP und alle enthaltenen Datei-Prüfsummen wurden geprüft. Der vollständige
GitHub-Download ist in [der Transferprüfung](../../qa/manual-handoff-download-1.1.json)
mit tatsächlichem HTTP200-Ergebnis und geprüftem Hash dokumentiert. Archiv:
**86.675.067 Bytes**, SHA-256
`b3aeb5145008bc09c499fff3b0b805eda3fb2f2103ee52f7f559f2ed0a72eb08`.

## Vor dem Upload

Im entpackten Paket `START-HIER.txt` und `signing/CLOUD-SHELL-KURZSTART.md` lesen.
Erst mit dem eigenen registrierten Upload-Key signieren; dann die erzeugte
`DEAD-BUTTON-1.1.0-UPLOAD.aab` hochladen. Niemals Test-APK oder UNSIGNED.aab als
fertiges Play-Release behandeln. Code110 muss in der Console noch verwendbar sein.
Eigene Rechtstexte/Supportdaten, Console-Formulare, Kontovoraussetzungen und native
Qualitätsabnahme verbleiben beim Inhaber. Keine uneingeschränkte Releasefreigabe
oder ausgeführte Store-/Cloud-Veröffentlichung wird durch die Dateien behauptet.
