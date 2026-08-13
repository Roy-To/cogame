# Screen View Boundaries

## Goal

Reduce `main.gd` screen-specific rendering ownership without changing scene-node
ownership, command handlers, or save/gameplay behavior. Keep compatibility wrappers
so existing tests and debug tooling can continue calling the same methods.

## Boundaries

- `TitleScreenView`: title slot refresh and landscape/portrait positioning.
- `ConfigScreenView`: live option labels and run-history rendering.
- `DayScreenView`: day action hotspot rendering for portrait and pixel landscape.
- `StoryScreenView`: story body and choice rendering for portrait and pixel landscape.
- Existing `DesktopBattleRenderer` / `MobileBattleRenderer`: battle rendering.
- Existing phase presenters: route, shop, reward, story, day, and battle action models.

`main.gd` remains the composition root. It owns scene creation, node references,
signals, input routing, and phase transitions. Views receive the host explicitly and
must not retain it, so there is no second lifecycle or hidden game state.

## Compatibility

- Existing `_refresh_*`, `_render_*`, and `_mobile_adventure_body` entry points remain.
- View classes only format and assign UI state; commands continue through the phase
  command bus and director.
- The boundary check asserts that screen implementation markers do not drift back
  into `main.gd`.

## Verification

- Focused boundary, title slot, settings, accessibility, story, and battle checks.
- Landscape, portrait, normal-theme, and pixel-theme screenshot regression.
- Full repository check before integration.
