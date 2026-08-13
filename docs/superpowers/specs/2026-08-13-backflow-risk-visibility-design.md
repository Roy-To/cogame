# Backflow Risk Visibility Design

## Problem and intended outcome

The UI currently shows Backflow as two accurate but disconnected numbers: the `0...100` trigger meter and the cumulative trigger count. Players can understand when the next Backflow event occurs, but cannot tell that cumulative counts `8`, `15`, and `25` cross important ending-outcome boundaries.

This produced a concrete Normal playtest failure: seed `303` defeated every Day 6 encounter with Retire `0`, but cumulative Backflow `15` exceeded the low-distortion Normal ending limit of `14` and resolved to `ed_bad2`. The result was mechanically correct but insufficiently telegraphed.

The UI should make cumulative Backflow risk legible throughout a non-tutorial run, especially at `14 -> 15`, without exposing route names, hidden Distortion, or the full ending formula.

## Current behavior and relevant code paths

- `data/ending_rules.json` owns the meaningful cumulative Backflow boundaries:
  - TRUE route maximum `7`;
  - NORMAL route maximum `14`;
  - FICTION route maximum `24`;
  - overflow BAD / secret threshold `25`.
- `scripts/main.gd::_refresh_ui()` renders the global header and main Backflow metric.
- `_st_tooltip_text()`, `_resource_tooltip_text()`, and `_backflow_status_text()` explain the trigger meter and cumulative count but not outcome risk.
- Landscape battle UI shows the trigger meter and cumulative count as separate compact resources.
- The tutorial has a fixed ending and should not imply that these main-run outcome bands apply.
- Exact Distortion remains hidden by design; `docs/GAME_SPEC.md` permits showing cumulative Backflow numerically.

## Scope

1. Derive four cumulative Backflow risk bands from `ending_rules.json` rather than duplicating numeric constants in UI code.
2. Show the current band beside the cumulative count in all persistent non-tutorial resource displays.
3. At the final count before a band transition, show `あと1回` so `14 -> 15` cannot be mistaken for a harmless increment.
4. Expand Backflow tooltips to explain that cumulative Backflow affects the ending direction while keeping route names and hidden conditions undisclosed.
5. Add focused pure-helper/UI checks and screenshot fixtures for representative boundary values.

## Non-goals

- No ending threshold, route, Backflow generation, event, card, reward, or balance change.
- No exact Distortion display.
- No route name, ending ID, secret condition, or full route checklist in the normal HUD.
- No modal confirmation before an action raises Backflow.
- No new interruption animation when crossing a cumulative-risk boundary; the existing Backflow occurrence alert remains unchanged.
- No risk label during the fixed-ending tutorial.

## Proposed design

### Data-derived risk model

Add a pure presentation helper that reads:

- `routes.true.backflow_max` (default `7`);
- `routes.normal.backflow_max` (default `14`);
- `routes.fiction.backflow_max` (default `24`);
- `backflow.bad_min` (default `25`).

Normalize the boundaries into strictly non-decreasing integers. If data is missing or malformed, use the safe defaults above. The helper returns:

```gdscript
{
  "id": "caution",
  "label": "注意",
  "color": Color(...),
  "next_threshold": 15,
  "remaining": 1
}
```

Risk bands are phrased as outcome pressure, not route eligibility:

| Cumulative Backflow | Label | Meaning shown to player |
|---:|---|---|
| `0...7` | 安定 | Ending pressure from cumulative Backflow is low |
| `8...14` | 注意 | A low-Backflow outcome is becoming harder to retain |
| `15...24` | 危険 | Cumulative Backflow is strongly restricting the ending direction |
| `25+` | 臨界 | The run has crossed the overflow boundary |

The labels intentionally correspond to real rule boundaries without naming TRUE, NORMAL, FICTION, BAD, or SECRET.

### Compact text

For non-tutorial runs, use:

```text
累計 13回　注意
累計 14回　注意・あと1回で危険
累計 15回　危険
累計 24回　危険・あと1回で臨界
累計 25回　臨界
```

The global header and main metric receive the full compact phrase. Very small battle chips use `14 注意` or `14 注意・残1` to avoid overflow. Existing trigger-meter text remains unchanged.

Tutorial displays retain the current plain cumulative count because the fixed tutorial ending ignores these bands.

### Tooltip copy

The cumulative-count tooltip becomes:

```text
逆流の累計発生回数
この周回で逆流が発生した合計回数です。
本編では累計回数が結末の方向に影響します。
安定 0–7 / 注意 8–14 / 危険 15–24 / 臨界 25以上
```

At a boundary precursor, append an explicit line such as `あと1回の逆流で「危険」に入ります。`

This discloses the Backflow bands but not the other required conditions. It also remains useful for mouse, keyboard focus, touch tooltip affordances, and accessibility text scaling.

### Color and accessibility

Use existing palette colors:

- 安定: teal;
- 注意: gold;
- 危険: warm red;
- 臨界: magenta/purple.

Color is supplemental. Every surface includes a text label, so the state does not rely on color perception alone. Avoid flashing or continuous animation.

## Compatibility and constraints

- No save or data-schema migration is required.
- Existing saved counts render immediately under the new presentation.
- Pending Backflow already contributes to cumulative count when requested, so the risk helper must not add pending reservations again.
- Active tutorial state always returns a neutral/plain presentation.
- If thresholds are reordered or malformed, the presenter must fall back to the standard `7 / 14 / 24 / 25` bands rather than presenting contradictory ranges.
- UI must fit landscape 1280×720 and portrait regression captures at standard and enlarged text settings.

## Test-first plan

1. Add pure-helper coverage for counts `0`, `7`, `8`, `13`, `14`, `15`, `24`, and `25`.
2. Verify `14` produces `注意・あと1回で危険` and `15` produces `危険`.
3. Verify malformed ending-rule thresholds use the default bands.
4. Verify tutorial presentation omits risk labels.
5. Extend a focused UI check for header, main metric, compact battle count, and tooltip copy.
6. Add screenshot fixtures at cumulative counts `14` and `15` to visually inspect the transition.
7. Run `scripts/dev/check.sh`, UI phase smoke, headless scene load, `git diff --check`, and pixel landscape QA.

## Material tradeoffs

- Showing the numeric bands reduces discovery mystery, but cumulative Backflow is already a visible route resource and the current opacity causes outcomes to feel arbitrary. Hiding route names and all non-Backflow conditions preserves meaningful discovery.
- A confirmation dialog before every risky gain would be safer but would directly undermine the new brisk Normal pacing. Persistent status and `あと1回` warning provide information without adding clicks.
- The four bands are shared by Normal and Hard because difficulty mode does not change ending rules. Labeling them as general outcome pressure avoids confusing the `Normal` difficulty name with the NORMAL ending route.

## Implementation result

- Added a data-derived presenter for `安定 / 注意 / 危険 / 臨界`, with validation and fallback to `7 / 14 / 24 / 25` when ending-rule thresholds are malformed.
- Persistent non-tutorial HUDs now show the cumulative count, text risk label, and supplemental teal/gold/red/magenta color. Compact pixel HUDs use `残1`; full HUD text and tooltips use `あと1回で…`.
- The cumulative tooltip explains all four Backflow bands and the imminent next boundary without exposing route names, ending IDs, or hidden Distortion.
- Tutorial runs keep the plain cumulative count and omit ending-risk guidance.
- Added focused checks for counts `0`, `7`, `8`, `13`, `14`, `15`, `24`, and `25`, malformed-rule fallback, header text, compact text, tooltip content, and tutorial exclusion.
- Added Day `14` and battle `15` screenshot fixtures. Pixel landscape QA passed with 34 screenshots; visual inspection confirmed `14 注意・残1` and `15 危険` fit and remain readable.
- `scripts/dev/check.sh` and UI phase smoke passed.
