# Card Roster Design 2026-07-12

Status: first implementation completed. Numeric balance remains tentative.

Implementation note: the initial runtime uses deterministic effects where card-selection UI or new conditional targeting would otherwise be required. In particular, `skl_count_cards` discards randomly, and several proposed conditional cards use fixed damage/block values in `data/cards_expansion.json`. The JSON is the authoritative implemented behavior; this document preserves the longer-term design intent.

## Goals

- Normal card pool: Attack 30 / Skill 30 / Power 15.
- Memory cards and Curses remain separate pools.
- Base Energy rises after the Day 2 / 4 / 6 bosses, so expensive cards must not be balanced only for the opening 2 Energy state.
- Up to five enemies can appear in a front-three / back-two formation. Single-target, row, backline, and all-enemy cards must retain different jobs.
- New cards should use existing effect operations where possible. Power cards require a battle-scoped trigger system.

## Rarity distribution

| Type | Common | Uncommon | Rare | Total |
|---|---:|---:|---:|---:|
| Attack | 12 | 12 | 6 | 30 |
| Skill | 12 | 12 | 6 | 30 |
| Power | 5 | 6 | 4 | 15 |

## Attack cards

Existing Attack cards remain unchanged for the first implementation pass. Values below are the intended baseline and should be retuned only after the expanded roster simulation.

| Rarity | ID | Name | Cost | Target | Base effect | Upgrade |
|---|---|---|---:|---|---|---|
| Common | atk_strike | ストライク | 1 | Single | 6 damage | 9 damage |
| Common | atk_quick_cut | 小さな傷 | 0 | Single | 4 damage | 6 damage |
| Common | atk_double_tap | ダブルストライク | 1 | Single | 3 damage x2 | 4 damage x2 |
| Common | atk_nudge | つつく | 1 | Single | 5 damage, Weak 1 | 7 damage, Weak 1 |
| Common | atk_hesitation | ためらい | 1 | Single | 5 damage, draw 1 | 7 damage, draw 1 |
| Common | atk_front_sweep | 前列を払う | 1 | Front enemy | 8 damage | 11 damage |
| Common | atk_scatter_needles | 散らばる針 | 1 | Random | 3 damage x3 | 4 damage x3 |
| Common | atk_guarded_step | 庇いながら進む | 1 | Single | 5 damage, Block 5 | 7 damage, Block 7 |
| Common | atk_line_cut | 列を切る | 1 | Selected row | 5 damage to each enemy in row | 7 damage each |
| Common | atk_front_break | 前列崩し | 1 | Front enemy | 6 damage, remove target Block | 9 damage, remove Block |
| Common | atk_thrown_clip | 投げた留め具 | 1 | Backline | 7 damage | 10 damage |
| Common | atk_step_in | 踏み込む | 1 | Single | 7 damage; 10 if target is guarding | 9 damage; 13 if guarding |
| Uncommon | atk_heavy_blow | 重い一撃 | 2 | Single | 16 damage | 22 damage |
| Uncommon | atk_scratch_all | 掻き消す | 2 | All enemies | 7 damage each | 9 damage each |
| Uncommon | atk_expose | 露わ | 1 | Backline | 7 damage, Vulnerable 2 | 9 damage, Vulnerable 2 |
| Uncommon | atk_three_slices | 三つ裂き | 1 | Random | 4 damage x3 | 5 damage x3 |
| Uncommon | atk_alarm_spike | アラーム片 | 1 | Front enemy | 8 damage, Weak 1 | 11 damage, Weak 2 |
| Uncommon | atk_row_echo | 横切る反響 | 1 | Selected row | 6 damage each | 8 damage each |
| Uncommon | atk_back_probe | 奥を探る | 1 | Backline | 9 damage | 12 damage |
| Uncommon | atk_back_lantern | 奥の灯り | 1 | Backline | 8 damage, Weak 1 | 11 damage, Weak 1 |
| Uncommon | atk_lowest_finish | ほころびを突く | 1 | Lowest HP | 11 damage | 15 damage |
| Uncommon | atk_loud_noise | 大きな物音 | 2 | All enemies | 8 damage each | 11 damage each |
| Uncommon | atk_cross_row | 横断する傷 | 2 | Selected row | 9 damage each, Vulnerable 1 | 12 damage each, Vulnerable 1 |
| Uncommon | atk_silence_support | 支えを断つ | 1 | Backline | 8 damage; 12 against support/debuffer role | 11; 16 against role |
| Rare | rare_flash | 閃光 | 2 | All enemies | 10 damage each, Weak 1 | 13 damage each, Weak 1 |
| Rare | atk_many_scratches | 無数の傷 | 2 | Random | 4 damage x5 | 5 damage x5 |
| Rare | atk_guard_pierce | 隙間を抜ける | 1 | Highest attack | 12 damage, Block 6 | 16 damage, Block 8 |
| Rare | atk_severing_line | 断絶線 | 2 | Selected row | 12 damage each | 16 damage each |
| Rare | atk_room_collapse | 部屋が崩れる | 3 | All enemies | 13 damage each | 17 damage each |
| Rare | atk_last_name | 最後に名前を呼ぶ | 2 | Single | 18 damage; 30 if target HP is at or below 30% | 23; 36 if threshold met |

### Attack constraints

- All-enemy damage is evaluated at up to five targets. `atk_room_collapse` must not receive flat attack relic bonuses per target more than once unless explicitly intended.
- Random multi-hit cards are single-target leaning when one enemy remains and board-clear tools when many remain. Their total damage is kept below deterministic single-target Rare damage.
- Backline cards bypass guarding only when their card data explicitly allows it.
- Role-based bonus damage uses stable `combat_role` tags, not enemy IDs.

## Skill cards

Existing Skill cards remain unchanged for the first implementation pass.

| Rarity | ID | Name | Cost | Target | Base effect | Upgrade |
|---|---|---|---:|---|---|---|
| Common | def_defend | ガード | 1 | Self | Block 5 | Block 8 |
| Common | skl_breath | 息を整える | 1 | Self | Block 4, draw 1 | Block 6, draw 1 |
| Common | skl_focus | 集中 | 0 | Self | Next-turn draw +1 | Next-turn draw +2 |
| Common | skl_small_rest | 小休止 | 1 | Self | Heal 4 | Heal 7 |
| Common | skl_wall | 壁をつくる | 2 | Self | Block 14 | Block 18 |
| Common | skl_fold_sheet | シーツを整える | 1 | Self | Block 7, remove Vulnerable 1 | Block 10, remove Vulnerable 2 |
| Common | skl_row_screen | 列の遮蔽 | 1 | Self/front | Block 8, Weak 1 to front enemy | Block 11, Weak 1 |
| Common | skl_count_cards | 枚数を数える | 0 | Self | Draw 1, discard 1 chosen card | Draw 2, discard 1 chosen card |
| Common | skl_lower_voice | 声を落とす | 1 | Single | Weak 2 | Weak 3 |
| Common | skl_move_cover | 遮蔽物を移す | 1 | Self | Block 6; next backline-target card costs 1 less this turn | Block 9; same discount |
| Common | skl_prepare_next | 次を準備する | 1 | Self | Draw 1; next Attack this turn gains 3 damage | Draw 1; bonus 5 |
| Common | skl_shake_off | 振り払う | 1 | Self | Remove Weak 1 and Vulnerable 1; Block 4 | Remove 2 each; Block 5 |
| Uncommon | skl_clear_mind | 意識を戻す | 1 | Self | Remove all debuffs by 2, draw 1 | Remove all debuffs, draw 1 |
| Uncommon | skl_tidy | 整頓 | 1 | Self | Block 10, next-turn Energy +1 | Block 13, next-turn Energy +1 |
| Uncommon | skl_pocket_note | 小さなメモ | 0 | Self | Draw 2, next-turn draw -1 | Draw 3, next-turn draw -1 |
| Uncommon | skl_shallow_sleep | 浅い眠り | 1 | Self | Draw 2, Block 4 | Draw 2, Block 7 |
| Uncommon | skl_steady | 足元を確かめる | 1 | Self/single | Block 7, Weak 1 to enemy | Block 10, Weak 1 |
| Uncommon | skl_spare_key | 予備の鍵 | 1 | Self | Block 6, draw 1, next-turn Energy +1 | Block 8, draw 2, next-turn Energy +1 |
| Uncommon | skl_group_flinch | 一斉に怯ませる | 1 | All enemies | Weak 1 to all, Block 5 | Weak 1 to all, Block 8 |
| Uncommon | skl_back_warning | 背後注意 | 1 | Backline | Weak 2, draw 1 | Weak 3, draw 1 |
| Uncommon | skl_mark_row | 列に印をつける | 1 | Selected row | Vulnerable 1 to enemies in row, draw 1 | Vulnerable 2, draw 1 |
| Uncommon | skl_recycle | 思い返す | 1 | Self | Return one non-Rare card from discard to hand; Exhaust | Cost 0; Exhaust |
| Uncommon | skl_curse_wrap | 包み隠す | 1 | Self | Exhaust one Curse in hand; Block 8 | Block 12 |
| Uncommon | skl_emergency_route | 逃げ道を作る | 2 | Self | Block 12; Weak 1 to all attacking enemies | Block 16; Weak 1 |
| Rare | rare_stillness | 静止 | 2 | Self | Block 18, remove all Weak and Vulnerable | Block 24, cleanse |
| Rare | rare_anchor | 錨 | 1 | Self | 30% attack reduction this turn, Block 6 | Block 8, same reduction |
| Rare | rare_last_stand | 最後の構え | 2 | Self | Block 24, next-turn draw -2 | Block 30, next-turn draw -2 |
| Rare | rare_pulse_check | 脈を確かめる | 1 | Self | Heal 6, draw 2 | Heal 8, draw 3 |
| Rare | skl_all_breathe | みんな黙らせる | 2 | All enemies | Weak 1 and Vulnerable 1 to all, Block 8 | Weak 2 and Vulnerable 1 to all, Block 10 |
| Rare | skl_perfect_order | 完璧な手順 | 2 | Self | Draw until hand has 7 cards; cards drawn this way cost 1 less this turn; Exhaust | Cost 1 |

### Skill constraints

- `skl_recycle`, `skl_curse_wrap`, and chosen discard require explicit card-selection UI and simulator policies.
- Cost reduction cannot reduce a card below 0 and expires at end of turn.
- Row debuffs apply only to living enemies in the selected row.
- Healing remains scarce because battle-end healing relics already reduce route attrition.

## Power cards

Power cards are played once, enter an active Power area, and do not enter the discard pile. All effects end when battle ends.

| Rarity | ID | Name | Cost | Base effect | Upgrade |
|---|---|---|---:|---|---|
| Common | pwr_first_motion | 最初の動作 | 1 | First Attack each turn deals +3 damage | +5 damage |
| Common | pwr_steady_breath | 一定の呼吸 | 1 | First Skill each turn grants +3 Block | +5 Block |
| Common | pwr_small_light | 小さな灯 | 1 | At turn start, if hand has 3 or fewer cards, draw 1 | Threshold 4 or fewer |
| Common | pwr_watch_back | 背後を見る | 1 | Backline-target attacks deal +3 damage | +5 damage |
| Common | pwr_afterimage | 残像 | 1 | After playing three cards in a turn, gain Block 6 once that turn | Block 9 |
| Uncommon | pwr_record_wound | 傷を記録する | 1 | The first Vulnerable applied each turn gains +1 duration | First two applications gain +1 |
| Uncommon | pwr_defensive_rhythm | 防御のリズム | 2 | Every second Skill played in a turn draws 1, once per turn | Triggers every second Skill without once-per-turn cap |
| Uncommon | pwr_chain_action | 連続動作 | 2 | Every fourth card played in a turn draws 1 | Every third card |
| Uncommon | pwr_shared_fear | 共有された恐怖 | 2 | When an enemy dies, apply Weak 1 to all remaining enemies | Weak 2 |
| Uncommon | pwr_hold_breath | 息を残す | 1 | Carry up to 1 unused Energy into the next turn | Carry up to 2 |
| Uncommon | pwr_counter_memory | 反射的な記憶 | 2 | First unblocked attack damage each turn gives Block 6 after damage resolves | Block 9 |
| Rare | pwr_waking | 覚醒 | 3 | Base Energy +1 for the rest of battle | Cost 2 |
| Rare | pwr_daydream | 白昼夢 | 2 | Draw +1 at each turn start | Also draw 1 immediately |
| Rare | pwr_survival_instinct | 生存本能 | 2 | Once per battle, dropping to 50% HP or lower grants Block 15 and draws 2 | Block 22 and draws 2 |
| Rare | pwr_repeating_night | 繰り返す夜 | 3 | First 1-cost Attack or Skill each turn is played twice; copied play does not retrigger Power counters | Cost 2 |

### Power lifecycle and stacking

- Active Powers are stored in `battle.active_powers`, including card ID, upgrade state, counters, and once-per-turn flags.
- Playing the same Power twice stacks numeric effects unless the card says `unique`.
- `pwr_waking`, `pwr_daydream`, `pwr_hold_breath`, and `pwr_repeating_night` are unique. A duplicate cannot be played while active; reward generation should avoid offering duplicates already owned where practical.
- Copied card plays do not increment `played_this_turn` or Power cadence counters. They still deal damage and apply card effects.
- Power activation itself counts as a card played, but does not count as an Attack or Skill.
- Start-turn order: reset per-turn Power flags, restore base Energy plus carried Energy, draw normal hand, resolve Power start-turn draws, then update intent display.
- End-turn order: resolve hand effects, discard hand, resolve Power end-turn effects, clear temporary cost/damage modifiers, then execute enemies.
- Save data must preserve active Powers and counters during battle. Migration defaults missing `active_powers` to an empty array.

## Balance gates

1. Run the normal, route-targeted, encounter-template, and final-boss reports with 2 / 3 / 4 / 5 base Energy snapshots.
2. Reject any card or Power combination that creates deterministic infinite draw or Energy.
3. Track card offer rate, pick rate, play rate, upgrade rate, and win-rate delta by card ID.
4. Compare one-enemy and five-enemy damage efficiency for every row/all-enemy Attack.
5. Compare runs with zero Powers, one Power, and three or more Powers. Powers should improve consistency without making the opening turns noninteractive.
6. Revisit healing only after Day 5-7 route attrition is rerun with the full relic pool.

## Implementation order

1. Add Power lifecycle, save/reload support, and trigger tests with five Common Powers.
2. Add the seven new Attacks and ten new Skills that only use existing or narrowly extended effects.
3. Add selected-card operations and simulator choice rules for discard, recycle, and Curse exhaust.
4. Add the remaining ten Powers.
5. Run 100-seed screening, adjust outliers, then run the 1000-seed release candidate report after names and relic performance stabilize.
