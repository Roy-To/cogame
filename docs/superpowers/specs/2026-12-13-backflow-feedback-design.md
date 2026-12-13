# Readable backflow reservations and results

At 390 × 844, a win with 閉じた扉 at 82 displayed the reserved roll at about 4 px in the reward header. The next battle showed its result at about 7 px. When the same win and another reservation produced MP −1 and weak +2, only the second effect appeared.

- Keep the cumulative count, risk warning and next-battle reservation legible on portrait screens. Fit the available width at 100–130% text scale. Preserve the ordinary header, battle controls, reward choices and landscape layout on rotation.
- Fit the existing non-blocking notification to the viewport. Keep the narrative for one draw. For simultaneous draws show their count and all effects, combining repeated effects. Drive the notification from actual resolutions so that loading a save cannot replay it. A new notification replaces an older fade.
- Keep the draw order, effects, save format, timing of the draws and BGM unchanged. Log the actual MP lost when a draw hits the lower bound, and distinguish a penalty already applied to this turn from one due next turn. The display collects only transient results. Discard queued feedback on leaving the battle.
- Keep the player resources readable together. On the reward screen, reclaim space from duplicate headings and make Up from Skip reach the last choice even when the last row has two cards. Verify a real victory and next battle, a long curse message, multiple results, replacement, rotation, and both rendering modes with isolated saves.
