# GPT Handoff: Draft Next Design Review

Date: 2026-07-07

This file is the entry point for the next ChatGPT design pass. The previous ready queue has been implemented by Codex. Use this handoff to decide which `DRAFT-NEXT-*` items should become implementation-ready.

## Files To Read

Primary:

- `docs/GAME_SPEC.md`
- `docs/IMPLEMENTATION_QUEUE.md`
- `docs/BATTLE_TURN_REPORT.md`
- `docs/implementation_queue_route_story_append_2026-07-04.md`

Implemented story/data references:

- `data/books.json`
- `data/memory_choices.json`
- `data/ending_rules.json`
- `data/ending_texts.json`

Ending text references:

- `docs/ED_HOSPITAL.txt`
- `docs/ED_TRUE_CLEAR.txt`
- `docs/ED_TRUE_FAIL.txt`
- `docs/ED_NORMAL_CLEAR.txt`
- `docs/ED_FICTION_CLEAR.txt`
- `docs/ED_FICTION_FAIL.txt`
- `docs/ED_BAD1.txt`
- `docs/ED_BAD2.txt`

Optional context:

- `data/bosses.json`
- `data/events_day.json`
- `data/fixed_day_night_events.json`
- `scripts/main.gd`
- `scripts/core/run_director.gd`

## Current Implementation State

- Route identity policy is now documented in `docs/GAME_SPEC.md`.
- Route foreshadow policy is now documented.
- `book_sleep`, `book_key`, and `book_mirror` reading text is implemented in `data/books.json`.
- Day2 / Day4 / Day6 MemoryChoice themes and display text are implemented.
- MemoryChoice UI no longer exposes exact `Touch` / `Distortion` values in the choice summary.
- Event effect summaries no longer show exact `歪み +N` / `歪み -N`.
- Day7 Final prelude route text is implemented before final bosses.
- `boss7_fiction_world` phase 2 reflect was smoothed from 2 to 1 on `d2_crown`.
- Playtest UI pass is implemented through `PLAYTEST-UI-008`.
- Battle readability, action disabled reasons, log formatting, Japanese status labels, memory flag hiding, title slot safety, delete confirmation, and title layout cleanup are implemented.
- `PLAYTEST-UI-006: Ending and result screen clarity` remains draft because it depends on `DRAFT-NEXT-002: FICTION Result Framing`.
- Route conditions, ending IDs, statistics keys, and MemoryChoice numeric effects are unchanged.

Latest Codex verification:

- `scripts/dev/check.sh`: passed
- `git diff --check`: passed
- Latest pushed commit: `7051e34 Improve playtest title safety UI`.

## Current Ending / Result UI Behavior

- When the run reaches an ending, `RunDirector.scene_text()` returns `state.ending_title` and `state.ending_text`.
- `scripts/main.gd` uses `state.ending_title` as the ended scene title.
- `_apply_ending(ending_id, result_label)` logs `クリア / <title>`, `敗北 / <title>`, or `終幕 / <title>`.
- `ed_fiction_clear` currently increments `fiction_clear_count`.
- `ed_fiction_clear` is mechanically a clear/victory result and should keep route IDs, ending IDs, statistics keys, and save shape stable unless GPT explicitly identifies a strong reason.
- No separate result summary card exists yet. If GPT wants one, specify the exact label text and whether it belongs in `scripts/main.gd`, `RunDirector.scene_text()`, `data/ending_texts.json`, or docs only.

## Current Route Identity

TRUE:

- Painful truth and acceptance.
- Requires deliberate play: `book_key`, Touch 2+, low distortion, high MP, no retire.
- Should feel intentional, not accidental.

NORMAL:

- Unresolved but stable survival.
- Not a failed TRUE. It is valid "live for now" resolution.

FICTION:

- Completed ideal world.
- Mechanically a clear/victory route, but narratively a tempting bad victory.
- Beautiful, seductive, and unsafe rather than simply happy.

## Draft Items To Decide

### DRAFT-NEXT-001: Conditional Route Foreshadow Events

Question:

- Should Day3 / Day5 / Day7 morning events branch text based on current route tendency?

Current options:

- A: Do not implement. Keep fixed text only.
- B: Branch only key fixed events such as Day3 / Day5 / Day7 morning.
- C: Add route-tendency variants broadly across day events.

Current recommendation from previous GPT pass:

- B, but only if the newly implemented MemoryChoice / book / Final prelude text still feels too subtle.

What GPT should decide now:

- Whether this should stay draft or become ready.
- If ready, specify exact target event IDs, route hint inputs, text variants, and acceptance checks.
- Separate data-only event text changes from any runtime support needed for conditional variants.

### DRAFT-NEXT-002: FICTION Result Framing

Question:

- How should FICTION_CLEAR be framed in result screens, ending lists, and future UI?

Current options:

- A: Clear. The protagonist experiences it as happiness.
- B: Bad. Reality-side recovery failed.
- C: Clear with narrative warning. Keep `fiction_clear_count`, but frame it as tempting bad victory.

Current recommendation from previous GPT pass:

- C.

What GPT should decide now:

- Whether this requires implementation now or just a documented policy.
- If implementation is needed, define exact UI/result text targets and whether statistics labels should remain unchanged.
- Do not rename route IDs, ending IDs, or statistics keys unless there is a strong reason.
- If this should unblock `PLAYTEST-UI-006`, provide a ready queue item with exact labels for:
  - result headline
  - result sublabel
  - log wording, if different from current `クリア / <title>`
  - whether FICTION_CLEAR should say `Clear`, `Clear?`, `Fiction Clear`, `理想の終幕`, or another Japanese-facing label.

### DRAFT-NEXT-003: MemoryChoices Numeric Retuning

Question:

- Should `seal / touch / write` numeric effects change after the text pass?

Current values:

- `seal`: 逆流値 -20, MP +5
- `touch`: 逆流値 +45, MP +15, Touch +1, Distortion +1
- `write`: 逆流値 +15, MP +10, Distortion +3

Current recommendation from previous GPT pass:

- Keep current values until more playtest/simulation evidence says otherwise.

What GPT should decide now:

- Whether to keep this draft, close it as no-op, or make a small ready tuning item.
- If tuning is recommended, specify exact numeric changes and the route behavior it should produce.
- Consider TRUE/FICTION accessibility, 逆流値 pressure, MP economy, and hidden distortion clarity.

### DRAFT-NEXT-004: Ending Text Consistency Review

Question:

- Do current ending texts match route conditions, route identity, and newly added book/MemoryChoice/Final prelude text?

Review targets:

- TRUE clear/fail
- NORMAL clear
- FICTION clear/fail
- BAD1
- BAD2
- Hospital/tutorial ending only if needed

Current read from previous GPT pass:

- FICTION_CLEAR looks aligned.
- FICTION_FAIL looks aligned.
- BAD1 looks aligned with repeated retire/start-failure.
- TRUE / NORMAL / BAD2 need another review after the story-text implementation pass.

What GPT should decide now:

- Which ending texts should remain unchanged.
- Which should be revised now.
- For revisions, provide replacement text or tightly scoped edit instructions.
- Keep route ID / ending ID names stable.

## Desired GPT Output

Return Markdown that can be pasted into `docs/IMPLEMENTATION_QUEUE.md`.

Use this structure:

```markdown
### GPT DESIGN REVIEW: Draft Next Decisions

- status: ready
- source: ChatGPT design review, `docs/GPT_DRAFT_NEXT_HANDOFF_2026-07-06.md`
- scope:
  - route foreshadow events
  - FICTION result framing
  - MemoryChoice numeric tuning
  - ending text consistency
  - playtest ending/result UI clarity

## Decisions

- ...

## Ready For Codex

### QUEUE-DRAFT-001: ...

- status: ready
- priority: high / medium / low
- target_files:
  - ...
- target_ids:
  - ...
- desired_change:
  - ...
- constraints:
  - ...
- acceptance_checks:
  - ...

### PLAYTEST-UI-006: Ending and result screen clarity

- status: ready, only if `DRAFT-NEXT-002` has exact UI copy
- priority: medium
- target_files:
  - `scripts/main.gd`
  - `scripts/core/run_director.gd`
  - `data/ending_texts.json`
  - `docs/ED_*.txt`
- desired_change:
  - ...
- constraints:
  - keep route IDs, ending IDs, statistics keys, and save shape stable
- acceptance_checks:
  - FICTION_CLEAR is understandable to a first-run tester without making it look like a normal happy ending
  - TRUE / NORMAL / BAD endings are not made more confusing

## Still Draft

### DRAFT-NEXT-...

- reason:
  - ...
- next_human_question:
  - ...
```

Rules:

- Only mark an item `ready` when Codex can implement it without guessing story intent.
- For text changes, provide actual replacement text or exact edit direction.
- For numeric tuning, provide exact numbers and expected route/simulation effect.
- For runtime changes, identify the current file likely to change and what behavior is expected.
- Keep route IDs, ending IDs, statistics keys, and save shape stable unless explicitly justified.
