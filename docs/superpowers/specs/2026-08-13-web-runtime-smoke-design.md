# Web Runtime Browser Smoke

## Problem and intended outcome

The Web release pipeline validates asset conversion, package freshness, and PCK contents, but never starts the exported game in a browser. A valid-looking package can therefore ship with a WebAssembly startup failure, missing runtime resource, blank canvas, console exception, or severe frame-progress regression. Add a reproducible Chromium smoke that exports the actual game, serves it with controlled headers, confirms visible canvas output, samples animation-frame progress, and retains evidence in CI.

## Current behavior and relevant code paths

- `export_presets.cfg` contains the non-threaded `Web Mobile Test` preset at `build/web/index.html`.
- `scripts/dev/web_release_hardening_check.sh` uses fixtures to verify packaging failure behavior but does not launch the game.
- `scripts/dev/package_web_release.sh` expects `index.html`, JavaScript, PCK, and WASM output and audits package contents.
- The release CI job installs Godot export templates and audits a Windows export only.
- The local machine has Godot 4.6 Web templates and Google Chrome; CI can use Playwright-managed Chromium.

## Scope

1. Pin Playwright as a development dependency.
2. Add a Node smoke runner with a local static server, correct MIME types, deterministic cache policy, and optional COOP/COEP headers.
3. Launch Chromium at 1280x720, fail on page errors, failed same-origin runtime requests, severe console messages, missing/zero-size canvas, startup timeout, or insufficient `requestAnimationFrame` progress.
4. Capture startup duration, canvas dimensions, animation-frame interval percentiles, console diagnostics, and failed requests in a versioned JSON report.
5. Capture a screenshot after startup and keep it with the exported Web build as a CI artifact.
6. Add a shell entry point that can either export first or smoke an existing build. Local Chrome may be supplied through `COGAME_CHROMIUM_PATH`; otherwise Playwright resolves its managed browser.
7. Extend release CI to install Chromium, export the real Web target, run the smoke, and upload evidence alongside the Windows audit.

## Non-goals

- Do not publish or deploy the Web build.
- Do not automate full gameplay or replace the existing Godot phase/UI tests.
- Do not establish tight GPU frame-time budgets in virtualized CI. The smoke verifies continuous frame progress and reports timing; structural and UI-refresh budgets remain in the headless performance check.
- Do not enable Web threads, PWA mode, service workers, analytics, or external network calls.

## Proposed design

`web_runtime_smoke.mjs` owns both the ephemeral HTTP server and Playwright browser lifecycle. It serves only files below the selected build root, prevents path traversal, maps WASM/PCK/JS MIME types, and reports any same-origin 4xx/5xx response or request failure. After navigation it waits for a visible canvas with nonzero backing dimensions, samples 120 animation frames in the page, and writes JSON plus PNG outputs.

`web_runtime_smoke.sh` validates tools and paths, optionally invokes the pinned Godot Web export, then runs the Node probe. Environment variables control build path, browser executable, report/screenshot path, export skipping, and startup timeout without changing normal defaults.

The release job installs Playwright Chromium, runs the shell entry point, then performs the existing package audit. The Web artifact is always uploaded on failure or success for diagnosis.

## Compatibility and error handling

- Existing Web export settings and package filenames remain unchanged.
- The server binds only to `127.0.0.1` on an ephemeral port and closes in `finally`.
- Browser and server processes are closed even when navigation or assertions fail.
- Reports omit cookies, local storage, response bodies, user paths, and external request payloads.
- Browser console warnings are recorded but only errors fail unless they match known harmless browser noise.

## Verification plan

- Add a static contract check that rejects missing build files and path traversal.
- Export the real Web preset locally with Godot 4.6.
- Run the real build in Chrome, require visible nonblank canvas dimensions and 120 animation-frame samples, and inspect the generated screenshot/report.
- Run the existing Web hardening check, package audit, full local regression, YAML/shell/static checks, and `git diff --check`.
- Push to main and confirm fast/full/release CI, including the new Web runtime smoke, succeeds.
