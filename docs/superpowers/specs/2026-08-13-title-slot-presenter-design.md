# Title Slot Presenter Design

## Problem and intended outcome

`scripts/main.gd::_refresh_title_overlay()` currently decides both how title controls are mutated and how save summaries are interpreted. Corrupt, empty, active, and completed saves each branch into different labels, tooltips, visibility, and Continue eligibility. This copy/policy block belongs at the title presentation boundary and is difficult to test without constructing the full scene.

Extract a pure presenter that turns a save summary into a small view model. Keep `main.gd` responsible only for assigning that view model to existing controls.

## Scope

- Add `scripts/ui/presenters/title_slot_presenter.gd`.
- Move Continue eligibility, quick-action tooltips, slot summary/meta/body copy, timestamp formatting, and new/delete button presentation into it.
- Keep phase-title resolution injectable so the current phase copy remains authoritative.
- Add a headless contract covering corrupt, empty, active, and ended summaries.
- Register the contract in `scripts/dev/check.sh` and the phase-boundary check.

## Non-goals

- No save schema, slot count, title layout, title progression, start/delete behavior, or wording change.
- No node ownership change and no scene rebuild.
- No changes to title background progression or achievement display.

## Interface

```gdscript
quick_actions(default_summary) -> Dictionary
slot_view(summary, phase_title: Callable) -> Dictionary
```

The returned dictionaries contain display strings and booleans only. They retain no save data and perform no filesystem or node mutation.

## Compatibility and verification

Unknown/missing summary fields keep their current fallbacks, old saves default to Hard, timestamps at or below zero render as `-`, and ended/corrupt saves cannot Continue. Verify with the new pure contract, existing title/run-mode/corrupt-save checks, full local suite, title screenshots, and CI.
