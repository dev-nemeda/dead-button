# Tatsächlich ausgeführte Prüfungen

Geprüft am 11.11.2026 unter Linux mit Bash und OpenJDK 21.0.13. Der empfohlene Weg ist Bash, auch in Google Cloud Shell. Die Tests liefen in temporären Ordnern außerhalb des App-Repositorys. Es wurden ausschließlich ausdrücklich synthetische Testschlüssel und ein minimales ZIP mit Testtext verwendet; kein echtes App-Bundle wurde signiert. Temporäre Schlüssel und Archive wurden anschließend gelöscht. Dieses Paket enthält keine Schlüssel oder Passwörter.

Die Bash-Signierung bestand 39 Prüfungen, darunter:

- Tatsächliches Signieren und unabhängiges JDK-Verifizieren mit synthetischem RSA-3072- sowie EC-P-256-Key; öffentlicher Zertifikatsexport und Vergleich der Datei-Prüfsumme.
- Abbruch bei fehlenden Argumenten, fehlendem `jarsigner`, fehlendem Keystore und vorhandenen Ausgabedateien.
- Sperren von `debug.keystore`, Alias `androiddebugkey` und einem umbenannten Keystore mit Zertifikat-Subjekt `Android Debug`.
- Sperren von Keystores innerhalb des Pakets, auch über aufgelöste symbolische Links.
- Abbruch bei veränderter Eingabe, einschließlich einer Änderung ohne Größenänderung.
- Abbruch bei unsigniertem Archiv trotz erfolgreichem Prozess-Exitcode von `jarsigner`.
- Abbruch bei tatsächlich signiertem Archiv mit nachträglich angefügtem unsigniertem Nutzinhalt.

Der optionale Bash-Key-Helfer bestand weitere 10 Prüfungen: fehlende Argumente/Zielordner, Paketpfad, Debug-Namen, Schutz vor Überschreiben, interaktive Erstellung eines ausschließlich synthetischen Keys, Dateirechte `600`, tatsächlicher RSA-3072-PrivateKeyEntry und PKCS12-Format. `bash -n` bestand für alle drei Bash-Dateien.

Die Bytezahl und SHA-256-Prüfsumme des unveränderten echten UNSIGNED.aab wurden erneut gelesen und stimmen mit den in beiden Signierskripten festgelegten Werten überein. Das Original blieb unsigniert; `jarsigner -verify` meldete `jar is unsigned.`.

**Nicht ausgeführt:** PowerShell-Parser/-Laufzeittests (hier kein `pwsh` oder `powershell` vorhanden), Tests auf Windows oder macOS, Signierung mit einem echten Inhaber-Key und Play-Upload. Die PowerShell-Dateien wurden manuell auf ihre Befehle und Sicherheitsprüfungen geprüft. Die Helfer ersetzen weder die AAB-/Manifestprüfung des ursprünglichen Builds noch den Fingerabdruck-Abgleich des Inhabers mit Play Console.

Die ausgelieferten PowerShell-Dateien sind UTF-8 mit BOM kodiert; der Text wurde dabei unverändert übernommen. PowerShell-Laufzeitprüfungen bleiben offen.
