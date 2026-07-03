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
