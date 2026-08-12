# Audit Follow-up Hardening Design

## Problem and intended outcome

The latest read-only audit found correctness, persistence, touch-input, data-contract, and release-pipeline defects that current checks do not detect. This batch should fix the confirmed defects, preserve recoverable save data and last-known-good build artifacts, and add regression coverage so malformed content or stale packages fail before release.

## Current behavior and relevant code paths

- `SaveManager` accepts non-empty dictionaries without validating the save shape, accepts future versions, can discard legacy `state` in hybrid payloads, and migrates the legacy file without an atomic verified write. `RunState` omits the three enemy-defeat presentation fields from serialization.
- Several content definitions and runtime handlers disagree: fiction reflect charge uses the wrong key; positive-event filtering admits negative MP and curses; relic triggers do not match their descriptions; power upgrades retain old text; one attack description is wrong; backflow curse-count configuration is unused; and one discard operation uses the wrong argument name.
- Night-map touch drags do not set the same click-suppression state as mouse drags.
- Web packaging checks existence but not freshness or PCK contents. Web image generation deletes the previous good output before conversion succeeds. Screenshot QA suppresses layout assertions and accepts resource-leak errors.
- Data reference checks validate IDs broadly but not operation-specific field contracts, several schedule/template references, duplicate template IDs, boss action references, or dead/unknown configuration keys.

## Scope

1. Harden save validation, backup fallback, future-version handling, hybrid legacy normalization, atomic legacy migration, and enemy-defeat presentation-state round trips.
2. Align confirmed gameplay behavior with existing player-facing descriptions and configuration, with focused tests.
3. Add touch-drag suppression without changing tap selection behavior.
4. Make Web asset generation and release packaging fail-safe, and strengthen screenshot/log QA.
5. Expand data-contract checks for the audited blind spots and correct the ignored discard argument.
6. Resolve `pwr_small_light` conservatively by evaluating its threshold against the hand at turn start, before the normal draw, matching the wording “at turn start.”

## Non-goals

- No unrelated balance tuning, UI redesign, save-format renumbering, or broad refactor of `main.gd`/`run_director.gd`.
- No deletion or replacement of unrelated uncommitted user assets.
- No publishing, committing, or staging.

## Proposed design and important alternatives

### Persistence

Introduce one semantic save validator used by summary and load paths. Require a supported version and a usable current `run` payload, while routing payloads with legacy `state` through migration. Reject future versions without rewriting them and fall back to a valid backup. Persist the three defeat-effect fields. Write legacy migration output through the existing temporary/flush/replace discipline, validate the result, and delete the legacy source only after success.

Treat unsupported future saves as non-continuable but distinct from an empty slot. Silent downgrade is rejected because it can destroy data created by newer builds.

### Gameplay and data

Use the runtime key expected by reflect charge, classify duplicated positive effects by effective value/content rather than operation name alone, separate enemy-defeat, battle-end, and battle-win relic triggers, and consume configured backflow curse counts. Supply explicit upgraded text for power cards rather than attempting unsafe natural-language rewriting. Correct descriptions where runtime behavior is already internally consistent.

For `pwr_small_light`, snapshot the pre-draw hand size and apply its bonus after the normal draw when the snapshot meets the threshold. This preserves normal draw sequencing while making the documented condition meaningful.

### Input and release safety

Track touch press/drag/release state and reuse the existing movement threshold to suppress a synthesized button press after scrolling. Generate Web images into staging and replace outputs only after every image validates. Require Web packages to be newer than release inputs and audit required PCK assets. Stop/free screenshot scenes before quitting; reject unexpected Godot errors and leaks; enable layout assertions for normal and portrait captures and extend overlay coverage where fixtures exist.

### Validation

Add operation-specific required-key/type checks, schedule and fixed-event references, encounter-template uniqueness, boss phase/action references, book/status identity checks, and known-key checks for audited configuration sections. Keep validators compatible with intentional optional fields and special tokens.

## Compatibility and error handling

- Valid current and legacy saves remain loadable; invalid primary saves fall back to valid backups. Unsupported future saves and invalid files remain untouched.
- Existing taps, mouse drags, and desktop input behavior remain unchanged.
- Failed Web conversion or packaging leaves the last-known-good output intact and returns non-zero.
- Gameplay changes follow existing Japanese descriptions/configuration; no save schema version change is required.

## Test and verification plan

- Add focused save tests for semantic-invalid primary plus valid backup, future versions, hybrid payloads, atomic migration failure behavior where injectable, and defeat-effect round trips.
- Add focused gameplay tests for reflect charge, event-positive filtering, relic trigger timing, power text, small-light sequencing, backflow counts, and operation arguments.
- Add ScreenTouch/ScreenDrag regression coverage proving drag scrolls without selecting and tap still selects.
- Add release-script tests or deterministic audit modes for stale PCKs and interrupted Web image generation; run screenshot captures with leak/error rejection and layout assertions.
- Run JSON parsing, data/content checks, focused new tests, `scripts/dev/check.sh`, UI smoke, pixel landscape QA, shell syntax checks, and `git diff --check`.
