# BATTLE_TURN_REPORT

Generated: 2026-07-04

Purpose: Enemies / Bosses の採否と調整案を決めるため、simulation で実際に出た敵別・ボス別の戦闘ターン数を記録する。

This report reflects the small enemy/boss outlier tuning committed on 2026-07-04.

## Commands

Full-run report:

```bash
scripts/dev/battle_turn_report.sh
```

Isolated benchmark:

```bash
scripts/dev/battle_benchmark.sh
```

Combined triage:

```bash
scripts/dev/battle_balance_summary.sh
```

## Full-Run Aggregate

Default seeds:

```text
101 202 303 404 505 606 707 808 909 1001
```

```tsv
kind	id	name	count	avg_turns	max_turns	avg_hp_after
boss	boss4_endless_corridor	終わらない廊下	6	11.33	16	39.67
boss	boss2_night_nurse	夜の看護師	4	10.75	11	40.25
boss	boss1_alley_shadow	路地の影	6	10.50	13	45.17
boss	boss3_sand_classroom	砂の教室	4	9.75	17	54.25
boss	boss5_keyring_shadow	鍵束の影	4	8.00	14	51.75
boss	boss6_mirror_room	鏡の部屋	6	7.17	13	36.00
common	enm_paper_doll	紙人形	9	2.89	4	61.33
common	enm_key_piece	鍵の欠片	8	2.62	4	64.62
common	enm_rollcall_mark	点呼の印	13	2.31	5	56.92
common	enm_fluorescent	蛍光灯	9	2.00	3	56.67
common	enm_whisper	ささやき	7	2.00	3	66.43
common	enm_small_shadow	小さな影	9	1.78	3	65.00
common	enm_mirror_shard	鏡の破片	8	1.75	3	64.00
common	enm_curtain_breath	カーテンの息	4	1.25	2	51.00
elite	elv_mirror_roomlet	小さな鏡の部屋	2	3.00	3	65.50
elite	elv_stair_echo	階段の残響	2	2.50	3	75.00
elite	elv_white_order	白い規則	1	2.00	2	61.00
```

## Isolated Benchmark Aggregate

Default seeds:

```text
101 202 303
```

This benchmark forces one enemy/boss ID at a time against the current simulation deck/AI. It is useful for coverage because every enemy and boss appears, but it does not include full-run deck growth, relic timing, route state, or HP attrition.

```tsv
kind	id	name	count	avg_turns	max_turns	avg_hp_after
boss	boss3_sand_classroom	砂の教室	3	14.00	15	28.00
boss	boss5_keyring_shadow	鍵束の影	3	13.67	15	14.00
boss	boss2_night_nurse	夜の看護師	3	13.00	14	30.00
boss	boss4_endless_corridor	終わらない廊下	3	11.00	12	70.00
boss	boss1_alley_shadow	路地の影	3	10.33	11	10.33
boss	boss6_mirror_room	鏡の部屋	3	8.00	8	70.00
common	enm_key_piece	鍵の欠片	3	3.33	4	67.33
common	enm_curtain_breath	カーテンの息	3	3.00	3	69.00
common	enm_paper_doll	紙人形	3	3.00	3	68.00
common	enm_small_shadow	小さな影	3	3.00	3	66.00
common	enm_fluorescent	蛍光灯	3	2.67	3	70.00
common	enm_mirror_shard	鏡の破片	3	2.67	3	68.00
common	enm_rollcall_mark	点呼の印	3	2.67	3	66.33
common	enm_whisper	ささやき	3	2.67	3	70.00
elite	elv_corridor_guard	廊下の番	3	8.00	8	34.33
elite	elv_keyring	鍵束	3	8.00	9	53.00
elite	elv_mirror_roomlet	小さな鏡の部屋	3	6.33	7	28.67
elite	elv_stair_echo	階段の残響	3	6.00	6	40.33
elite	elv_white_order	白い規則	3	5.67	6	40.33
final	boss7_normal_self	曖昧な自分	3	13.67	15	3.67
final	boss7_true_core	記憶の本体	3	10.00	11	0.00
final	boss7_fiction_world	理想の世界	3	9.33	10	0.00
```

## Balance Findings

Current threshold notes:

- full-run common target: 3-6 turns
- full-run elite target: 6-10 turns
- full-run boss target: 6-14 turns
- isolated common target: 3-6 turns
- isolated elite target: 6-10 turns
- isolated boss target: 7-14 turns
- isolated final target: 8-14 turns

```tsv
source	severity	kind	id	name	count	avg_turns	max_turns	note
full_run	warn	common	enm_paper_doll	紙人形	9	2.89	4	below target 3-6 turns
full_run	warn	common	enm_key_piece	鍵の欠片	8	2.62	4	below target 3-6 turns
full_run	warn	common	enm_rollcall_mark	点呼の印	13	2.31	5	below target 3-6 turns
full_run	warn	common	enm_fluorescent	蛍光灯	9	2.00	3	below target 3-6 turns
full_run	warn	common	enm_whisper	ささやき	7	2.00	3	below target 3-6 turns
full_run	warn	common	enm_small_shadow	小さな影	9	1.78	3	below target 3-6 turns
full_run	warn	common	enm_mirror_shard	鏡の破片	8	1.75	3	below target 3-6 turns
full_run	warn	common	enm_curtain_breath	カーテンの息	4	1.25	2	below target 3-6 turns
full_run	info	elite	elv_mirror_roomlet	小さな鏡の部屋	2	3.00	3	low sample count
full_run	warn	elite	elv_mirror_roomlet	小さな鏡の部屋	2	3.00	3	below target 6-10 turns
full_run	info	elite	elv_stair_echo	階段の残響	2	2.50	3	low sample count
full_run	warn	elite	elv_stair_echo	階段の残響	2	2.50	3	below target 6-10 turns
full_run	info	elite	elv_white_order	白い規則	1	2.00	2	low sample count
full_run	warn	elite	elv_white_order	白い規則	1	2.00	2	below target 6-10 turns
isolated	warn	common	enm_fluorescent	蛍光灯	3	2.67	3	below target 3-6 turns
isolated	warn	common	enm_mirror_shard	鏡の破片	3	2.67	3	below target 3-6 turns
isolated	warn	common	enm_rollcall_mark	点呼の印	3	2.67	3	below target 3-6 turns
isolated	warn	common	enm_whisper	ささやき	3	2.67	3	below target 3-6 turns
isolated	warn	elite	elv_white_order	白い規則	3	5.67	6	below target 6-10 turns
```

## Read Notes

- Bosses are now mostly inside the target bands. `boss5_keyring_shadow` no longer appears as a long-boss warning in this isolated run.
- `boss3_sand_classroom` is at the upper edge in isolated benchmark, but its full-run average is acceptable.
- Isolated common enemies are now mostly near 3 turns. Full-run common fights still compress below target because route/deck/relic growth makes later common fights faster.
- Full-run elite rows remain low sample count. Use isolated elite rows for per-ID comparison; use full-run elite rows only as route-frequency signal.
- `elv_white_order` remains the only isolated elite warning, but it is close to target at 5.67 turns.
- Final bosses are covered only by isolated benchmark here. `avg_hp_after` at 0.00 means the benchmark ended with the player at 0 HP in those samples and should be interpreted as high risk, not just turn length.

## GPT Fill Targets

- Decide whether full-run common target should remain 3-6 turns, or whether late common fights are allowed to resolve faster after deck/relic growth.
- Decide whether `elv_white_order` needs another small bump, or whether 5.67 isolated turns is close enough.
- Review `boss3_sand_classroom` only if Day4 boss length feels high in playtest; current data does not force an immediate change.
- Review final boss risk separately from this report, because isolated final benchmark lacks route-specific deck/relic state.
- Use this report together with `docs/IMPLEMENTATION_QUEUE.md` `QUEUE-001A` / `QUEUE-002A`.

## Final Route-State Observation

Command:

```bash
scripts/dev/final_route_report.sh
```

This report skips the loop1 tutorial route and runs loop2-style simulations with the current simulation AI. It records the state at Final entry, then lets the run finish.

Default seeds:

```text
101 202 303 404 505 606 707 808 909 1001
```

```tsv
seed	day	loop	route_id	boss_id	label	hp	max_hp	mp	st	touch	distortion	deck_size	relic_count	ending_id
101	7	2	normal	boss7_normal_self	曖昧な自分	60	70	98	38	2	0	20	3	ed_normal_clear
202	7	2	normal	boss7_normal_self	曖昧な自分	66	70	160	48	2	2	27	5	ed_normal_clear
303	7	2	normal	boss7_normal_self	曖昧な自分	70	70	102	50	2	1	22	3	ed_normal_clear
404	7	2	normal	boss7_normal_self	曖昧な自分	70	70	155	20	2	2	30	5	ed_normal_clear
505	7	2	normal	boss7_normal_self	曖昧な自分	70	70	127	56	2	0	30	3	ed_normal_clear
606	7	2	normal	boss7_normal_self	曖昧な自分	80	80	157	62	2	3	31	5	ed_normal_clear
707	7	2	normal	boss7_normal_self	曖昧な自分	60	70	171	0	2	2	31	5	ed_normal_clear
808	7	2	normal	boss7_normal_self	曖昧な自分	37	70	119	73	2	1	31	2	ed_normal_clear
909	7	2	normal	boss7_normal_self	曖昧な自分	70	70	171	43	2	2	28	5	ed_normal_clear
1001	7	2	normal	boss7_normal_self	曖昧な自分	57	70	145	50	2	2	29	5	ed_normal_clear
```

```tsv
route_id	boss_id	count	avg_hp	avg_mp	avg_st	avg_touch	avg_distortion	avg_deck_size	avg_relic_count	wins	losses_or_instant
normal	boss7_normal_self	10	64.00	140.50	44.00	2.00	1.50	27.90	4.10	10	0
```

Final route read notes:

- Current simulation AI reaches only NORMAL route in this 10-seed sample.
- TRUE is blocked mainly by route conditions, not final combat data. The AI reaches Touch 2 and high MP, but does not satisfy the TRUE route condition set in this sample.
- FICTION is not represented because distortion stays low on these runs.
- NORMAL final appears safe for this AI sample: 10/10 clear, avg Final-entry HP 64.00, avg relic count 4.10.
- TRUE/FICTION final boss tuning still needs route-specific setup or AI changes that intentionally target those routes.
