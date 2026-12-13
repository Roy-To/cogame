# Source from the QA entry points after ROOT_DIR and GODOT_BIN are set.
# The caller owns the EXIT trap so its other temporary files are also removed.
COGAME_TEST_HOME="$(mktemp -d)"
export COGAME_TEST_HOME
export HOME="$COGAME_TEST_HOME" XDG_DATA_HOME="$COGAME_TEST_HOME" APPDATA="$COGAME_TEST_HOME"
unset COGAME_AUTO_LOAD_SLOT COGAME_AUTO_PHASE COGAME_AUTO_CONFIG
