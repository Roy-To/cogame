# Run History Presenter Design

## Goal

Move completed-run history formatting out of `scripts/main.gd` without changing the Config or ending-screen copy. The extracted boundary should be a pure presenter: history rows and ending metadata go in, display text comes out, and no scene nodes or save state are mutated.

## Scope

- Add `scripts/ui/presenters/run_history_presenter.gd`.
- Own duration, mode-summary, loop-average, recent-run, and ending-title formatting there.
- Reuse `RunHistoryService` inside the presenter for aggregation.
- Keep thin `main.gd` adapters for duration formatting, ending comparison text, and assigning the Config label.
- Add a headless presenter check covering empty history, legacy rows, title fallback, averages, Retire availability, and exact duration boundaries.

## Non-goals

- No history schema or save migration change.
- No wording, layout, sample limit, aggregation, or achievement change.
- No scene ownership or Config overlay restructure.

## Interface

```gdscript
format_duration(seconds) -> String
comparison_text(history, run_mode) -> String
config_text(history, achievements) -> String
```

The presenter retains no caller data. `config_text` accepts the achievement list only to resolve legacy rows that predate the stored `ending_title`; current rows continue to prefer their stored title.

## Verification

- Presenter-focused headless assertions.
- Existing repeat-run tempo UI integration check.
- Phase boundary, spec regression, full local check, scene load, and pixel QA.
- `git diff --check` and CI after push.
