# Protect player saves and separate screen interaction

The screenshot smoke test cleared slot 1 by default. The legacy migration
test removed the current player files until teardown. Run the main test
and capture scripts with a fresh home, verify Godot's actual user data
directory, and give migration fixtures independent paths even when run
directly. Reject capture slots outside the test range before scene startup.
Validate saved phases and days before backup rotation. Preserve version 11
and migration support for missing optional fields.

Keep the scene as the entry point for signals. Separate screen sizing and
battle layout from state updates. Route modal actions before gameplay
shortcuts, preserving deck preview scrolling, cancel and UI activation.
Let audio finish releasing when interaction tests exit and keep strict logs.

Verify isolated sentinel files, invalid primary recovery, keyboard and pad
routing, both layout modes, release journeys and the repository suite.
