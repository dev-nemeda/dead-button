#!/usr/bin/env bash
# OPTIONAL: only for the FIRST upload, if no upload key is registered yet.
set -euo pipefail
umask 077
source "$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/signing-common.sh"
[[ $# == 2 ]] || fail 'Verwendung: bash signing/create-upload-key.sh /absoluter/privater/NEUER-upload-key.p12 ALIAS'
init_package
need keytool
PARENT=$(cd -P -- "$(dirname -- "$1")" && pwd) || fail 'Der private Zielordner muss bereits existieren.'
TARGET=$PARENT/$(basename -- "$1")
require_external "$TARGET"
reject_debug "$TARGET" "$2"
[[ ! -e $TARGET && ! -L $TARGET ]] || fail 'Ziel existiert bereits; vorhandene Schlüssel werden niemals überschrieben.'
printf '%s\n' 'NUR ERSTER UPLOAD: Bestehende Apps benötigen den registrierten Upload-Key, keinen neuen Key.'
printf '%s\n' 'Jetzt Passwort und Zertifikat-Inhaberdaten direkt in keytool eingeben; sicher separat sichern.'
keytool "${JAVA_EN[@]}" -genkeypair -v -keystore "$TARGET" -alias "$2" -storetype PKCS12 -keyalg RSA -keysize 3072 -validity 10000
chmod 600 "$TARGET"
printf '\nNeuer Upload-Key: %s\n' "$TARGET"
printf '%s\n' 'Keystore, Alias und Passwort privat und getrennt sichern. Erst danach sign-upload.sh mit diesem Pfad ausführen.'
