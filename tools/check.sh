#!/usr/bin/env bash
# Quality gate: formatting, static analysis and tests for the whole workspace.
# Usage: tools/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER=".fvm/flutter_sdk/bin/flutter"
DART=".fvm/flutter_sdk/bin/dart"
if [[ ! -x "$FLUTTER" ]]; then
  echo "Flutter SDK not found at $FLUTTER. Run: fvm install && fvm use" >&2
  exit 1
fi

echo "==> pub get"
"$FLUTTER" pub get >/dev/null

echo "==> format"
"$DART" format --output=none --set-exit-if-changed apps packages

echo "==> analyze"
"$FLUTTER" analyze --fatal-infos apps/melody_to_music packages/music_theory packages/audio_engine packages/curriculum packages/pitch_analysis

echo "==> test: music_theory"
(cd packages/music_theory && "../../$DART" test --reporter=failures-only)

echo "==> test: curriculum"
(cd packages/curriculum && "../../$DART" test --reporter=failures-only)

echo "==> test: pitch_analysis"
(cd packages/pitch_analysis && "../../$DART" test --reporter=failures-only)

echo "==> test: audio_engine"
(cd packages/audio_engine && "../../$FLUTTER" test --reporter=failures-only)

echo "==> test: app"
(cd apps/melody_to_music && "../../$FLUTTER" test --reporter=failures-only)

echo "All checks passed."
