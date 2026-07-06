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

## Route / Ending Identity

TRUE:

- Emotional role: painful truth and acceptance. The player chooses to face the memory body directly.
- Mechanical role: an intentional route requiring `book_key` completion, Touch 2+, low distortion, high MP, and `retire_count == 0`.
- Current stance: keep the route conditions. TRUE should feel deliberate, not accidental.

NORMAL:

- Emotional role: unresolved but stable survival. The player returns to reality without fully solving every memory.
- Mechanical role: standard clear for safe play, low-to-mid distortion, and enough MP.
- Current stance: NORMAL is not a degraded TRUE. It is a valid "live for now" ending.

FICTION:

- Emotional role: the completed ideal world. It is happiness from the protagonist's point of view, but a closed return from reality's point of view.
- Mechanical role: high-distortion route. It is a tempting bad victory, not a simple happy ending.
- Current stance: `FICTION_CLEAR` remains a clear/victory result mechanically, but story framing should read as seductive, beautiful, and unsafe.

Route IDs, ending IDs, and statistics keys are stable implementation identifiers and should not be renamed for prose reasons.

## Route Foreshadow Policy

Day events:

- Hint at route direction through atmosphere only.
- Do not show route names.
- Do not show exact hidden values.
- Conditional route-specific day text is a later draft task, not required for the current implementation pass.

Reading:

- `book_sleep`: NORMAL / survival / postponement.
- `book_key`: TRUE / truth / door.
- `book_mirror`: FICTION / temptation / ideal world.
- Book prose is stored in `data/books.json`.
- Each book has three reads. Each read grants `MP +2`.
- Completion rewards remain runtime mechanics, but completion summaries should match the actual reward:
  - `book_sleep`: `MP +10`, card gain, and a small easing of `歪み`.
  - `book_key`: `MP +15`, memory card gain, and the TRUE key flag.
  - `book_mirror`: `MP +12`, memory card gain, and a small increase of `歪み`.
- Book text may foreshadow route identity, but should not display route names or exact hidden values in narrative prose.

Memory choices:

- `seal`: safety and NORMAL-facing closure.
- `touch`: TRUE-facing contact with painful memory.
- `write`: FICTION-facing rewrite of memory.
- ST and MP may be shown numerically.
- Touch should be shown as prose such as `記憶に触れる`, not as an exact route counter.
- Distortion remains hidden. In UI prose, use `歪み`; do not expose the internal name `Distortion` or exact totals.

Final pre-route presentation:

- Do not display route names directly in narrative text.
- The text may strongly imply the destination:
  - TRUE: white door, name, key, no retreat.
  - NORMAL: morning light, unresolved memories, continuing anyway.
  - FICTION: warm completed town, no blame, beautiful unease.
- Runtime displays route-specific final prelude text immediately before the final boss starts.
- After the prelude, the final boss introduction should use generic wording rather than route labels.

Do not add a broad route meter or exact route forecast in this policy. The player should infer the route tendency through text, books, and memory choices.

## Memory Themes

Day2 memory theme: 名前を呼ばれた記憶.

- `seal`: the voice is closed away as something unheard.
- `touch`: the protagonist answers the name that was called.
- `write`: the voice is rewritten as a guiding sign into the dream/world.
- Boss angles:
  - `boss1_alley_shadow`: a calling voice following from the dark.
  - `boss2_night_nurse`: a real-name / identity check calling from the hospital side.

Day4 memory theme: 教室で誰かを助けられなかった記憶.

- `seal`: the classroom is closed again.
- `touch`: the protagonist looks at what they avoided seeing.
- `write`: the classroom is rewritten as a harmless day where no one was hurt.
- Boss angles:
  - `boss3_sand_classroom`: being there, deadline, and failure to arrive in time.
  - `boss4_endless_corridor`: looping avoidance and inability to return to the classroom.

Day6 memory theme: 病室と鏡、自分自身を見る記憶.

- `seal`: the hospital door is closed and the mirror is covered.
- `touch`: the protagonist touches the self in the hospital/mirror.
- `write`: the mirror side is rewritten as the real world.
- Boss angles:
  - `boss5_keyring_shadow`: hospital doors, charts, and keys that should not be used.
  - `boss6_mirror_room`: direct confrontation with the self reflected in the hospital room.

These themes are shared across same-day boss variants. Whichever boss appears, the post-boss MemoryChoice should still connect naturally to that day's memory theme.
