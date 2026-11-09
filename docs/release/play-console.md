# Play Console und Datenschutzübergabe

Stand: 2026-11-09. Dies sind vorbereitete Entscheidungen und Texte;
keine Console-Einträge wurden als erledigt behauptet oder veröffentlicht.

## Stammdaten und Assets

Der Eigentümer legt App-ID, Anbieter-/Kontaktinformationen, Länder und
Sprachen fest. App-Titel `DEAD BUTTON`, Kategorie „Spiel / Puzzle“ und kostenlose
Verfügbarkeit ohne Werbung oder In-App-Käufe sind die vorbereitete Ausrichtung;
Kategorie, Zielgruppe und Inhaltsbewertung müssen nach der tatsächlichen App und
den Console-Fragen beantwortet werden. „Keine Werbung“ angeben, solange auch
keine Bibliothek Werbung einbindet. Keine Berechtigungen oder SDKs nur zum
Erfüllen eines Formularfelds hinzufügen.

Die sprachgetrennten Texte liegen in `store/listing/de-DE` und `en-US`.
Grenzen: Titel 30, Kurzbeschreibung 80, vollständige Beschreibung 4.000 Zeichen.
Quelle: [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en),
abgerufen 2026-11-09. Grafikspezifikationen und Aufnahmeplan stehen in
[store/README.md](../../store/README.md). SVG-Vorlagen sind keine Upload-Assets
und keine nativen Screenshots.

## Datenschutzerklärung veröffentlichen

`store/privacy-policy.en.md` und `.de.md` sind Entwürfe mit eindeutig markierten
Platzhaltern für Anbieter, Kontakt und Wirksamkeitsdatum. Der Eigentümer muss
sie gegen den finalen Build und alle Abhängigkeiten prüfen, ausfüllen und unter
einer aktiven, weltweit öffentlich lesbaren HTTPS-URL als nicht öffentlich
editierbare Webseite bereitstellen. Kein PDF, Login oder Geoblocking. Die
veröffentlichte Adresse in Play Console eintragen und Text oder Link auch
innerhalb der App zugänglich machen. Eine nur im Repository liegende Datei
erfüllt diese Store-Anforderung nicht.

Laut [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en),
abgerufen 2026-11-09, brauchen auch Apps ohne Zugriff auf persönliche oder sensible
Daten eine Datenschutzerklärung. Die Erklärung muss App/Anbieter identifizieren,
einen Datenschutzkontakt sowie Datenverwendung, Weitergabe, Aufbewahrung und
Löschung beschreiben. Die App sollte den Kerntext offline in den Einstellungen
anzeigen. Ein optionaler externer Browserlink macht das Spiel nicht netzwerkpflichtig.

## Data safety: vorbereitete Antworten

Diese Antworten beschreiben den vorgesehenen Build **ohne** Analytics, Werbung,
Konten, Backend, Netzwerkübertragung oder Cloud-Sync. Vor dem Ausfüllen Lockfile,
alle SDKs/Plugins, Release-Merge-Manifest und reales Verhalten prüfen.

| Console-Thema | Vorbereitete Antwort und Grundlage |
| --- | --- |
| Erfasst oder teilt die App die aufgeführten Nutzerdaten? | **Nein**, sofern der finale Build dem Offline-Umfang entspricht. Einstellungen, Fortschritt und Sitzung werden nur auf dem Gerät verarbeitet und nicht durch die App übertragen. |
| Datentypen, Verwendungszwecke und Weitergabe | Keine Erhebung/Weitergabe angeben; keine fiktiven Verwendungszwecke hinzufügen. Die Console blendet Folgefelder gegebenenfalls aus. |
| Kontenerstellung / Kontolöschung | Keine Kontenerstellung. Kontolöschungsprozess ist nicht anwendbar; lokale App-Daten kann der Nutzer in Android löschen. |
| Verschlüsselung bei Übertragung | Keine App-Datenübertragung. Nicht unbegründet „Ja“ für ein nicht zutreffendes Folgefeld auswählen; den aktuell angebotenen Nicht-zutreffend-/Keine-Erhebung-Pfad verwenden. |
| Sicherheitsüberprüfung | Keine unabhängige Sicherheitsprüfung behaupten. |
| Datenschutzerklärung | Finale öffentliche URL hinterlegen, auch bei „keine Daten erfasst“. |

Die Definition der Quelle bezieht „collection“ auf die Übertragung von Daten
vom Gerät; rein lokale Verarbeitung ist nicht dieselbe Erhebung. Vom Betriebssystem
oder Google Play eigenständig verarbeitete Kauf-/Installations-/Diagnosedaten
sind davon zu unterscheiden. Keine Aussage erfinden, dass das Betriebssystem
oder Google selbst keine Daten verarbeiten. SDK-Verhalten gehört zur Verantwortung
des App-Anbieters und muss bei Änderungen neu bewertet werden.

Quelle: [Provide information for Google Play's Data safety section](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en),
abgerufen 2026-11-09. Die Seite verlangt Formular und Datenschutzerklärung auch
für Apps, die keine Nutzerdaten erfassen. Aktuelle Formulierungen in Console
haben Vorrang vor dieser vorbereiteten Zuordnung.

## Tests und Freigabe

Erst die lokale Checkliste abarbeiten, dann mit separater Eigentümerfreigabe das
korrekt signierte Bundle in einen internen Test laden. Pre-launch-Report prüfen;
dieser ersetzt keine eigenen Offline-, Audio-, Eingabe-, Accessibility- und
Lifecycle-Tests. Inhaltsbewertung, Zielgruppe, App-Zugriff (vollständig ohne Konto),
Ads-Erklärung, Data safety und Datenschutz-URL abschließen.

Für **persönliche Entwicklerkonten, die nach dem 2023-11-13 erstellt wurden**,
nennt die offizielle Seite derzeit einen geschlossenen Test mit mindestens
**12 durchgehend seit mindestens 14 Tagen angemeldeten Testern**. Danach muss
Produktionszugang beantragt werden; die reine Zeitspanne garantiert ihn nicht.
Kontotyp und Erstellungstag sind hier nicht bekannt und werden vom Eigentümer
geprüft. Quelle: [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en),
abgerufen 2026-11-09.

Jeder Upload, Testtrack-Rollout und Produktions-Rollout bleibt eine ausdrücklich
zu beauftragende Console-Aktion. Diese Vorbereitung enthält keine Upload-
Automatisierung und keine automatische Veröffentlichung.
