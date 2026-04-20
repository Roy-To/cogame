# GAME_SPEC (human-readable, for your repo)

This project is a data-driven 7-day roguelike with:
- Day: 2 actions (ADV)
- Night: node run (battle + events)
- Night `E?`: direct high-risk candidate column, with no separate offer phase
- Backflow system: ST trigger meter with day-based roulette
- Boss memory choice: seal/touch/write
- Hidden Distortion parameter
- Day7 final route split: true / normal / fiction / instant bad
- Win/loss-based ending resolution and loop structure
- Save slots: normalized `profile / run / meta` JSON with legacy migration

See `docs/DATA_SCHEMA.md` for the effect DSL and special handlers.
