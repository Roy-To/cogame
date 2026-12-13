#!/usr/bin/env bash
# Exercise the runner without opening a project or touching player storage.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COGAME_TEST_HOME="$(mktemp -d)"
trap 'rm -rf "${COGAME_TEST_HOME}"' EXIT
source "$ROOT_DIR/scripts/dev/godot_check.sh"

fixture_godot() {
  [[ "$1" == --headless && "$2" == --path && "$3" == "$ROOT_DIR" ]] || return 2
  echo "TEST_OK"
  case "$4" in
    warning) echo "WARNING: expected test failure" >&2 ;;
    stdout) echo "SCRIPT ERROR: late exception" ;;
    stderr) echo "SCRIPT ERROR: late exception" >&2 ;;
    failure) return 7 ;;
    *) return 2 ;;
  esac
}
GODOT_BIN=fixture_godot
for scenario in warning stdout stderr failure; do
  result=0
  run_godot_check "$scenario" >"$COGAME_TEST_HOME/result" 2>&1 || result=$?
  case "$scenario" in
    warning) [[ "$result" == 0 ]] ;;
    stdout|stderr)
      [[ "$result" == 1 ]]
      grep -Fq 'SCRIPT ERROR: late exception' "$COGAME_TEST_HOME/result"
      ;;
    failure) [[ "$result" == 7 ]] ;;
  esac
  grep -q 'TEST_OK' "$COGAME_TEST_HOME/result"
done
grep() { return 2; }
result=0
run_godot_check warning >"$COGAME_TEST_HOME/result" 2>&1 || result=$?
[[ "$result" == 2 ]]
echo "GODOT_CHECK_RUNNER_OK"
