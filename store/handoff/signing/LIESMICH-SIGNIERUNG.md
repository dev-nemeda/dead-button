# DEAD BUTTON 1.1.0: lokal signieren

Das Paket enthält ein **unsigniertes** Android App Bundle für `ch.nemeda.deadbutton`, Version `1.1.0`, VersionCode `110`. Zum Hochladen in Play Console zuerst selbst mit dem eigenen Upload-Key signieren. Ein AAB ist nicht direkt auf dem Handy installierbar.

Benötigt: ein vollständiges **JDK 21** mit `keytool` und `jarsigner` im PATH, ein Terminal und der eigene Upload-Keystore samt Alias/Passwort. Kein Flutter, Android SDK, Dienstkonto oder API-Schlüssel nötig. Windows: PowerShell 5.1 oder neuer. Linux/Cloud Shell/macOS: Bash; `sha256sum` oder macOS `shasum` muss verfügbar sein.

**Keystore außerhalb des gesamten entpackten Pakets aufbewahren**, beispielsweise in einem privaten Benutzerordner. Weder Schlüssel noch Passwörter ins Paket, in Chat, Befehlsargumente oder Textdateien kopieren. Die Skripte fragen keine Passwörter selbst ab: Das tun ausschließlich die normalen JDK-Passwortabfragen. Das manuelle Starten signiert lokal; es lädt nichts hoch.

## 1. Den richtigen Upload-Key wählen

Für eine bereits angelegte App den **registrierten Upload-Key** verwenden. Unter Play Console → App-Integrität / App-Signatur steht der SHA-256-Fingerabdruck des **Upload-Zertifikats**. Nicht mit dem Zertifikat des App-Signaturschlüssels verwechseln: Bei Play App Signing verwaltet Google den Schlüssel für ausgelieferte APKs.

Alias unbekannt? `keytool -list -keystore "/privater/pfad/upload-key.p12"` zeigt ihn nach der interaktiven Passwortabfrage. Unter Windows entsprechend `C:\Privat\upload-key.p12` verwenden. Vorhandene JKS- und PKCS12-Keystores werden durch das JDK erkannt.

Kein bestehender registrierter Upload-Key? Nur beim **ersten Upload** ist Abschnitt 3 passend. Bei verlorenen vorhandenen Upload-Schlüsseln zuerst den Upload-Key-Reset in Play Console durchführen. Ein neu erzeugter Schlüssel ersetzt keine vorhandene Registrierung.

## 2. Vorhandenen Keystore verwenden

Paket entpacken, im Terminal in den entpackten Hauptordner wechseln. Dort liegen `app/` und `signing/`.

Linux, macOS oder Cloud Shell:

```bash
bash signing/sign-upload.sh "/privater/pfad/upload-key.p12" "deadbutton-upload"
```

Windows PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\signing\sign-upload.ps1 -Keystore "C:\Privat\upload-key.p12" -Alias "deadbutton-upload"
```

`ExecutionPolicy Bypass` gilt hier nur für diesen PowerShell-Prozess. Unternehmensrichtlinien können die Ausführung weiterhin blockieren. In PowerShell 7 kann `pwsh` statt `powershell.exe` verwendet werden. Pfad und Alias durch die eigenen Werte ersetzen. Passwörter mehrfach direkt in den JDK-Abfragen eingeben; bei getrennter Schlüssel- und Keystore-Passphrase kann zusätzlich das Schlüsselpasswort nötig sein.

Die Skripte prüfen das unveränderte Original-Bundle, sperren bekannte Debug-Namen sowie Zertifikate mit `Android Debug` und prüfen die entstandene Signatur. Das JDK wählt passend zum vorhandenen RSA- oder EC-Key den Signaturalgorithmus; der Inhalts-Digest ist SHA-256. Ein bloßer Exitcode 0 von `jarsigner` genügt ausdrücklich nicht als Signaturnachweis. Vorhandene Ausgabedateien werden nicht überschrieben.

Bei Erfolg entstehen im Ordner `app/`:

- `DEAD-BUTTON-1.1.0-UPLOAD.aab` — diese Datei in Play Console hochladen.
- `UPLOAD-CERTIFICATE.pem` — nur das öffentliche Zertifikat, kein privater Schlüssel.
- `UPLOAD-CERTIFICATE.txt` — Inhaberdaten und öffentlicher SHA-256-Fingerabdruck.
- `SHA256-UPLOAD.txt` — SHA-256 der signierten AAB-Datei.
- `SIGNATURE-VERIFICATION.txt` — JDK-Prüfbericht mit `jar verified.`.

**Vor dem Upload den Zertifikat-Fingerabdruck mit dem Upload-Zertifikat in Play Console vergleichen.** Die Namensprüfungen können die Herkunft eines beliebig umbenannten Testschlüssels nicht beweisen. Ausschließlich den eigenen bestätigten Produktions-Upload-Key verwenden. Warnungen zu selbstsigniertem Zertifikat, fehlender öffentlicher Vertrauenskette und fehlendem Zeitstempel sind bei Android-Upload-Keys üblich; sie ersetzen den Fingerabdruck-Abgleich nicht.

In Play Console für den gewünschten Test- oder Produktionstrack die `UPLOAD.aab` auswählen. Die `UNSIGNED.aab` und ein Debug-Test-APK sind keine Play-Upload-Dateien. VersionCode `110` muss dort noch unbenutzt sein; nach einem bereits angenommenen Upload mit Code 110 braucht es einen neuen Build mit höherem Code. Die Skripte ändern keine App-ID oder Version.

## 3. Optional: neuer Key nur vor dem ersten Upload

Nur verwenden, wenn noch kein Upload-Key für diese App registriert ist. Zuerst außerhalb des Pakets einen privaten Ordner anlegen. Der Ziel-Dateiname darf noch nicht existieren.

Linux/macOS/Cloud Shell, aus dem entpackten Hauptordner:

```bash
mkdir -p "$HOME/privat/dead-button"
chmod 700 "$HOME/privat/dead-button"
bash signing/create-upload-key.sh "$HOME/privat/dead-button/upload-key.p12" "deadbutton-upload"
```

Windows, aus dem entpackten Hauptordner:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\Privat\dead-button" | Out-Null
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\signing\create-upload-key.ps1 -Keystore "$env:USERPROFILE\Privat\dead-button\upload-key.p12" -Alias "deadbutton-upload"
```

Unter Windows für den privaten Ordner den Zugriff über Eigenschaften → Sicherheit auf das eigene Benutzerkonto beschränken. `keytool` fragt ein starkes neues Passwort und die Zertifikat-Inhaberdaten interaktiv ab. Nicht die Beispieldaten eines Testzertifikats verwenden. Erzeugt wird ein RSA-3072-Key in PKCS12 mit 10.000 Tagen Zertifikatsgültigkeit. Das Signierskript erzeugt selbst niemals einen Schlüssel.

**Vor dem ersten Upload sichern:** Keystore als verschlüsselte Kopie an einem zweiten sicheren Ort; Passwort und Alias getrennt sicher verwahren. Cloud-Shell-Speicher allein ist kein Backup. Einen Keystore nicht im ZIP oder Repository ablegen und nicht weitergeben. Mit dem neuen Key anschließend Abschnitt 2 ausführen. Beim ersten Play-Upload wird dieser Upload-Key zugeordnet; bei späteren Updates denselben registrierten Key verwenden.

## Wenn etwas abbricht

- `keytool`/`jarsigner` fehlt: vollständiges JDK installieren; ein reines Java Runtime Environment reicht nicht.
- Original-Prüfsumme stimmt nicht: Originalpaket erneut entpacken. Keine Prüfwerte im Skript umgehen.
- Ausgabe existiert: vorherige Ergebnisse aus `app/` an einen anderen Ort verschieben; dann erneut starten.
- Keystore liegt im Paket oder ist unter Windows über Link/Junction erreichbar: in einen direkten privaten Pfad außerhalb verschieben. Bash löst symbolische Links vor der Prüfung auf.
- Alias/Passwort falsch oder Key nicht privat: vorhandenen richtigen Keystore/Alias verwenden. Keine neuen Schlüssel als spontane Fehlerbehebung erzeugen.
- Fingerabdruck passt nicht zur Console: nicht hochladen; registrierten Key verwenden oder Upload-Key-Reset klären.

Original: `app/DEAD-BUTTON-1.1.0-UNSIGNED.aab`, 51.737.202 Bytes, SHA-256:

```text
e454f8748cf8dcccdc75e1b4a264c4fd1708f80ae3360e35bb9f39428af54fd8
```
