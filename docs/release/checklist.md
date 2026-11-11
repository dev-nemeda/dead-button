# Release-Checkliste · 1.0.0

Stand: 2026-11-09. Erledigte lokale Prüfungen verweisen auf den
[Prüfbericht](../verification.md); die übrigen Kästchen bleiben offen.
Nach Änderungen an Code, Identität, Version oder Signierung erneut prüfen.
Ein vorbereiteter Text ist kein Testergebnis.

## Build und Identität

- [x] Eigentümer bestätigt finale Application-ID: `ch.nemeda.deadbutton`.
- [ ] Verfügbarkeit von `ch.nemeda.deadbutton` in der Play Console geprüft.
- [ ] `pubspec.yaml`, gebauter VersionName `1.0.0` und höherer unbenutzter VersionCode stimmen überein.
- [ ] Gepinnte Toolchain, Lockfile und Asset-Lizenzen geprüft; keine Secrets/Keystores/lokalen SDK-Pfade im Git-Inhalt.
- [x] Formatierung, `flutter analyze`, 188 Flutter-/26 Python-Tests und x86_64-Debug-APK-Build bestanden; reale Ausgaben dokumentiert.
- [x] Unsigniertes Release-AAB gebaut, Hash protokolliert, `bundletool validate` bestanden.
- [x] Aktuelles Release-Merge-Manifest und AAB-Manifest geprüft: Target 36, finale ID `ch.nemeda.deadbutton`, Version 1.0.0/100, kein INTERNET/Tracking/Ads, nur nötige Permissions/Komponenten, Backup-/Transfer-Ausschlüsse.
- [ ] 16-KB-AAB-/APK-Verpackung, native ELF-/RELRO-Ausrichtung und 16-KB-Gerätetest nachgewiesen.

## Native Abnahme

- [ ] Reales Telefon sowie Tablet/Emulator: Start, erster Spielweg, alle vier Kapitel und 20 Levels, Sieg/Kollision/Neustart.
- [ ] PAUSE/REWIND/RESET durch Drag-and-drop und Tap-Werkzeug/Tap-Objekt; Beginn, Grenzfälle und Aufbrauchen der Werkzeuge geprüft.
- [ ] Persistenz von Fortschritt/Einstellungen/Sitzung nach App-Neustart; Hintergrund/Fortsetzen, Unterbrechung und Prozessverlust geprüft.
- [ ] Flugmodus/offline vollständig spielbar; keine Downloads, Login- oder Backend-Anforderungen.
- [ ] Audio/Haptik getrennt schaltbar; Hintergrundstille und Audiofokus/Unterbrechung auf Android geprüft.
- [ ] Helles/dunkles Theme, große Schrift, TalkBack, 48-dp-Touchziele, reduzierte Bewegung und alternative Eingabe geprüft.
- [ ] Systemleisten, Back-Geste, Cutouts, Edge-to-edge, Rotation/Größenänderung auf Telefon/Tablet und Android 16 geprüft.
- [ ] Mindestens unterstützte Android-Version sowie aktuelle Version, 60/90/120-Hz-Verhalten und längere Spielsession auf passender Hardware geprüft.

## Store und Eigentümerfreigabe

- [ ] DE/EN-Listings stimmen mit der tatsächlich getesteten Fassung überein.
- [ ] Finale Icon-PNG und Feature-Grafik exportiert; keinerlei TEMPLATE-/Platzhaltertext.
- [ ] Echte native Screenshots je gezeigtem Gerät/Locale aufgenommen, Build/Datum/Device dokumentiert; keine Browserbilder oder Vorlagen als Gameplay-Aufnahme.
- [ ] Datenschutzentwürfe mit finalem Anbieter/Kontakt/Datum veröffentlicht; öffentliche URL geprüft und Erklärung in der App erreichbar.
- [ ] Dependency-/Manifest-Prüfung bestätigt Data-safety-Antworten; Console-Formular, Ads, App-Zugriff, Zielgruppe und Inhaltsbewertung korrekt abgeschlossen.
- [ ] Kontotyp geprüft und gegebenenfalls 12-Tester-/14-Tage-Pflicht sowie Produktionszugang abgeschlossen.
- [ ] Eigentümer entscheidet Play App Signing, verwaltet Upload-Key außerhalb des Repositorys und bestätigt Zertifikat-Fingerabdruck.
- [ ] Gesonderter ausdrücklicher Auftrag zur Signierung liegt vor; erst dann externe Credentials/Autorisierung setzen und Upload-AAB signieren.
- [ ] Signatur/Zertifikat, finale ID/Version/Manifest/Hash des Upload-Artefakts unabhängig geprüft; keine Debug-/Test-Schlüssel.
- [ ] Gesonderte Upload-Freigabe; interner/geschlossener Test und Pre-launch-Bericht ausgewertet, Crash-/ANR-/Geräteprobleme behoben.
- [ ] Gesonderte Produktionsfreigabe durch Eigentümer; Release Notes, Länder, Review und Rollout in Console geprüft.
