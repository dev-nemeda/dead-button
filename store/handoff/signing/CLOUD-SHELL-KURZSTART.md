# In Cloud Shell selbst signieren

Kein API-Schlüssel oder Dienstkonto nötig. Das vollständige Paket entpacken und in dessen Hauptordner wechseln; dort müssen `app/` und `signing/` liegen. Ein vollständiges JDK 21 mit `keytool` und `jarsigner` muss verfügbar sein.

**Bereits einen Upload-Key für diese App?** Diesen außerhalb des Pakets aufbewahren und mit seinem Pfad und Alias signieren:

```bash
bash signing/sign-upload.sh "/privater/pfad/upload-key.p12" "DEIN-ALIAS"
```

**Erster Upload und noch kein registrierter Upload-Key?** Einmalig einen privaten Key anlegen:

```bash
mkdir -p "$HOME/privat/dead-button"
chmod 700 "$HOME/privat/dead-button"
bash signing/create-upload-key.sh "$HOME/privat/dead-button/upload-key.p12" "deadbutton-upload"
```

Das Java-Werkzeug fragt Passwort und Inhaberdaten direkt ab. Den Keystore verschlüsselt an einem zweiten sicheren Ort sichern; Passwort und Alias getrennt sicher verwahren. Cloud Shell allein ist kein Backup. Dann signieren:

```bash
bash signing/sign-upload.sh "$HOME/privat/dead-button/upload-key.p12" "deadbutton-upload"
```

Passwörter nur in die Java-Abfragen eingeben. Die fertige Datei heißt **`app/DEAD-BUTTON-1.1.0-UPLOAD.aab`**. Diese aus Cloud Shell herunterladen und in Play Console hochladen. Die `UNSIGNED.aab` und das Debug-Test-APK sind dafür ungeeignet.

Vorher den SHA-256-Fingerabdruck aus `app/UPLOAD-CERTIFICATE.txt` mit dem **Upload-Zertifikat** in Play Console vergleichen; beim ersten Upload wird dieser Key zugeordnet. Nicht mit dem App-Signaturzertifikat verwechseln. VersionCode `110` darf dort noch nicht benutzt sein. Der Keystore bleibt privat außerhalb des Pakets.

Bei Fehlern und für Windows/macOS: [LIESMICH-SIGNIERUNG.md](LIESMICH-SIGNIERUNG.md).
