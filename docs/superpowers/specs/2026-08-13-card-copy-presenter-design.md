# Card Copy Presenter Design

## Problem and intended outcome

`scripts/main.gd` owns card and effect copy for every surface: detailed tooltips, effect summaries, target badges, battle labels, reward labels, and shop labels. Extract these transformations into one presenter while preserving every existing string and keeping compatibility wrappers for current call sites.

## Scope

- Add `scripts/ui/presenters/card_copy_presenter.gd`.
- Move card type/cost/target copy, detailed tooltips, effect aggregation and labels, battle/reward labels, and shop-card label/tooltip formatting.
- Pass the host only where catalog lookup, Backflow conversion, MP, or shop pricing is required.
- Add a headless presenter contract and register it in the full and phase-boundary checks.
- Keep relic, shop remove/upgrade, memory-choice, availability policy, art, and layout in their existing owners.

## Compatibility

No card schema, behavior, balance, cost, truncation limit, or visible wording changes. `main.gd` retains one-line wrappers under the old private names so downstream code remains stable during staged extraction. Missing host/data keeps current fallbacks.

## Verification

Contract coverage includes X/fixed cost, standard/custom targets, merged Backflow deltas, card/status/buff/book effects, full tooltip sections, truncation, and insufficient-MP shop copy. Existing content, phase, battle, reward/shop, screenshot, full-suite, and CI checks remain required.
