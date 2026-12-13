# Save integrity and battle card availability

## Scope

On 23f0b4e, SaveManager can replace a good save with a short temporary
write and ignores backup write failures. A supported backup also permits
starting a session beside a newer save that every autosave will refuse.
The title checks the ending by loading the same slot again.

Stage and verify bytes before replacing each file. Keep the last usable
backup when recovering from an invalid primary. Fail on write or rename
errors without truncating a live file as a fallback. Share this path with
legacy migration, which must still validate before removing the source.
Keep version 11, current slot paths, read fallback and profile rules.
Guard session starts from title and settings against newer files and use
the existing summary for ended runs. This does not guarantee power-loss
durability or concurrent writes from multiple processes.

The UI applies enemy reach to self cards and the command list accepts
unplayable cards. Centralize eligibility in BattleEngine, exposed through
RunDirector for the UI and command list. Keep target selection optional
during mobile preview. Preserve execution order, card values and costs.
Leave unrelated scene decomposition, balance and story data out of scope.

A lethal hourglass hit during power play repopulated power_turn_flags
after victory. Stop the battle pipeline when the relic changes phase,
and cover both power and start-of-turn hits with a one-HP enemy.

## Verification

Exercise short writes, failed backup installation, recovery, migration,
future versions on either side, and ended-run navigation. Compare card
availability across execution, UI and command candidates. Run Godot 4.6
headless regression checks using a separate project name for user data.

## Simulation isolation

Godot 4.6 on macOS ignored the balance runner's user directory argument.
Three workers replaced a sentinel in slot 1 in an isolated test copy.
Give each worker its own home and data directories and verify the resolved
directory before constructing SaveManager. Use the existing test slot 80
by default and reject player or out-of-range slots before deletion.
