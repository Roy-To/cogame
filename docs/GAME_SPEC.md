# GAME_SPEC (human-readable, for your repo)

This project is a data-driven 7-day roguelike with:
- Day: 2 actions (ADV)
- Night: node run (battle + events)
- Night `E?`: direct high-risk candidate column, with no separate offer phase
- Night Day 1 / 3 / 5: the existing route is followed by a guaranteed terminal treasure node with a three-relic choice
- Backflow system: 逆流値 trigger meter with day-based roulette
- Boss memory choice: seal/touch/write
- Hidden Distortion parameter
- Day6 ending split, with Day7 unlocked only for true / fiction. After a Day6 defeat, apply the MP and Retire penalties first. A main run that survives the instant endings follows the same route check, including NORMAL clear. The tutorial ends at the hospital.
- Win/loss-based ending resolution and loop structure
- Save slots: normalized `profile / run / meta` JSON with legacy migration

## Run Modes

- Title navigation starts on Continue when an active save is available. Run replacement and deletion default to Cancel. The topmost menu owns keyboard and controller focus. Escape or B closes that menu and discards unsaved Config edits. A Day 1 guide waits for an explicit OK.
- New Game requires a run-mode choice. `Normal` is the recommended default presentation; `Hard` is the high-pressure full-route option.
- Mode is scoped to the run, saved immediately, restored unchanged by Continue, and recorded in title metadata and completed-run history.
- Tutorial rules take precedence over the selected mode.
- Normal Loop 2 uses the base `day_schedule.json` night route. It keeps all seven days, fixed events, bosses, treasures, and memory choices, but does not add Hard's extra `?` column to every night.
- Outside the tutorial, Normal enemy instances start with `ceil(encounter HP × 0.85)` HP. The first boss encounter (Day 2) uses an extra `0.95` HP multiplier for the whole formation before rounding encounter HP. Active saved battles keep their existing HP. See [Normal tempo measurements](NORMAL_TEMPO_2026-12-13.md).
- Normal keeps standard enemy damage and fully restores HP at the start of each day.
- Outside the tutorial, Hard multiplies enemy outgoing damage by `1.10` and retains `25%` of missing HP at the start of the next day. Defeat recovery remains full.
- Hard Loop 2 keeps the previous extended night route; authored enemy HP, rewards, MP, and shop prices are unchanged.
- Loop 3+ keeps the existing repeated-route compression and common-battle MP credit in both modes during the first Normal tuning pass.
- Existing saves without a mode field load as Hard so an active route does not change under the player.
- Completed main-run history aggregates clear rate and measured average Retire count separately for Normal and Hard. Legacy rows without a Retire metric remain marked unavailable instead of being treated as zero.

See `docs/DATA_SCHEMA.md` for the effect DSL and special handlers.

## Relic Reward Policy

- Shop and elite rewards draw from the same 30-relic non-boss pool: 12 common, 10 uncommon, and 8 rare.
- Shop rolls rarity first at common 84%, uncommon 15%, and rare 1% for each offer.
- Elite rewards weight each remaining relic by rarity: common 1.0, uncommon 0.75, and rare 0.38.
- Treasure rolls rarity first. Day 1 uses 50/35/15, Day 3 uses 40/35/25, and Day 5 uses 33/33/34 for common/uncommon/rare.
- Owned relics are excluded and each three-choice offer contains no duplicate IDs.

## Battle Formation

- Enemy formation has five slots: up to three enemies in the front row and up to two in the back row.
- There is no middle row.
- A player Attack cannot target an enemy in the back row while any front-row enemy is alive, unless the Attack can target the back row or targets all enemies.
- When every front-row enemy is defeated, all surviving back-row enemies immediately advance and become front-row enemies.
- One promoted enemy takes the center front slot. Two promoted enemies take the left and right front slots.

## Turn forecast

- The battle header projects incoming attacks, damage absorbed by player Block, remaining HP, Block gained by enemies and backflow pressure if the player ends the turn now.
- The forecast includes modifiers, multi-hit attacks and end-of-hand effects. It stops at victory, defeat or the end of enemy actions, before drawing the next hand.
- Each enemy label shows its projected action if the player ends the turn now. Attack is the total after modifiers and before player Block. The tooltip also gives absorbed damage and base values. A fully reduced attack shows zero. If the battle ends before an enemy acts, its label says so. A scheduled hand lock shows the maximum number of affected cards without drawing or revealing them.
- `危険` indicates projected HP depletion. `目安` indicates uncertainty. The forecast counts backflow triggers without resolving their random effects. The tooltip explains how unused and carried EN affect pressure.

### Card preview

- Portrait uses up to two rows of hand cards. Tap a card to inspect its full description and cost. Drag from anywhere on the card onto an enemy or the player strip to use it. An outside tap dismisses the preview without activating a pile or ending the turn. Only the original pointer may commit a drop. Esc or B, rotation, opening the deck, losing focus or a cancelled touch abandons the drag without spending energy.
- Regular landscape keeps the hand and pile controls below the scrollable battlefield. Each row holds five cards. The right panel shows the full text of the inspected card and restores battle details when inspection ends. Active effects on the selected enemy and player appear together below the enemies.
- In regular landscape the arrow keys or D-pad move through playable cards. Q/E or LB/RB changes the target while retaining the selected card. Enter or A confirms once, and T or Y ends the turn. An empty or entirely unavailable hand defaults to the end-turn button.
- Inspect a hand card by enlarging it, dragging it over an enemy, hovering on desktop, or moving keyboard or controller focus. The header compares ending now with playing the card and then ending. Leaving the card restores the current turn forecast.
- While inspecting a card, an enemy whose damage changes shows the unblocked amount before and after play. This includes the effect of earlier hits consuming Block. Defeated enemies lose their planned action. Surviving a lethal hit can reveal the actions of later enemies. Unavailable cards and unresolved random targets keep the current enemy labels. Pixel landscape places the enlarged card beside the enemy formation.
- Immediate values show total enemy HP lost after Block and overkill, the change in player Block, remaining EN and backflow pressure. A win or loss stops the forecast before rewards or defeat progression. Random outcomes are estimates.
- Targeting, hand and RNG changes occur on a private copy. An unavailable card shows the reason. Confirm and end-turn shortcuts are ignored while holding a card.
- Enemy previews show HP, Block, Weak and Vulnerable changes immediately after the card resolves, before the enemy turn. A follow-up effect after a kill appears on its actual recipient, using the original positions even when a back-row unit advances. The UI marks defeated targets, omits their status counters and hides individual predictions for randomized targets.
- A draw that could trigger different on-draw, end-of-turn or passive effects uses neutral placeholders. The UI shows `引く札で変動` in place of an exact final HP. Identical triggers, a known last card and whole-pile draws without on-draw effects retain their effects. This also applies to power draws and reshuffles.
- Memory cards show their immediate effects and the pressure and MP due after combat. The header totals all queued costs, including the inspected card. On a guaranteed win it shows the remaining pressure before rewards and the number of rolls reserved for the next battle. Cancelling restores the existing queue.

### Backflow after combat

- On victory, escape or defeat, each 100 points reached by the queued memory effects consumes 100 pressure and adds one to the cumulative count immediately. A blocked escape leaves the queue untouched.
- These rolls join daytime reservations. The HUD shows the pending count. Saving and continuing preserves it. Each roll resolves once at the start of the next battle using that day's table, without increasing the count again. Ordinary in-battle rolls still resolve in combat.
- The portrait header shows reservations alongside cumulative risk. When multiple draws resolve together, a single notification reports the number of draws and totals by effect. MP loss is capped at the available amount. The alert distinguishes an EN penalty already applied to the current hand from one due next turn. Loading a save does not replay resolved alerts.
- The updated cumulative count applies to the Day 6 route decision. Entering Day 7 preserves reservations. Ending a run clears any outstanding reservations and retains the cumulative count and remaining pressure. The final battle preview never promises another roll.

## Card rewards and night paths

- Portrait rewards reserve a full touch target for skipping and fit the card grid to the remaining area, including bonus choices. A tap opens the comparison. Swiping, rotating or interrupting a touch cancels a pending press, including acquisition and skipping.
- On a portrait reward screen, moving up from Skip focuses the last card even when a change in header height rearranges the rows.
- Rotation preserves the inspected card, and cancel returns keyboard or gamepad focus to that choice. Holding the rules text keeps navigation inside the comparison and blocks confirmation until the same pointer releases it.
- Inspecting a reward compares counts by base card, type and current cost. Upgraded copies count toward the base card. The comparison explains a relevant power interaction, a unique power restriction or the number of cards that fit the remaining base energy budget by printed cost.
- Highlighting a selectable night node follows outgoing edges only. The summary counts each reachable future node once, excluding the candidate itself. The map highlights the next edges in gold and later paths in teal. Scroll dragging cancels the preview. No future encounters are rolled.
- On entry, including Continue and returning from rewards, the portrait map reveals an available node. The summary follows the inspected row. The wheel scrolls vertically in portrait and horizontally on the landscape pixel map. Keyboard and controller focus follows the same route through a rotation. If a focused route is scrolled out of view, the first confirmation reveals it and a second confirmation enters it.

## Rest, relics and selection controls

- In portrait, the deck, draw, discard and exhaust piles use separate cost sections and non-overlapping cards. Dragging the list scrolls it, and dragging the scrollbar uses its native direction. Landscape retains the cost stacks. Rotation preserves filters and the inspected card but cancels an unfinished confirmation press.
- Rest shows actual healing after relic bonuses and the HP cap, the number of removable cards and the next reward size. Only opening the reward consumes temporary bonuses. Cancelling removal or passing a reward still spends the rest.
- A relic can be inspected and reselected before acquisition. The preview applies its grant on a private copy without progressing the route. Shop purchases and rewards use distinct actions. Confirmation rechecks the current offer.
- Deck filters combine type and cost and preserve the choice indices used for removal and upgrading. Keyboard and controller focus follows the selected card as the list scrolls. In the removal dialog the close action receives initial focus.
- A story reveal or page control cannot confirm the choice that replaces it. Reselecting returns to the same page. Page changes invalidate pending confirmation.
- Regular landscape keeps the current story choices below the scrollable text. Moving the pointer between choices also moves an existing keyboard selection. Rotating into regular landscape cancels pending touch confirmation.
- Day actions and reward choices precede the log in regular landscape. Extra reward rows scroll with the rest of the page.

## Decaying Battle Buffs

- `攻勢 X` (`offense`) adds X damage to every hit of an Attack. A `3 damage x2` Attack becomes `5 damage x2` at 攻勢2.
- `守勢 X` (`defense`) adds X Block each time positive Block is gained. `Block 4` becomes `Block 6` at 守勢2.
- Multiple applications add their values together.
- At the end of the affected side's turn, each of these values decreases by 1 and expires at 0.
- Card effect order is significant. `瞑想` gains Block before granting 守勢, so its own Block is not increased by the newly granted buff.

## Route / Ending Identity

TRUE:

- Emotional role: painful truth and acceptance. The player chooses to face the memory body directly.
- Mechanical role: an intentional route requiring `book_key` completion, Touch 2+, low distortion, low cumulative Backflow, and `retire_count <= 1`.
- Current stance: keep the route conditions. TRUE should feel deliberate, not accidental.

NORMAL:

- Emotional role: unresolved but stable survival. The player returns to reality without fully solving every memory.
- Mechanical role: a Day6 clear for safe play, low-to-mid distortion, and controlled cumulative Backflow.
- Current stance: NORMAL is not a degraded TRUE. It is a valid "live for now" ending.

FICTION:

- Emotional role: the completed ideal world. It is happiness from the protagonist's point of view, but a closed return from reality's point of view.
- Mechanical role: high-distortion route. It is a tempting bad victory, not a simple happy ending.
- Current stance: `FICTION_CLEAR` remains a clear/victory result mechanically, but story framing should read as seductive, beautiful, and unsafe.

Route IDs, ending IDs, and statistics keys are stable implementation identifiers and should not be renamed for prose reasons.

## Result Screen Policy

- The result screen shows the ending title, a result classification, a one-line reason, and the run summary before the ending prose.
- TRUE and NORMAL victories are both displayed as clear results. NORMAL is not described as a failed TRUE route.
- `FICTION_CLEAR` is displayed as `特殊クリア（FICTION）`: it remains a mechanical victory, while the result reason explicitly states that it is not a return to reality.
- Failure and instant endings use distinct classifications rather than the generic `Ending` label.
- Result copy is stored in `data/ending_texts.json` as `result_label` and `result_reason`; stable ending IDs are unchanged.
- The run summary may show Loop, Day, HP, MP, deck size, relic count, and cumulative Backflow. It must not expose exact hidden Distortion.
- During main runs, cumulative Backflow is presented as `安定 0–7 / 注意 8–14 / 危険 15–24 / 臨界 25+`. At `7`, `14`, and `24`, the HUD warns that the next Backflow crosses a risk boundary. Labels describe ending pressure without revealing route names or hidden Distortion conditions. The fixed-ending tutorial keeps a plain cumulative count.
- The ending summary records focused active playtime and displays total, battle, and story/choice time. Title and Config time are excluded; frame hitches contribute at most 0.5 seconds per frame.
- The profile retains up to 100 completed-run telemetry entries. The ending summary compares average active time and battle count for Loop 2 versus Loop 3+ when those samples exist. Config shows both averages with sample counts and the five most recent completed runs, including loop, ending, active time, and battle count.

## Config / Audio Policy

- Config is available from the title overlay, including while a run is active through the title return button.
- Settings are stored separately from save slots in `user://settings.json` and applied at startup.
- Supported settings are Master / BGM / SE volume, windowed / fullscreen mode, landscape or portrait window size, animation speed, text scale, high contrast, reduced motion, and repeat-run assist. The Windows-first default is 1280x720; portrait layouts remain available for mobile use and explicit selection.
- Repeat-run assist never changes Loop 1 or Loop 2. From Loop 3 onward it auto-resolves previously seen single-choice events and removes one confirmation step from previously seen branching events; unseen events and first-time main-loop story remain fully visible.
- From Loop 3 onward, night routes remove at most one repeated common-combat column per night. Elite, boss, treasure, and final gates remain; the skipped common battle's fixed MP reward is credited on night entry.
- Runtime guarantees `BGM` and `SE` Audio Bus names. Music uses `BGM`; sound effects use `SE`.
- Scene-aware BGM routing and crossfades are catalog-driven through `data/bgm_tracks.json`. Its production music paths are intentionally empty until licensed audio is supplied; SE assets are bundled.

## Route Foreshadow Policy

Day events:

- Day and night choices show immediate HP, MP, backflow pressure and queued rolls after applicable caps and relic bonuses. Reading previews include progress and completion rewards. Ambush previews show chance or guaranteed avoidance. They never reveal the encounter or roll the outcome.
- Hint at route direction through atmosphere only.
- Do not show route names.
- Do not show exact hidden values.
- Conditional route-specific day text is a later draft task, not required for the current implementation pass.

Reading:

- `book_sleep`: NORMAL / survival / postponement.
- `book_key`: TRUE / truth / door.
- `book_mirror`: FICTION / temptation / ideal world.
- Book prose is stored in `data/books.json`.
- Each book has two reads. Each read grants `MP +2`.
- Completion rewards remain runtime mechanics, but completion summaries should match the actual reward:
  - `book_sleep`: `MP +10`, card gain, a small easing of `歪み`, and `眠りの栞` (battle-end HP +1).
  - `book_key`: `MP +15`, memory card gain, the TRUE key flag, and `境界の鍵栞` (common-win MP +1).
  - `book_mirror`: `MP +12`, memory card gain, a small increase of `歪み`, and `鏡面の栞` (first Power each battle grants Block +2).
- Book text may foreshadow route identity, but should not display route names or exact hidden values in narrative prose.

Memory choices:

- `seal`: safety and NORMAL-facing closure.
- `touch`: TRUE-facing contact with painful memory.
- `write`: FICTION-facing rewrite of memory.
- Before confirming contact, the player can inspect the boss-specific memory card and the number of random curses that accompany it.
- 逆流値 and MP may be shown numerically.
- Touch should be shown as prose such as `記憶に触れる`, not as an exact route counter.
- Distortion remains hidden. In UI prose, use `歪み`; do not expose the internal name `Distortion` or exact totals.

Final pre-route presentation:

- Do not display route names directly in narrative text.
- The text may strongly imply the destination:
  - TRUE: white door, name, key, no retreat.
  - NORMAL: morning light, unresolved memories, continuing anyway.
  - FICTION: warm completed town, no blame, beautiful unease.
- Runtime displays route-specific final prelude text immediately before the final boss starts.
- After the prelude, the final boss introduction should use generic wording rather than route labels.

Do not add a broad route meter or exact route forecast in this policy. The player should infer the route tendency through text, books, and memory choices.

## Memory Themes

Day2 memory theme: 名前を呼ばれた記憶.

- `seal`: the voice is closed away as something unheard.
- `touch`: the protagonist answers the name that was called.
- `write`: the voice is rewritten as a guiding sign into the dream/world.
- Boss angles:
  - `boss1_alley_shadow`: a calling voice following from the dark.
  - `boss2_night_nurse`: a real-name / identity check calling from the hospital side.

Day4 memory theme: 教室で誰かを助けられなかった記憶.

- `seal`: the classroom is closed again.
- `touch`: the protagonist looks at what they avoided seeing.
- `write`: the classroom is rewritten as a harmless day where no one was hurt.
- Boss angles:
  - `boss3_sand_classroom`: being there, deadline, and failure to arrive in time.
  - `boss4_endless_corridor`: looping avoidance and inability to return to the classroom.

Day6 memory theme: 病室と鏡、自分自身を見る記憶.

- `seal`: the hospital door is closed and the mirror is covered.
- `touch`: the protagonist touches the self in the hospital/mirror.
- `write`: the mirror side is rewritten as the real world.
- Boss angles:
  - `boss5_keyring_shadow`: hospital doors, charts, and keys that should not be used.
  - `boss6_mirror_room`: direct confrontation with the self reflected in the hospital room.

These themes are shared across same-day boss variants. Whichever boss appears, the post-boss MemoryChoice should still connect naturally to that day's memory theme.
