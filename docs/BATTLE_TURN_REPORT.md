# BATTLE_TURN_REPORT

Generated: 2026-07-03

Purpose: Enemies / Bosses の採否と調整案を決めるため、simulation で実際に出た敵別・ボス別の戦闘ターン数を記録する。

## Command

```bash
scripts/dev/battle_turn_report.sh
```

Default seeds:

```text
101 202 303 404 505 606 707 808 909 1001
```

## Aggregate

```tsv
kind	id	name	count	avg_turns	max_turns	avg_hp_after
boss	boss2_night_nurse	夜の看護師	4	15.25	19	24.75
boss	boss1_alley_shadow	路地の影	6	9.50	12	32.17
boss	boss4_endless_corridor	終わらない廊下	6	8.83	12	38.33
boss	boss5_keyring_shadow	鍵束の影	3	7.00	7	66.00
boss	boss6_mirror_room	鏡の部屋	7	6.86	9	40.43
boss	boss3_sand_classroom	砂の教室	4	6.50	8	60.00
common	enm_small_shadow	小さな影	6	2.17	3	61.67
common	enm_rollcall_mark	点呼の印	7	2.14	3	62.86
common	enm_paper_doll	紙人形	11	2.09	3	51.00
common	enm_mirror_shard	鏡の破片	6	2.00	3	54.67
common	enm_whisper	ささやき	7	1.86	4	63.86
common	enm_key_piece	鍵の欠片	9	1.67	3	69.78
common	enm_fluorescent	蛍光灯	7	1.57	2	69.00
common	enm_curtain_breath	カーテンの息	5	1.40	2	69.40
elite	elv_corridor_guard	廊下の番	1	3.00	3	51.00
elite	elv_keyring	鍵束	1	2.00	2	80.00
elite	elv_stair_echo	階段の残響	1	2.00	2	73.00
elite	elv_white_order	白い規則	3	2.00	2	76.67
```

## Read Notes

- Common enemies are currently short. The queue target says common 3-6 turns, but this simulation set mostly lands around 1.4-2.2 turns.
- Elite samples are too few and too short in this 10 seed set. The queue target says elite 6-10 turns, but observed elite battles are 2-3 turns.
- `boss2_night_nurse` is the longest Day2 boss by a clear margin: avg 15.25 / max 19 / avg HP after 24.75.
- `boss1_alley_shadow` is also above a likely Day2 baseline: avg 9.50 / max 12.
- Day4/Day6 bosses are closer to the initial target range, except `boss4_endless_corridor` has some long runs.
- `boss3_sand_classroom`, `boss5_keyring_shadow`, and `boss6_mirror_room` cluster around 6.5-7 turns in this report.

## GPT Fill Targets

- Decide whether common target turns should stay at 3-6, or be lowered to match the faster simulation style.
- Decide whether elite encounters should be made substantially sturdier, or whether elite node frequency/reward should be tuned instead.
- Review `boss2_night_nurse` first if Day2 boss length feels too high.
- Review `boss1_alley_shadow` after `boss2_night_nurse`; it may be acceptable if Day2 should have one long boss and one medium boss.
- Use this report together with `docs/IMPLEMENTATION_QUEUE.md` `QUEUE-001A` / `QUEUE-002A`.

## Isolated Battle Benchmark

Command:

```bash
scripts/dev/battle_benchmark.sh
```

Default seeds:

```text
101 202 303
```

This benchmark forces one enemy/boss ID at a time against the current simulation deck/AI. It is useful for coverage because every enemy and boss appears, but it does not include full-run deck growth, relic timing, route state, or HP attrition.

```tsv
kind	id	name	count	avg_turns	max_turns	avg_hp_after
boss	boss5_keyring_shadow	鍵束の影	3	18.00	22	70.00
boss	boss2_night_nurse	夜の看護師	3	15.67	16	47.00
boss	boss3_sand_classroom	砂の教室	3	14.00	15	34.67
boss	boss1_alley_shadow	路地の影	3	10.33	11	20.00
boss	boss4_endless_corridor	終わらない廊下	3	9.67	10	70.00
boss	boss6_mirror_room	鏡の部屋	3	8.00	8	70.00
common	enm_curtain_breath	カーテンの息	3	3.00	4	67.00
common	enm_paper_doll	紙人形	3	3.00	3	64.33
common	enm_rollcall_mark	点呼の印	3	3.00	4	61.33
common	enm_fluorescent	蛍光灯	3	2.33	3	70.00
common	enm_small_shadow	小さな影	3	2.33	3	68.67
common	enm_key_piece	鍵の欠片	3	2.00	2	68.67
common	enm_mirror_shard	鏡の破片	3	2.00	2	70.00
common	enm_whisper	ささやき	3	2.00	2	70.00
elite	elv_corridor_guard	廊下の番	3	8.00	8	37.67
elite	elv_keyring	鍵束	3	8.00	9	44.67
elite	elv_mirror_roomlet	小さな鏡の部屋	3	6.33	7	26.00
elite	elv_stair_echo	階段の残響	3	6.00	6	38.00
elite	elv_white_order	白い規則	3	4.67	5	42.33
final	boss7_normal_self	曖昧な自分	3	13.00	13	5.33
final	boss7_true_core	記憶の本体	3	9.67	10	0.00
final	boss7_fiction_world	理想の世界	3	9.33	10	0.00
```

Benchmark read notes:

- Isolated common enemies land closer to 2-3 turns than the full-run report. `enm_curtain_breath`, `enm_paper_doll`, and `enm_rollcall_mark` are the longest common group.
- Isolated elites mostly hit the 6-8 turn range. `elv_white_order` is the short outlier at 4.67 turns.
- Isolated boss pressure is not the same as full-run pressure. `boss5_keyring_shadow` becomes very long in isolation, while it was moderate in the full-run sample.
- Final bosses are beatable/near-lethal for the current simulation AI in isolation; `avg_hp_after` at 0.00 means the benchmark ended with the player at 0 HP in those samples and should be interpreted as high risk, not just turn length.

## Balance Summary Tool

Command:

```bash
scripts/dev/battle_balance_summary.sh
```

This command runs both the full-run battle report and isolated benchmark, then prints aggregate TSV plus a `Balance Findings` section.

Current threshold notes:

- full-run common target: 3-6 turns
- full-run elite target: 6-10 turns
- full-run boss target: 6-14 turns
- isolated common target: 3-6 turns
- isolated elite target: 6-10 turns
- isolated boss target: 7-14 turns
- isolated final target: 8-14 turns

Use the findings as triage, not as final balance truth. Full-run results reflect route/deck/relic state but may miss IDs; isolated results cover every ID but do not include deck growth or HP attrition.

Latest tendency from the summary:

- Common enemies are repeatedly flagged as below the 3-6 turn target.
- Full-run elite rows are usually low sample count; isolated elite rows are more reliable for per-ID comparison.
- `elv_white_order` is the main short elite outlier.
- `boss2_night_nurse` and `boss5_keyring_shadow` are frequent long-boss candidates, especially in isolated benchmark.
