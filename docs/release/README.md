# DEAD BUTTON 1.0 · Android-Releasevorbereitung

**Vorbereitung, keine Store-Freigabe.** In diesem Auftrag werden keine
Produktionsschlüssel erzeugt, keine Uploads signiert und keine Releases
veröffentlicht. Der tatsächliche Prüfstand steht in [verification.md](verification.md).
Offene Punkte werden erst nach beobachteten Ergebnissen abgehakt.

- [Android-Konfiguration und sichere Signierungsübergabe](android-release.md)
- [Aktuelle Ziel-API und offizielle Quellen](target-api.md)
- [Play Console, Datenschutzerklärung und Data safety](play-console.md)
- [Freigabecheckliste](checklist.md)
- [Store-Texte und Grafikvorlagen](../../store/README.md)

Die vorbereitete Produktfassung umfasst 20 handgefertigte Levels in FREEZE,
REWIND, RESET und COMBINE. Es gibt keine Werbung, In-App-Käufe, Konten,
Analyse-Telemetrie, Cloud-Synchronisierung oder Laufzeit-Netzwerkpflicht.
Fortschritt, Einstellungen und fortsetzbare Spielsitzung bleiben lokal.
Die Phase-2-Anforderung mit 20 Levels ersetzt die frühere Phase-1-Begrenzung;
ein Levelgenerator gehört weiterhin nicht zum Umfang.

Der Eigentümer hat **`ch.nemeda.deadbutton`** als finale Application-ID festgelegt.
Sie ist in Build-Konfiguration und Release-Prüfung als Standard eingetragen.
Die Play-Console-Verfügbarkeit, Anbieterangaben, Datenschutzkontakt,
Veröffentlichungsgebiete und finale Assets bleiben zu prüfen.
