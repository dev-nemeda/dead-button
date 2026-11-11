# Offizielle Play-Anforderungen · 1.1

Recherche-/Sitzungsdatum: **2026-11-10 UTC**. Die folgenden offiziellen Seiten
wurden an diesem Datum per HTTPS mit aktivem TLS, geerbtem Proxy und CA-Trust
geladen; alle acht Abrufe lieferten HTTP **200**. Ein Quellenstand ist kein
Build-, Console- oder Gerätenachweis. Vor einem späteren Upload erneut prüfen.

| Offizielle Quelle | Beobachteter Stand | Bedeutung für dieses Release |
| --- | --- | --- |
| [Target API level requirements for Google Play apps](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) | Abgerufen 2026-11-10; kein eindeutiges Änderungsdatum sichtbar | Neue mobile Apps und Updates müssen seit **2026-08-31 Android 16 / API 36 oder höher** adressieren. Die genannte Verlängerung endete **2026-11-01**. |
| [Meet Google Play's target API level requirement](https://developer.android.com/google/play/requirements/target-sdk) | „Last updated 2026-10-28 UTC“ | Bestätigt API 36 für neue mobile Apps und Updates ab 2026-08-31. |
| [Support 16 KB page sizes](https://developer.android.com/guide/practices/page-sizes) | „Last updated 2026-11-04 UTC“ | Apps mit Ziel API 35 oder höher müssen auf 64-Bit-Geräten 16-KB-Speicherseiten unterstützen. Die Seite nennt **2027-02-01** als Termin, ab dem inkompatible Updates nicht mehr veröffentlicht werden können. |
| [Sign your app](https://developer.android.com/studio/publish/app-signing) | „Last updated 2026-03-06 UTC“ | Ein AAB muss vor dem Upload mit dem Upload-Schlüssel signiert sein. Play App Signing verwendet einen separaten App-Signaturschlüssel für ausgelieferte APKs; beide Zertifikate haben unterschiedliche Aufgaben. |
| [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en) | Abgerufen 2026-11-10; kein eindeutiges Änderungsdatum sichtbar | Release-Notes dürfen höchstens **500 Unicode-Zeichen pro Sprache** enthalten und sollen Änderungen beschreiben, keine Werbung oder Aufforderungen. Sprach-Tags stehen bei gemeinsamer Eingabe auf eigenen Zeilen. |
| [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en) | Abgerufen 2026-11-10; kein eindeutiges Änderungsdatum sichtbar | Auch Apps ohne Zugriff auf persönliche/sensible Daten benötigen eine Datenschutzerklärung. URL aktiv, öffentlich erreichbar, ohne Geoblocking, nicht öffentlich editierbar und kein PDF; Link in Console und Link oder Text in der App. Anbieter und Datenschutzkontakt müssen angegeben sein. |
| [Provide information for Google Play's Data safety section](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) | Abgerufen 2026-11-10; kein eindeutiges Änderungsdatum sichtbar | „Collect“ bedeutet Übertragung vom Gerät. Ausschließlich lokale Verarbeitung muss nicht als Erhebung deklariert werden. Auch Apps ohne Erhebung benötigen für die entsprechenden Veröffentlichungstracks das Formular und die Datenschutz-URL; ausschließlich interne Tests sind laut Quelle ausgenommen. SDK-Verhalten zählt mit. |
| [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) | Abgerufen 2026-11-10; kein eindeutiges Änderungsdatum sichtbar | Persönliche Konten, die nach **2023-11-13** erstellt wurden, benötigen einen geschlossenen Test mit mindestens **12 durchgehend für mindestens 14 Tage angemeldeten Testern**. Danach wird Produktionszugang beantragt; der Zeitablauf allein erteilt ihn nicht. Kontotyp/-datum sind hier nicht nachgewiesen. |

DEAD BUTTON ist ein mobiles Telefon-/Tablet-Spiel. Die niedrigeren Sonderregeln
für Wear OS, Automotive, TV oder XR gelten dafür nicht. Die Verfügbarkeitsregel
für bereits veröffentlichte, unveränderte Apps ist ebenfalls keine Grundlage
für eine neue Einreichung mit niedrigerem Target. Der Inhaber hat bestätigt,
dass bislang keine Fassung veröffentlicht ist.

## Konfiguration und notwendige Nachweise

Die bestehende Android-Konfiguration adressiert API 36; der 1.1-Verifier behält
`MINIMUM_TARGET = 36` bei. Entscheidend ist das aus dem aktuellen Release-Build
stammende Merge-Manifest beziehungsweise der Manifest-Dump aus genau dessen AAB.
Compile-SDK, ein Quellmanifest oder historische 1.0-Artefakte ersetzen das nicht.

Für 16 KB bleiben Bundle-Konfiguration (`PAGE_ALIGNMENT_16K`), die 64-Bit-ELF-
Segmente einschließlich der beschriebenen GNU_RELRO-Bedingungen, ZIP-Ausrichtung
der tatsächlich ausgelieferten APKs und ein echter Lauf auf einem mit
`getconf PAGE_SIZE` als **16384** bestätigten System getrennte Prüfungen.
Der Python-AAB-Check prüft nur ZIP-Struktur, Integrität und fehlende JAR-Signatur-
Marker. Die statische ELF-Prüfung ersetzt keine Runtime-Abnahme.

## Datenschutzänderung in 1.1

INFINITE und DAILY ergänzen lokale Level-/Seed-/Versionsaufzeichnungen, Datum,
Versuche, Sitzung und Fortschritt. Diese Daten sollen das Gerät nicht verlassen.
Damit ist keine zusätzliche Erhebung/Weitergabe vorgesehen. Vor dem Ausfüllen
des endgültigen Data-safety-Formulars muss der Eigentümer den finalen Build,
alle SDKs/Plugins und das Release-Manifest prüfen. Die eigenen lokalen Daten
sind von eigenständiger Verarbeitung durch Android oder Google Play zu
unterscheiden. Die Aussage „keine zusätzliche Datenerhebung durch die App“
behauptet keine Datenfreiheit des Betriebssystems.

Die bestehenden Datenschutzentwürfe brauchen weiterhin ausgefüllte
Anbieter-/Kontaktangaben, ein Wirksamkeitsdatum und eine öffentliche HTTPS-URL.
Die neuen Modi und ihre lokale Speicherung vor Veröffentlichung aufnehmen.
Signierung, Testtrack, Produktionszugang und Store-Rollout bleiben gesonderte
Inhaberaktionen gemäß [Checkliste](checklist.md).
