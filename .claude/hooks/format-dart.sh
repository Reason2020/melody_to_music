#!/usr/bin/env bash
# PostToolUse hook (Edit|Write): formats the edited file if it is hand-written
# Dart, so `tools/check.sh`'s format step stays green. Never blocks: any
# problem is ignored and the hook exits 0.
set -u
file=$(jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
case "$file" in
  *.g.dart | "") exit 0 ;;
  *.dart) ;;
  *) exit 0 ;;
esac
[ -f "$file" ] || exit 0
dart="${CLAUDE_PROJECT_DIR:-.}/.fvm/flutter_sdk/bin/dart"
[ -x "$dart" ] || exit 0
"$dart" format "$file" >/dev/null 2>&1 || true
exit 0
