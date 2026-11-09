#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v flutter >/dev/null 2>&1; then
  echo 'Flutter fehlt im PATH. Siehe README.md (gepinnt: .flutter-version).' >&2
  exit 69
fi

flutter --version
flutter pub get
dart format lib test
flutter analyze
flutter test --coverage

if [[ "${1:-}" == "--android" ]]; then
  flutter build apk --debug
fi
