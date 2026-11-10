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
dart run tool/generation_benchmark.dart --count 1000 --output build/reports/generation-benchmark.json
dart run tool/build_generated_assets.dart --verify
python3 -m unittest discover -s tool -p 'test_*.py'
python3 tool/verify_release.py

if [[ "${1:-}" == "--android" ]]; then
  flutter build apk --debug
  flutter build appbundle --release
  python3 tool/verify_release.py \
    --merged-manifest build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml \
    --aab build/app/outputs/bundle/release/app-release.aab
  python3 tool/check_elf_alignment.py build/app/outputs/bundle/release/app-release.aab
fi
