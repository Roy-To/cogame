# UI construction and run orchestration

The scene script combines UI construction with input, layout and runtime
updates. RunDirector also owns encounter construction, battle effects,
special rules, endings, backflow and text formatting.

Keep the scene as the owner of nodes, signals and live state. Use stateless
builders for the game shell, overlays, title, settings, mobile panels and
shared widgets. Pass the scene explicitly, keep existing view and renderer
entry points, and preserve node insertion order and signal targets. Include
the extracted UI sources in release freshness and portability checks.

Keep RunDirector as the command entry point. Group related rules in core
services, preserving public calls and existing cross-service or test hooks.
Use the same state and RNG. Avoid a chain of base classes or parallel copies
of game state. No changes to balance, input, text, persistence, save failure
handling or content are intended.

Verify ownership boundaries, compare both themes' scene trees with the
pre-split scripts, exercise mobile controls and the save/reload journey,
and run the repository headless suite with isolated user data.

## Where to edit

- `scripts/main.gd` owns scene lifecycle, input and UI refresh.
  `scripts/ui/builders/game_shell_builder.gd` composes the play screen.
  Title, config, overlays, mobile panels and the landscape HUD have their
  own builders in the same directory. Shared controls live in
  `ui_widgets.gd`, `card_widgets.gd` and `ui_styles.gd`.
- `scripts/core/run_director.gd` coordinates phases and owns the random
  number generator. Its services keep weak references to the director.
  `encounter_builder.gd` assembles formations. `battle_engine.gd` executes
  commands, `battle_effects.gd` resolves effects and targets,
  `battle_traits.gd` handles relics and powers, and `battle_specials.gd`
  handles special rules.
- `backflow_service.gd` schedules and applies backflows.
  `ending_service.gd` selects routes and resolves endings.
  `run_text.gd` formats run descriptions and combat summaries.
