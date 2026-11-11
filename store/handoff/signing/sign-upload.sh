#!/usr/bin/env bash
# Run manually: bash signing/sign-upload.sh /private/upload-key.p12 alias
set -euo pipefail
umask 077
source "$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/signing-common.sh"
[[ $# == 2 ]] || fail 'Verwendung: bash signing/sign-upload.sh /absoluter/privater/upload-key.p12 ALIAS'
init_package
need keytool
need jarsigner
KEYSTORE=$(canonical_file "$1") || fail 'Keystore nicht gefunden oder Pfad nicht lesbar.'
require_external "$KEYSTORE"
reject_debug "$1" "$2"
reject_debug "$KEYSTORE" "$2"
ALIAS=$2
APP_DIR=$PACKAGE_ROOT/app
[[ -d $APP_DIR && ! -L $APP_DIR ]] || fail 'app-Ordner fehlt oder ist ein Symlink.'
INPUT=$APP_DIR/DEAD-BUTTON-1.1.0-UNSIGNED.aab
OUTPUT=$APP_DIR/DEAD-BUTTON-1.1.0-UPLOAD.aab
[[ -f $INPUT && ! -L $INPUT ]] || fail 'Das unveränderte UNSIGNED.aab fehlt oder ist ein Symlink.'
EXPECTED_SHA256=e454f8748cf8dcccdc75e1b4a264c4fd1708f80ae3360e35bb9f39428af54fd8
EXPECTED_BYTES=51737202
[[ $(wc -c < "$INPUT" | tr -d '[:space:]') == "$EXPECTED_BYTES" && $(sha256_file "$INPUT") == "$EXPECTED_SHA256" ]] || fail 'Prüfsumme oder Größe des unsignierten Original-Bundles stimmt nicht. Originalpaket erneut entpacken.'
for name in DEAD-BUTTON-1.1.0-UPLOAD.aab UPLOAD-CERTIFICATE.pem UPLOAD-CERTIFICATE.txt SHA256-UPLOAD.txt SIGNATURE-VERIFICATION.txt; do
  [[ ! -e $APP_DIR/$name && ! -L $APP_DIR/$name ]] || fail "Ausgabedatei existiert bereits: $APP_DIR/$name. Vorherige Ergebnisse an einen sicheren anderen Ort verschieben."
done
TEMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/dead-button-sign.XXXXXXXX")
trap 'rm -rf -- "$TEMP_DIR"' EXIT
printf '%s\n' 'Passwörter ausschließlich in den folgenden JDK-Passwortabfragen eingeben. Keine Passwörter als Argumente.'
# This command prompts normally; stdout/stderr are deliberately not redirected.
keytool "${JAVA_EN[@]}" -exportcert -rfc -keystore "$KEYSTORE" -alias "$ALIAS" -file "$TEMP_DIR/certificate.pem"
keytool "${JAVA_EN[@]}" -printcert -file "$TEMP_DIR/certificate.pem" > "$TEMP_DIR/certificate.txt"
if grep -Eiq 'Android[[:space:]]*Debug' "$TEMP_DIR/certificate.txt"; then fail 'Das Zertifikat trägt Android Debug im Namen. Keine Produktionssignierung mit Debug-Schlüsseln.'; fi
EXPECTED_CERT=$(certificate_sha256 "$TEMP_DIR/certificate.txt")
[[ -n $EXPECTED_CERT ]] || fail 'Öffentlicher SHA-256-Zertifikat-Fingerabdruck fehlt.'
printf '\nUpload-Zertifikat SHA-256: %s\n' "$EXPECTED_CERT"
printf '%s\n' 'Diesen Fingerabdruck vor dem Upload mit dem Upload-Zertifikat in Play Console vergleichen.'
# Do not force -sigalg: the JDK selects a suitable algorithm for RSA or EC.
jarsigner "${JAVA_EN[@]}" -keystore "$KEYSTORE" -digestalg SHA-256 -signedjar "$TEMP_DIR/signed.aab" "$INPUT" "$ALIAS"
if ! jarsigner "${JAVA_EN[@]}" -verify -verbose -certs "$TEMP_DIR/signed.aab" > "$TEMP_DIR/verification.txt"; then
  cat "$TEMP_DIR/verification.txt" >&2; fail 'Signaturprüfung fehlgeschlagen; kein Upload-Bundle ausgegeben.'
fi
# An unsigned JAR can return exit code zero. Require explicit positive verification.
if ! grep -Fxq 'jar verified.' "$TEMP_DIR/verification.txt" || grep -Eiq 'unsigned entries|unsigned entry|treated as unsigned|jar is unsigned|has expired|not yet valid' "$TEMP_DIR/verification.txt"; then
  cat "$TEMP_DIR/verification.txt" >&2; fail 'Keine vollständige gültige Signatur bestätigt; kein Upload-Bundle ausgegeben.'
fi
keytool "${JAVA_EN[@]}" -printcert -jarfile "$TEMP_DIR/signed.aab" > "$TEMP_DIR/signed-certificate.txt"
[[ $(certificate_sha256 "$TEMP_DIR/signed-certificate.txt") == "$EXPECTED_CERT" ]] || fail 'Signatur-Zertifikat stimmt nicht mit dem gewählten Upload-Key überein.'
DIGEST=$(sha256_file "$TEMP_DIR/signed.aab")
printf '%s  %s\n' "$DIGEST" DEAD-BUTTON-1.1.0-UPLOAD.aab > "$TEMP_DIR/checksum.txt"
# Noclobber protects existing files, including dangling symlinks.
(set -o noclobber; cat "$TEMP_DIR/certificate.pem" > "$APP_DIR/UPLOAD-CERTIFICATE.pem")
(set -o noclobber; cat "$TEMP_DIR/certificate.txt" > "$APP_DIR/UPLOAD-CERTIFICATE.txt")
(set -o noclobber; cat "$TEMP_DIR/verification.txt" > "$APP_DIR/SIGNATURE-VERIFICATION.txt")
(set -o noclobber; cat "$TEMP_DIR/checksum.txt" > "$APP_DIR/SHA256-UPLOAD.txt")
(set -o noclobber; cat "$TEMP_DIR/signed.aab" > "$OUTPUT")
printf '\nSignatur bestätigt. Upload-Datei: %s\nSHA-256: %s\n' "$OUTPUT" "$DIGEST"
printf '%s\n' 'Nur die UPLOAD.aab in Play Console hochladen. Das AAB ist nicht direkt installierbar.'
