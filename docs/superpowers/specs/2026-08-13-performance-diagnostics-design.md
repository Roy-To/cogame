# Performance Budgets and Diagnostic Bundle

## Problem and intended outcome

The project catches gameplay and layout regressions, but it does not fail when a phase suddenly creates too many nodes/resources, consumes substantially more memory, or makes full UI refreshes slower. Player reports also lack a portable reproduction artifact. Add stable development budgets and a privacy-minimized diagnostic ZIP that makes performance and state-transition issues reproducible without copying save files or authored story text.

## Current behavior and relevant code paths

- `scripts/dev/simulate_run.gd` reports total simulation runtime and battle turn counts, but not engine frame, memory, resource, or scene-node metrics.
- `scripts/main.gd::_refresh_ui()` redraws the active presentation and is the main UI performance boundary.
- `RunState.log` and save payloads contain full narrative text and broad run state, so neither is suitable for a privacy-minimized support bundle.
- The settings screen has a status area and is an appropriate player-controlled export location.
- GitHub Actions has fast, full, and release jobs, but no performance budget job or diagnostic artifact check.

## Scope

1. Add a lightweight runtime sampler for frame-time percentiles plus engine node, object, resource, and static-memory monitors.
2. Add a bounded diagnostic action recorder containing only command IDs, sanitized scalar arguments, before/after phase, RNG checkpoint, and monotonic time.
3. Add a diagnostic ZIP builder containing a manifest, aggregate runtime metrics, a redacted run summary, the bounded action trace, and bounded diagnostic warnings.
4. Add a settings-screen button that writes the ZIP below `user://diagnostics/` and displays the resulting globalized path or a clear error.
5. Add a headless phase performance check with repository-owned budgets for day, event, night map, and battle fixtures.
6. Integrate focused diagnostic and performance checks into local checks and CI, retaining the JSON performance report as an artifact.

## Non-goals

- Do not include a save file, deck/card payloads, story/event prose, user home path, device unique ID, username, network information, screenshots, or crash dumps.
- Do not add telemetry upload, background networking, automatic submission, or external error-reporting services.
- Do not make CPU timing thresholds tight enough to be flaky across CI machines. UI refresh timing is recorded and bounded with a generous regression ceiling; structural metrics carry the stricter budgets.
- Do not optimize `_refresh_ui()` in this change. This establishes evidence and regression gates for later targeted optimization.

## Proposed design

`RuntimeDiagnostics` is a small Node sampled from `_process`. It keeps a fixed-size ring of frame durations and exposes aggregate p50/p95/max values with Godot Performance monitor counts. It performs no I/O.

`DiagnosticRecorder` is a `RefCounted` ring buffer. Main routes UI gameplay commands through one wrapper around `PhaseCommandBus`, recording only allowlisted scalar argument shapes. Unexpected strings are replaced with `[redacted]`. Warnings added by diagnostic/runtime facilities use the same bounded recorder.

`DiagnosticBundle` builds four JSON documents and writes them with `ZIPPacker`. Run data is reconstructed from explicit scalar fields and collection counts rather than filtering a full save, preventing newly added save fields from leaking by default. Output names use UTC timestamps and are written below `user://diagnostics`.

The performance check creates fresh deterministic main-scene fixtures for four representative phases, disables animation, settles frames, repeatedly invokes the UI refresh boundary, and writes a versioned report. Budgets live in `scripts/dev/performance_budgets.json`; node/resource/object ceilings are phase-specific, memory has a broad ceiling, and refresh p95 has a deliberately tolerant cross-machine ceiling.

## Compatibility and error handling

- No save or settings schema changes are required.
- Diagnostic collection is bounded and in-memory; failures never interrupt gameplay.
- ZIP creation failures return a structured error and leave the settings screen usable.
- Missing or malformed performance budgets fail development/CI clearly.
- Headless and unsupported renderer fields use stable fallback labels rather than failing export.

## Verification plan

- Unit-check recorder bounds and argument redaction.
- Export a real ZIP, read every entry back with `ZIPReader`, and assert required files plus absence of forbidden save/prose/path keys and fixture secrets.
- Measure all four phase fixtures, require every metric to remain within its budget, and retain the JSON report.
- Exercise the settings export button in a main-scene fixture and validate that it produces a readable ZIP.
- Run schema/static checks, the full project regression suite, UI phase smoke, and `git diff --check`.
