# Platform Foundation and Presentation Roadmap

## Problem and intended outcome

The game is feature-rich and already has extensive local verification, but most runtime behavior is concentrated in `scripts/main.gd` and `scripts/core/run_director.gd`, content contracts are enforced by hand-written checks, simulations cannot replay a recorded failure exactly, and the release checks are not enforced by hosted CI. Player-facing story, controller, and music work would add more cross-cutting behavior to those same files.

Implement the requested work in dependency order: phase boundaries, JSON Schema, deterministic replay/fuzz, CI, portrait-free story presentation, controller support, and an asset-optional BGM runtime. Preserve gameplay and data compatibility throughout.

## Current behavior and relevant code paths

- `scripts/main.gd` is 10,393 lines and owns every phase's UI construction, rendering, input, audio cues, and command dispatch.
- `scripts/core/run_director.gd` is 5,225 lines and owns every phase transition plus battle, route, reward, event, ending, and save orchestration.
- `data/*.json` contains 22 catalogs. `scripts/dev/data_reference_check.gd` provides broad custom validation but there are no standard schemas usable by editors or generic CI tooling.
- `scripts/dev/simulate_run.gd` is seeded and can verify one save reload, but it does not emit or consume a canonical action/RNG replay log and the default full check uses five fixed seeds.
- There are no GitHub Actions workflows. Several scripts contain local macOS dependency defaults.
- Story passages are full scrollable bodies with immediate choices. The approved ADV direction excludes portraits and speaker/nameplate presentation.
- Runtime input is mouse/touch-led. `ui_cancel` is used, but phase-complete focus/controller navigation is not established.
- The BGM audio bus and volume setting exist, but there is no BGM player or bundled music.

## Scope and ordered milestones

### 1. Phase boundaries

- Introduce a phase registry with stable IDs, groups, presentation surface, and transition/event metadata.
- Extract deterministic route construction from `RunDirector` into a route phase service.
- Extract battle-effect/runtime helpers and reward/shop policy in small compatibility-preserving services where callbacks or state ownership remain explicit.
- Move phase presentation models and command routing out of the monolithic UI incrementally.
- Retain `RunDirector`'s existing public methods as a compatibility facade for tests, saves, and UI callers.
- Add focused contract tests before each extraction and keep behavior snapshots stable.

### 2. JSON Schema

- Add draft 2020-12 schemas for shared definitions and every data catalog family.
- Validate all catalogs with a repository-pinned Node validator.
- Cover effect operations, conditions, IDs/enums, phase IDs, encounter slots, and catalog-specific required fields.
- Keep semantic cross-file references in the existing Godot validator while avoiding duplicated structural rules where practical.
- Make runtime load failures identify the file and malformed path without changing valid content.

### 3. Deterministic replay and fuzz

- Define a versioned replay format containing initial seed/profile, stable commands, command arguments, pre/post phase, RNG state checkpoints, and state digests.
- Record and replay through the same phase command boundary used by the UI and simulator.
- Add invariants for resources, deck zones, enemy formation, pending subphases, route reachability, and terminal states.
- Add bounded property/fuzz runs; retain the failing seed/replay as an artifact and support exact local reproduction.

### 4. CI integration

- Add fast, full, and release GitHub Actions jobs with pinned Godot and Node versions, Git LFS, dependency caching, and artifact upload.
- Make scripts accept portable tool paths; local defaults remain conveniences rather than CI requirements.
- Run schema and focused unit checks in fast CI, deterministic simulations/fuzz in full CI, and Web/Windows audits in release CI.
- Do not publish a release or modify external services.

### 5. ADV presentation

- Implement the separately approved `2026-08-12-story-pagination-design.md`.
- Do not add portraits, speaker labels, or nameplates. Preserve authored prose and embedded dialogue.
- Add page navigation, progress, final-page choice gating, restrained transitions, and existing repeat-run behavior.

### 6. Keyboard and gamepad

- Add semantic InputMap actions, focus ownership per phase, card/enemy selection, cancel/confirm behavior, and last-input-aware prompts.
- Ensure mouse and touch behavior remains available and test phase-complete navigation.
- Add reduced-motion and readable-focus compatibility; key rebinding is optional unless the initial mapping proves insufficient.

### 7. Asset-optional BGM

- Add a catalog-driven BGM player on the existing BGM bus with phase/context selection, loop support, crossfades, pause/resume positions, and Config volume integration.
- Ship an empty/default catalog and tolerate missing streams without warnings during normal play.
- Add data and release checks so later licensed files can be inserted without code changes.

## Non-goals

- No gameplay balance changes, prose rewrites, route/ending ID renames, save-schema reset, or content deletion.
- No portraits, speaker metadata migration, voice acting, or generated music.
- No release publishing, code signing, marketplace upload, or external deployment.
- No big-bang rewrite of `main.gd` or `run_director.gd`; extraction must remain bisectable and testable.

## Compatibility and error handling

- Current saves, settings, data IDs, commands, URLs, and export presets remain compatible.
- New phase and replay formats are versioned. Unknown future versions fail without overwriting source artifacts.
- Schema diagnostics fail development/CI checks but runtime keeps a clear, non-destructive error path for malformed packaged content.
- Missing BGM is a supported state until assets are supplied.

## Verification plan

- Capture the pre-change full-check baseline and run focused tests after every extraction.
- Run `scripts/dev/check.sh`, UI phase smoke, pixel landscape QA, main scene startup, Web hardening, shell syntax checks, and `git diff --check` at relevant milestones.
- Validate every schema against all current catalogs plus intentionally malformed fixtures.
- Prove a recorded simulation replays to identical checkpoints and that fuzz failures produce a reusable artifact.
- Exercise keyboard/gamepad navigation across all supported phases and screenshot ADV pages in landscape and portrait layouts.
- Verify BGM state transitions with generated silent test streams or test doubles, while leaving production music assets absent.
