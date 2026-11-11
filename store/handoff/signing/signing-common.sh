#!/usr/bin/env bash
# Shared helpers; contains no key material or credentials.
fail() { printf 'FEHLER: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Werkzeug $1 fehlt. Ein vollständiges JDK 21 installieren und dessen bin-Ordner in PATH aufnehmen."; }
init_package() {
  SCRIPT_DIR=$(cd -P -- "$(dirname -- "${BASH_SOURCE[1]}")" && pwd)
  PACKAGE_ROOT=$(cd -P -- "$SCRIPT_DIR/.." && pwd)
  JAVA_EN=(-J-Duser.language=en -J-Duser.country=US)
}
canonical_file() {
  local path=$1 link count=0 parent
  [[ $path == /* ]] || path=$PWD/$path
  while :; do
    parent=$(cd -P -- "$(dirname -- "$path")" && pwd) || return 1
    path=$parent/$(basename -- "$path")
    [[ -L $path ]] || break
    ((count+=1)); ((count<=40)) || return 1
    link=$(readlink "$path") || return 1
    if [[ $link == /* ]]; then path=$link; else path=$parent/$link; fi
  done
  [[ -f $path ]] || return 1
  printf '%s\n' "$path"
}
require_external() {
  case "$1" in "$PACKAGE_ROOT"|"$PACKAGE_ROOT"/*) fail 'Der Keystore muss außerhalb des gesamten entpackten Pakets liegen.' ;; esac
}
reject_debug() {
  local file_name alias_lower
  file_name=$(printf '%s' "$(basename -- "$1")" | tr '[:upper:]' '[:lower:]')
  alias_lower=$(printf '%s' "$2" | tr '[:upper:]' '[:lower:]')
  [[ $file_name != debug.keystore && $alias_lower != androiddebugkey ]] || fail 'Debug-Keystores und der Alias androiddebugkey sind verboten.'
  [[ -n $2 ]] || fail 'Der Schlüssel-Alias darf nicht leer sein.'
}
sha256_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | sed 's/[[:space:]].*//'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | sed 's/[[:space:]].*//'
  else
    fail 'SHA-256-Werkzeug fehlt: sha256sum (Linux) oder shasum (macOS).'
  fi
}
certificate_sha256() { sed -n 's/^[[:space:]]*SHA256:[[:space:]]*//p' "$1" | sed -n '1p'; }
