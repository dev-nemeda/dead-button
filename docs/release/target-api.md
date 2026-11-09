# Ziel-API und native Kompatibilität

Recherche-/Sitzungsdatum: **2026-11-09 UTC**. Die folgenden Angaben stammen aus
den an diesem Datum über TLS abgerufenen offiziellen Seiten. Ein Quellenstand
ist kein Build- oder Geräteergebnis. Vor einem späteren Upload erneut prüfen.

| Offizielle Quelle | Beobachteter Quellenstand | Für DEAD BUTTON relevante Aussage |
| --- | --- | --- |
| [Play Console Help: Target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) | Abgerufen 2026-11-09; kein eindeutiges Änderungsdatum angezeigt | Seit **2026-08-31** müssen neue mobile Apps und Updates **Android 16 / API 36 oder höher** adressieren. Die dort genannte Verlängerung endete **2026-11-01**. |
| [Android Developers: Meet Google Play's target API level requirement](https://developer.android.com/google/play/requirements/target-sdk) | „Last updated 2026-10-28 UTC“, abgerufen 2026-11-09 | Bestätigt API 36 für neue Apps und Updates ab 2026-08-31. |
| [Android Developers: Support 16 KB page sizes](https://developer.android.com/guide/practices/page-sizes) | „Last updated 2026-11-04 UTC“, abgerufen 2026-11-09 | Apps mit Ziel Android 15/API 35 oder höher müssen 16-KB-Seitengrößen auf 64-Bit-Geräten unterstützen. Die aktuelle Seite nennt zusätzlich **2027-02-01** als Termin, ab dem inkompatible Updates nicht veröffentlicht werden können. |

DEAD BUTTON ist ein mobiles Android-Spiel für Telefon und Tablet. Die niedrigeren
Sonderanforderungen für Wear OS, TV, Automotive und XR sind keine Grundlage für
dieses Release. Die Vorschrift für bestehende, unveränderte Apps ist ebenfalls
keine Erlaubnis, eine neue App mit einem niedrigeren Target einzureichen.

## Konfiguration versus gebauter Nachweis

- Gradle setzt `compileSdk = 36` und `targetSdk = 36` explizit. Die höhere
  Compile-API allein würde die Target-Anforderung nicht erfüllen.
- `minSdk` kommt aus der gepinnten Flutter-Version; es bestimmt die unterstützte
  Untergrenze und wird erst im gebauten Manifest als tatsächlich beobachtet notiert.
- Flutter 3.47.9, Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0 und Java 21 sind die
  übergebene Toolchain. Ihre Konfiguration beweist weder einen erfolgreichen Build
  noch Android-16-/16-KB-Lauffähigkeit. Der tatsächliche Prüfstand steht in
  [verification.md](verification.md) und der projektweiten Prüfdatei.
- Der Python-Check kann ein aktuelles Merge-Manifest gegen API 36 und Version/ID
  prüfen. Ohne dieses Artefakt meldet er die Build-Prüfung ausdrücklich als offen.

## 16 KB gesondert nachweisen

Flutter und Audio-Plugins können native `.so`-Bibliotheken enthalten. Deshalb
reichen „Dart-App“, AGP-Versionsnummer und erfolgreiche ZIP-Prüfung nicht als
Nachweis. Die Anleitung der offiziellen Seite auf **das gebaute AAB und die
daraus ausgelieferten APKs** anwenden:

1. Mit `bundletool dump config --bundle=…` bestätigen, dass der Bundle-Aufbau
   `PAGE_ALIGNMENT_16K` anfordert. Toolversion und Ausgabe sichern.
2. Alle 64-Bit-Bibliotheken einschließlich Flutter, App-Code und Plugins mit
   APK Analyzer oder `llvm-readelf -Wl` prüfen: LOAD-Segmentausrichtung und die
   aktuelle GNU_RELRO-Anforderung beachten. Die Quelle erläutert zulässige Fälle,
   unter anderem ein 16-KB-ausgerichtetes RELRO-Ende oder keinen nachfolgenden
   schreibbaren Bereich im selben LOAD-Segment.
3. Die tatsächlich ausgelieferten APKs mit den offiziellen Build Tools prüfen,
   zum Beispiel `zipalign -c -P 16 -v 4 <apk>` für unkomprimierte native Libraries.
   Das ist keine Prüfanweisung für die AAB-ZIP-Datei.
4. Auf einem passenden 64-Bit-Android-System mit 16-KB-Seiten testen; über
   `adb shell getconf PAGE_SIZE` wirklich **16384** beobachten. Start, Audio,
   Werkzeuge, Speichern/Fortsetzen und Lifecycle prüfen. Ein 4-KB-Emulator ist
   kein Ersatz. Zusätzlich Android 16 mit Ziel API 36 abnehmen.

Die Prüfungen in dieser Liste sind erst bestanden, wenn die dazugehörigen
Ausgaben und Gerätebeobachtungen dokumentiert sind. Es gibt aktuell keine
automatisch aus der Konfiguration abgeleitete Store-Kompatibilitätsfreigabe.
