# GPT Handoff: Human Design Review

Date: 2026-07-04

This file is the entry point for continuing design discussion in ChatGPT. Use it together with the referenced project docs, then write back actionable Markdown for Codex.

## Files To Read

Primary:

- `docs/GAME_SPEC.md`
- `docs/DATA_SCHEMA.md`
- `docs/IMPLEMENTATION_QUEUE.md`
- `docs/BATTLE_TURN_REPORT.md`

Ending text references:

- `docs/ED_HOSPITAL.txt`
- `docs/ED_NORMAL_CLEAR.txt`
- `docs/ED_TRUE_CLEAR.txt`
- `docs/ED_TRUE_FAIL.txt`
- `docs/ED_FICTION_CLEAR.txt`
- `docs/ED_FICTION_FAIL.txt`
- `docs/ED_BAD1.txt`
- `docs/ED_BAD2.txt`

Optional context:

- `docs/inferred_design.md`
- `data/ending_rules.json`
- `data/bosses.json`

## Current State

- Core loop, route endings, cards, relics, statuses, enemies, bosses, save/reload checks, and simulation tooling are implemented enough for automated tuning.
- `docs/IMPLEMENTATION_QUEUE.md` is the source of truth for implementation queue and completed Codex work.
- `docs/BATTLE_TURN_REPORT.md` contains current battle-turn observations and route-targeted final-route simulation results.
- Latest route-target tooling can simulate `normal`, `true`, and `fiction` route intent. It does not force a route; it plays toward that route and records failures.

## Route Conditions

TRUE:

- `retire_count == 0`
- `touch_count >= 2`
- `distortion <= 5`
- `mp >= 90`
- `run_book_key_complete`
- Final boss: `boss7_true_core`

NORMAL:

- `retire_count` between 0 and 2
- `distortion <= 9`
- `mp >= 45`
- Final boss: `boss7_normal_self`

FICTION:

- `retire_count` between 0 and 2
- `distortion >= 10`
- `mp >= 55`
- Final boss: `boss7_fiction_world`

## Recent Simulation Findings

Final route-targeted 10-seed sample:

- `normal`: NORMAL 10/10, clear 10/10.
- `true`: TRUE 10/10, clear 9/10, avg final turns 8.80, avg final HP after 35.60.
- `fiction`: FICTION 9/10, FICTION clear 8/9, avg final turns 11.67, avg final HP after 30.56.
- One FICTION-target sample ends before Final with `retire_count=3`; treat that as route/survival pressure, not final boss tuning evidence.

Current read:

- Do not nerf TRUE yet. The one TRUE failure is low-entry-HP plus deck/draw shape, not clearly a universal wall.
- FICTION is the main review candidate. The risky point is phase 2: `fiction_cleanse`, `reflect_charge`, `d2_crown` reflect, and vulnerable/fury pressure.
- If tuning FICTION now, prefer small smoothing over large HP changes.

## Decisions Already Made

- Late common fights may resolve faster after deck/relic growth; do not force every full-run common fight into 3-6 turns.
- Isolated enemies/bosses are useful for per-ID comparison, but Final bosses must be judged with route-state samples.
- `elv_white_order` does not currently need another bump.
- TRUE/FICTION need route-targeted samples rather than isolated-only conclusions.
- `docs/IMPLEMENTATION_QUEUE.md` should remain the implementation handoff artifact between GPT and Codex.

## Human Design Questions

Answer these as design/spec decisions, not code patches:

1. What should the emotional and mechanical identity of each ending route be?
   - TRUE: painful truth, acceptance, memory body.
   - NORMAL: ambiguous self, ordinary survival, unresolved but stable.
   - FICTION: ideal world, distortion completed, seductive but unstable.

2. Should FICTION feel like a valid alternate victory, a tempting bad victory, or a high-risk power route?

3. Should TRUE require more deliberate player intent, or is current `book_key + Touch 2 + low distortion + MP` enough?

4. Is `retire_count` the right gate for TRUE/FICTION narrative meaning?
   - TRUE currently requires no retire.
   - FICTION allows up to 2 retire.
   - `retire_count >= 3` causes bad/instant outcomes.

5. Should MemoryChoices stay as the main route-shaping lever?
   - `seal`: safer, lowers 逆流値 pressure.
   - `touch`: TRUE-facing, increases Touch and small distortion.
   - `write`: FICTION-facing, increases distortion.

6. Should FICTION final boss pressure be adjusted?
   - Option A: keep as-is; 8/9 FICTION clear is acceptable.
   - Option B: smooth phase 2 by reducing reflect or block slightly.
   - Option C: make FICTION route easier before Final instead of boss easier.
   - Option D: make FICTION intentionally swingy and document that as design.

7. Do ending texts match the route mechanics?
   - Check whether TRUE/FICTION/NORMAL clear/fail endings express the intended cost and meaning of each route.

8. What should Codex implement next?
   - Data-only tuning.
   - Ending/story text revisions.
   - Event route support.
   - More simulation/reporting.
   - UI/UX feedback for route state.

## Desired GPT Output

Please return Markdown that can be pasted into `docs/IMPLEMENTATION_QUEUE.md`.

Use this structure:

```markdown
### GPT DESIGN REVIEW: Route / Story / Final Flow

- status: draft or ready
- source: ChatGPT design review
- scope:
  - routes
  - endings
  - memory choices
  - final bosses

## Decisions

- ...

## Ready For Codex

### QUEUE-NEXT-001: ...

- status: ready
- priority: high / medium / low
- target_files:
  - ...
- desired_change:
  - ...
- constraints:
  - ...
- acceptance_checks:
  - ...

## Draft / Needs Human Judgment

### DRAFT-001: ...

- question:
  - ...
- options:
  - ...
- recommendation:
  - ...
```

Rules:

- Separate JSON/data-only changes from runtime/system changes.
- Mark implementation-ready items as `status: ready`.
- Mark story or design questions needing more discussion as `status: draft`.
- Do not ask Codex to implement broad vibes. Convert each ready item into concrete target files, desired changes, and acceptance checks.
- If recommending FICTION tuning, specify exactly which lever: HP, phase 2 block, reflect, action damage, route survival pressure, or text-only framing.
