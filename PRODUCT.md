# DEAD BUTTON · 1.1.0

**THE UI IS THE GAME.** Ein minimalistisches Android-Puzzle für konzentrierte,
kurze Spielsitzungen. PULSE bewegt sich automatisch; Spieler verändern einzelne
bewegliche Objekte mit PAUSE (3 s), REWIND (aufgezeichnete 2 s) und RESET (Anfangszustand).
Die Kampagne hat20 handgestaltete Räume: FREEZE, REWIND, RESET und COMBINE,
jeweils fünf Levels. Deutsche Oberfläche; deutsche und englische Storetexte.

Ziehen sowie Werkzeug-antippen/Ziel-antippen sind gleichwertige Steuerungen.
Werkzeugbudgets, faire Timingfenster und mehrere voneinander unabhängige oder
streckenabhängig gestartete Objekte bilden die Rätsel. Fortschritt, Einstellungen
und ein unterbrochener Lauf bleiben lokal erhalten. Das Spiel funktioniert stumm
und offline; kein Konto, Tracking, Werbung, Abo oder In-App-Kauf.

Material 3, vorhandene Markenpalette, Roboto/Systemschrift und native Android-
Bedienkonventionen bleiben die visuelle Basis. Reduzierte Menü-/Effektanimationen
ändern keine Spielregeln. STORY bleibt bytegleich; INFINITE ergänzt generierte,
vom produktiven Simulationskern geprüfte Räume in vier Schwierigkeitsstufen.
DAILY ordnet jedem UTC-Tag eine archivierte Aufgabe aus einem zyklischen
366er-Katalog zu. Kein globaler Wettbewerb; die Uhr wird nicht synchronisiert.

Ein abbrechbarer 3-Sekunden-Countdown, ruhiges Standardtempo (70 %) und stillstehende
Spielzeit während der Zielwahl nehmen Hektik aus der Bedienung. Nach einem Sieg
führt die Hauptaktion zum nächsten Raum, LEVELS zurück zur Auswahl. Gültige
alternative Werkzeuglösungen bleiben erlaubt. Generierte Räume vermeiden
künstliche Werkzeug-Ziel-Sperren und verifizieren mindestens ±12 Ticks Spielraum.

Seeds, Versionen, Level und Lösungen bleiben lokal reproduzierbar. Begrenzte
Generierung im Isolate verwendet geprüfte mitgelieferte Räume als Fallback.
Das ist keine Zusage unbegrenzt einzigartiger Rätsel oder einer allgemeinen
Lösungssuche für jede denkbare Spielmechanik. Details und Messwerte:
[Generator](docs/generation.md), [Prüfbericht](docs/verification-1.1.md).

Produktive Signierung und Store-Veröffentlichung verlangen ausdrückliche Freigabe.
