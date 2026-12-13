# Source after setting ROOT_DIR, GODOT_BIN and the isolated COGAME_TEST_HOME.
# Godot can report a late script error after a test has already called quit(0).
run_godot_check() (
  set -o pipefail
  local log="$COGAME_TEST_HOME/godot-check.log"
  "$GODOT_BIN" --headless --path "$ROOT_DIR" "$@" 2>&1 | tee "$log" || return "$?"
  if grep -Fq "SCRIPT ERROR:" "$log"; then
    echo "Godot reported a script error while running $*" >&2
    return 1
  else
    local status=$?
    [[ "$status" == 1 ]] || return "$status"
  fi
)
