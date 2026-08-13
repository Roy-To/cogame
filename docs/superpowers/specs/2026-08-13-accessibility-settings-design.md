# Accessibility display and motion settings

## Problem and outcome

Keyboard/gamepad navigation exists, but the game does not let players enlarge text, increase text/background separation, or suppress flashes and motion independently of animation speed. Add persistent accessibility settings that apply to title, configuration, story, map, battle, and dynamically generated action controls.

## Current behavior

`SettingsManager` schema version 3 stores audio, window, animation speed, and repeat-run assistance. `main.gd` creates most controls in code and uses many explicit font-size overrides. Animation speed zero removes most transitions, but there is no dedicated reduced-motion setting and several combat flashes, ambient movements, and boss shakes are controlled separately.

## Scope

- Add text scale values 100%, 115%, and 130%.
- Add high-contrast text mode.
- Add reduced-motion mode that suppresses ambient motion, flashes, lunges, fragments, and screen shake.
- Persist and migrate these settings through settings schema version 4.
- Expose all three controls in Config.
- Apply text scaling to existing and dynamically generated font-size overrides without cumulative rounding.
- Add settings and scene-level regression checks.

## Non-goals

- No font-family selector, color-blind simulation, screen-reader API, or arbitrary scale slider.
- Do not redesign layouts or remove the existing animation-speed control.
- Do not change gameplay timing, RNG, save schema, or audio behavior.

## Design and compatibility

The settings manager normalizes a small allowlist of scale values and boolean flags. Existing settings migrate with defaults matching current presentation. `main.gd` stores each control's original font override as metadata and always computes from that base, so repeated refreshes do not compound scale. A deferred pass after action rendering covers controls created during phase refresh.

High contrast adds dark text outlines to common text controls and raises the background scrim floor. Reduced motion uses a single predicate at effect entry points: effects complete immediately, while audio and state changes remain intact. Turning accessibility options off restores base font sizes, outline defaults, and normal effects.

## Verification

- Extend normalization/migration checks for invalid and valid accessibility values.
- Add a UI check covering config metadata, 130% scaling, high-contrast outline, non-cumulative reapplication, and reduced-motion predicates.
- Run settings, accessibility UI, gamepad UI, pagination UI, performance budget, and full project checks.
