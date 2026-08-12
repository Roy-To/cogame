# Story Pagination Design

## Problem and intended outcome

Story-heavy phases currently render their full body in one scrollable text area while choices are immediately available. Long events and endings therefore read like reference text rather than a paced scene. Add page-by-page reading without introducing portraits, speaker labels, dialogue nameplates, or a new narrative viewpoint.

The intended result is that authored prose remains unchanged, the player advances through readable pages, and choices become available only after the current passage has been read to its final page.

## Current behavior and relevant code paths

- `scripts/core/data_store.gd::_resolved_fixed_event()` flattens `text_blocks` into the existing event `text` field.
- `scripts/core/run_director.gd::narrative_text()` exposes the complete event, memory-choice, and ending prose as one string.
- `scripts/main.gd::_scene_body_text()` and `_mobile_adventure_body()` render the full string in desktop and portrait/landscape adventure surfaces.
- `scripts/main.gd::_build_actions()` exposes event, memory, final-choice, and ending actions immediately.
- Repeat-run assist automatically resolves seen single-choice events and must retain that behavior.

## Scope

1. Add a UI-only story pagination state shared by desktop and mobile adventure surfaces.
2. Paginate `event`, `memory_choice`, `final_choice`, and `ended` narrative bodies.
3. Build pages deterministically from authored blank-line paragraphs and newline-delimited prose, packing short adjacent units up to a conservative character and unit limit. Preserve every character and its order.
4. Show `前へ` and `次へ` navigation actions with a `現在 / 全体` page indicator.
5. Hide gameplay choices until the final page. On the final page, restore the existing action buttons and confirmation behavior unchanged.
6. Reset to page one when the story identity changes. Returning to a phase after a save reload may also restart at page one because pagination is presentation state only.
7. Keep seen-event repeat-run auto-advance unchanged; assisted repeat events do not force the player through pages again.
8. Add focused headless UI coverage for page construction, navigation bounds, identity reset, final-page choice gating, and repeat-event behavior.

## Non-goals

- No portraits, protagonist sprite, speaker field, nameplate, or dialogue parsing.
- No typewriter animation, auto-play timer, voice playback, or BGM work.
- No changes to event JSON, ending text files, save schema, route logic, effects, or choice outcomes.
- No rewrite of existing prose and no automatic extraction of names from dialogue text such as `看護師「…」`.
- No broad `main.gd` or `run_director.gd` refactor.

## Proposed design and important alternatives

### Page construction

Create a small pure helper in `scripts/main.gd` that normalizes line endings, splits prose first on blank lines and then on non-empty authored lines, and packs adjacent units while both limits remain satisfied. A single oversized unit remains intact rather than being split in the middle of a Japanese sentence. This gives fixed events natural one-to-three page pacing and gives endings paragraph-based pacing without modifying source data.

Alternative rejected: make every physical line a page. Ending files contain prose formatting where that would create excessively short pages. Alternative rejected: split by punctuation. That would silently reinterpret authored dialogue and abbreviations.

### Presentation state

Store `story_page_identity` and `story_page_index` only in the scene controller. The identity combines phase with the stable event, memory boss/day, final-choice state, or ending ID. Synchronization clamps the page index and resets it when identity changes.

The desktop scene body and mobile adventure body call the same page accessor, so both layouts display identical prose and progress. Page actions use the normal action renderer and sound path, avoiding a second button system.

### Choice gating

While a non-final page is active, `_build_actions()` returns navigation actions only. On the final page it returns the existing gameplay actions. Moving back from the final page hides those choices again and clears any pending choice confirmation preview.

Repeat-run assist remains an explicit exception: a seen single-choice event may auto-resolve as it does now. This preserves the existing time-saving promise.

## Data, UI, and persistence impact

- Data files and save payloads are unchanged.
- Story text gains a page counter and navigation buttons.
- Gameplay choices are delayed until the last page for new/unassisted passages.
- Reloading during an event restarts presentation at page one but restores the same gameplay state and choice availability after paging forward.

## Error handling and compatibility constraints

- Empty text produces one empty page so existing actions remain reachable.
- Page indices are clamped after viewport refreshes and phase changes.
- Existing event-choice confirmation, cancel-day-action behavior, ending navigation, audio cues, autosave timing, and repeat-run assist remain intact.
- Both landscape pixel and portrait adventure renderers must use the shared page state.

## Test and verification plan

1. Add a focused Godot check that constructs representative event and ending prose and asserts complete lossless reconstruction, stable page limits, navigation bounds, identity reset, and final-page gating.
2. Assert a seen single-choice event with repeat-run assist remains auto-advance eligible.
3. Run the focused check in isolation, then add it to `scripts/dev/check.sh`.
4. Run `scripts/dev/check.sh`, `scripts/dev/ui_phase_smoke.sh`, and the normal/portrait screenshot path relevant to adventure phases.
5. Launch `scenes/main.tscn` headlessly to catch parse/startup errors and run `git diff --check`.
