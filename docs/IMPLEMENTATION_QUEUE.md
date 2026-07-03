# IMPLEMENTATION_QUEUE

別PCの ChatGPT で詰めた仕様を、この repo の Codex 実装作業へ渡すためのキュー。

この文書は作業指示の入口として使う。正規仕様は `README.md`, `docs/GAME_SPEC.md`, `docs/DATA_SCHEMA.md`, および `data/*.json` を優先する。

## 運用ルール

- ChatGPT 側では、下の「記入テンプレ」を埋める。
- Codex 側では、`status: ready` かつ `priority: high` から小さく実装する。
- 未確定の案は `status: draft` のままにし、実装しない。
- 数値が未確定なら `status: draft` にするか、変更後に `tentative` と明記する。
- 1項目はなるべく 1 ID / 1 ファイルに分ける。
- 実装後は `status: done` にして、検証結果と日付を追記する。
- Excel workbook と併用する場合は、workbook の行をこの文書へ要約してから Codex に渡す。

## 状態ラベル

- `draft`: 仕様検討中。実装しない。
- `ready`: 実装してよい。
- `blocked`: 情報不足、または先に別作業が必要。
- `done`: 実装済み。
- `deferred`: 後回し。

## 優先度

- `high`: 次の 1-2 回の実装で触る。
- `medium`: high の後に触る。
- `low`: 今はメモだけ残す。

## 記入テンプレ

```md
### QUEUE-000: タイトル

- status: draft
- priority: medium
- source: ChatGPT / workbook / playtest / Codex
- target_files:
  - `data/example.json`
- target_ids:
  - `example_id`
- current:
  - 現在の仕様や値。
- change:
  - 変更後の仕様や値。
- reason:
  - なぜ変えるか。
- test:
  - 何を確認すればよいか。
- notes:
  - 未確定点、代替案、実装しないこと。
```

## Enemies 専用テンプレ

`data/enemies.json` を埋めるときは、通常の記入テンプレではなくこの形式を使う。

ChatGPT 側では、まず「実装指示」ではなく「仕様整理」として埋める。Codex 側で実装してよい項目だけ `status: ready` にする。

```md
### ENEMY-<id>: <名前>

- status: draft
- priority: medium
- source: workbook `03_Enemies` / ChatGPT / playtest
- target_files:
  - `data/enemies.json`
- target_ids:
  - `<id>`
- current_snapshot:
  - tier: common / elite
  - max_hp: 現在値
  - pattern: `a_x -> a_y -> a_z`
  - actions:
    - `a_x`: intent / damage / block / status / card_add
- desired_role:
  - 例: 基準敵 / 低HPデバフ敵 / 防御敵 / 呪い付与敵 / 反射入門敵 / エリート火力チェック
- keep_or_change:
  - 採否: 維持 / 要調整 / 削除候補
  - 理由:
- tuning:
  - max_hp: 維持 / 変更後の値 / tentative
  - pattern: 維持 / 変更後の順序
  - action_changes:
    - `action_id`: 変更前 -> 変更後
- intended_pressure:
  - player_damage_per_cycle: 目安
  - status_pressure: weak / vulnerable / sedate / curse / reflect / none
  - target_battle_turns: 目安
- implementation_notes:
  - JSON だけで可能 / ランタイム変更が必要 / UI説明が必要
- test:
  - common 戦で強すぎないか
  - elite 戦で報酬に見合う危険度か
  - `simulate_run.gd` で平均ターンとHP推移を見る
- notes:
  - 未確定点。実装しないこと。
```

### Enemies 記入ルール

- `desired_role` は必ず 1 つ書く。
- `max_hp` だけの変更にしない。最低でも「なぜその敵が必要か」を書く。
- `action_changes` は action_id 単位で書く。
- `target_battle_turns` は common なら 3-6、elite なら 6-10 を初期目安にする。
- 削除候補でも、まずは `status: draft` にする。ID削除はセーブや抽選への影響がある。

## Bosses 専用テンプレ

`data/bosses.json` を埋めるときは、通常の記入テンプレではなくこの形式を使う。

ボスは HP 調整だけでなく、記憶選択、特殊ギミック、ルート到達感に影響する。ChatGPT 側では「このボスが何を試す戦闘か」を必ず書く。

```md
### BOSS-<id>: <名前>

- status: draft
- priority: medium
- source: workbook `04_Bosses` / ChatGPT / playtest
- target_files:
  - `data/bosses.json`
- target_ids:
  - `<id>`
- current_snapshot:
  - boss_day_pool: 2 / 4 / 6 / final
  - max_hp: 現在値
  - pattern_or_phases:
    - `action_id -> action_id -> ...`
  - specials:
    - `pursuit_on_many_cards` / `task_deadline` / `corridor_loop` / `card_locking` / `reflect_charge` / none
  - victory_memory_choice:
    - touch: flag / card / ST / curse
    - seal: ST / upgrade
    - write: relic / ST
- desired_role:
  - 例: Day2 基準ボス / デバフ理解ボス / 火力チェック / 防御チェック / 記憶カード誘導 / Final ルート別総合試験
- keep_or_change:
  - 採否: 維持 / 要調整 / 削除候補
  - 理由:
- tuning:
  - max_hp: 維持 / 変更後の値 / tentative
  - pattern_or_phase_changes:
    - 変更前 -> 変更後
  - action_changes:
    - `action_id`: 変更前 -> 変更後
  - special_changes:
    - special_id: 維持 / 変更後 / 削除 / 追加
- memory_choice_impact:
  - touch_reward: 維持 / 変更案
  - seal_reward: 維持 / 変更案
  - write_reward: 維持 / 変更案
  - route_pressure: ST / Distortion / MP への影響
- intended_pressure:
  - target_battle_turns: 目安
  - main_threat: damage / debuff / curse / lock / reflect / deadline
  - expected_counterplay: block / burst / cleanse / deck control / memory cards
- implementation_notes:
  - JSON だけで可能 / ランタイム変更が必要 / UI説明が必要
- test:
  - 該当 Day の到達時に強すぎないか
  - ギミックがログと intent で理解できるか
  - 記憶選択後の報酬が次の Day に効いているか
  - `spec_regression.gd` と `simulate_run.gd`
- notes:
  - 未確定点。実装しないこと。
```

### Bosses 記入ルール

- `desired_role`, `main_threat`, `expected_counterplay` は必ず書く。
- Final ボスは route ごとに別項目として書く。
- `special_changes` は、既存ランタイムで処理済みの special を優先する。
- 新しい special を提案する場合は `status: draft` にし、ランタイム変更が必要と書く。
- `victory_memory_choice` は Relics / MemoryChoices と絡むため、未確定なら維持にする。

## 現在のキュー

### QUEUE-001: Enemies の採否と役割を埋める

- status: ready
- priority: high
- source: workbook `03_Enemies`
- target_files:
  - `data/enemies.json`
- target_ids:
  - all enemies
- current:
  - workbook 側の `採否`, `優先度`, `HP調整案`, `行動調整メモ` が未記入。
  - repo 側には 13 体の敵データが存在する。
- change:
  - 各敵に、役割、採否、優先度、HP/行動調整案を付ける。
  - 上の「Enemies 専用テンプレ」を使って、敵 ID ごとの項目を追記する。
  - まずは JSON 変更ではなく、workbook またはこの queue への仕様整理を優先する。
- reason:
  - カード調整後の戦闘ターン数や難度は、敵の HP と行動に強く依存する。
- test:
  - 仕様整理後に `scripts/dev/simulate_run.gd` を複数 seed で回し、平均戦闘ターンと敗北率を見る。
- notes:
  - 実装対象として確定するまでは `data/enemies.json` を直接変えない。

### QUEUE-002: Bosses の採否とギミック役割を埋める

- status: ready
- priority: high
- source: workbook `04_Bosses`
- target_files:
  - `data/bosses.json`
- target_ids:
  - all bosses
- current:
  - workbook 側の `採否`, `優先度`, `HP/行動調整案`, `メモ` が未記入。
  - repo 側には Day ボスと Final ボスの合計 9 体が存在する。
- change:
  - 各ボスについて、役割、想定ターン数、危険行動、記憶選択との関係を整理する。
  - 上の「Bosses 専用テンプレ」を使って、ボス ID ごとの項目を追記する。
  - `pursuit`, `reflect`, `card_locking` などの特殊処理を、ボスごとに説明できる状態にする。
- reason:
  - ボス戦はルート分岐と記憶カード獲得に直結するため、通常敵より先に仕様を固めたい。
- test:
  - Day2 / Day4 / Day6 / Day7 のボス到達時に、ギミックがログと UI で理解できるか確認する。
- notes:
  - HP 数値だけを先に動かすより、ギミックの役割説明を先に固める。

### QUEUE-003: Relics の既存 42 件だけを整理する

- status: ready
- priority: medium
- source: workbook `05_Relics`
- target_files:
  - `data/relics.json`
- target_ids:
  - existing relic ids only
- current:
  - workbook は 48 件、repo は 42 件。
  - workbook にだけ存在する `rel_bandage`, `rel_door_chain`, `rel_keyring`, `rel_mirror_tape`, `rel_soft_shoes`, `rel_student_badge` は現行 repo にはない。
  - 2026-07-03 に、単体戦闘前提への置換と一部数値調整は反映済み。詳細は `DONE-2026-07-03: Relics 小反映` を参照。
- change:
  - 現行 repo に存在する 42 件だけを対象に、採否と高優先度の変更案を反映する。
  - workbook にだけある 6 件は追加しない。
- reason:
  - ID 追加は報酬プールやバランスへの影響が大きいため、まず既存範囲に限定する。
- test:
  - `spec_regression.gd` と `simulate_run.gd`。
  - ショップとエリート報酬で空候補が出ないこと。
- notes:
  - 全体/ランダム対象前提の効果は、単体戦闘前提に合わせて置換する。
  - 未使用 passive の `question_no_enemy` / `question_bonus_positive_choices` は、仕様を詰めるまで実装しない。
  - `boss6_shadow_tablet` の削除候補は、ボス報酬プール全体を見てから判断する。

### QUEUE-004: MemoryChoices の数値をテスト後に再調整する

- status: draft
- priority: medium
- source: workbook `07_MemoryChoices`
- target_files:
  - `data/memory_choices.json`
- target_ids:
  - `seal`
  - `touch`
  - `write`
- current:
  - 現行効果は `seal: ST -20, MP +5`, `touch: ST +45, MP +15, Touch +1, Distortion +1`, `write: ST +15, MP +10, Distortion +3`。
  - workbook では「数値はテストプレイ後に再調整」。
- change:
  - まだ実装しない。
  - Enemies/Bosses/Relics の調整後、到達 MP、ST、Distortion を見て再設計する。
- reason:
  - 戦闘・報酬経済の調整前に触ると、ルート条件の難度評価がぶれる。
- test:
  - TRUE / NORMAL / fiction の到達条件に対する実プレイの達成感を見る。
- notes:
  - 演出文は維持する方針。

### QUEUE-005: DayEvents / NightEvents の採否を埋める

- status: deferred
- priority: low
- source: workbook `10_DayEvents`, `11_NightEvents`
- target_files:
  - `data/events_day.json`
  - `data/events_night.json`
- target_ids:
  - all events
- current:
  - workbook 側の採否、優先度、変更案が未記入。
- change:
  - 戦闘と報酬の基準が固まった後、イベントのトレードオフを整理する。
- reason:
  - イベント報酬はカード/レリック/MP/ST の基準値に依存する。
- test:
  - 昼行動ごとの期待値が偏りすぎないこと。
- notes:
  - 文章演出の強化は別キューに分ける。

### QUEUE-006: Relics 残タスクを整理する

- status: draft
- priority: medium
- source: workbook `05_Relics`, Codex
- target_files:
  - `data/relics.json`
  - `scripts/core/run_director.gd`
- target_ids:
  - `elite_whisper_bell`
  - `shop_rotten_ring`
  - `shop_green_phial`
  - `shop_golden_watch`
  - `shop_small_compass`
  - `shop_void_pendant`
  - `boss6_shadow_tablet`
- current:
  - MP 獲得系レリックは workbook 上では「テスト後に再調整」扱い。
  - `shop_small_compass` の `question_no_enemy` と `shop_void_pendant` の `question_bonus_positive_choices` は現ランタイムでは未使用。
  - `boss6_shadow_tablet` は `boss3_moon_amulet` の上位互換に近いが、削除すると boss_day4 報酬プールが縮む。
- change:
  - GPT 側で、各レリックを「維持 / 数値調整 / 効果置換 / 削除候補」のどれにするか決める。
  - 未使用 passive を実装するか、別効果へ置き換えるか決める。
- reason:
  - 今日の Codex 作業では、安全な単体化と既存効果の小調整まで実装した。MP 経済と ? マス制御はゲーム全体の期待値に関わるため、仕様判断を先に置く。
- test:
  - MP 獲得量が TRUE / NORMAL / fiction 条件を壊していないか。
  - ショップ系レリックが強すぎないか。
  - boss_day4 / boss_day6 報酬プールで明確な外れ/上位互換が残っていないか。
- notes:
  - `shop_small_compass` と `shop_void_pendant` は、現状のままだと説明だけ存在して挙動がない。次回以降の実装前に必ず仕様を確定する。

## 反映済みログ

### DONE-2026-07-03: Cards + Statuses 小反映

- status: done
- source: workbook `01_Cards`, `08_Statuses`
- changed_files:
  - `data/cards.json`
  - `data/statuses.json`
  - `scripts/core/run_director.gd`
  - `scripts/main.gd`
- summary:
  - `atk_double_tap` を「ダブルストライク」に変更。
  - `skl_clear_mind` をアンコモン化し、全デバフ除去カードに変更。
  - 全体攻撃寄りだった `atk_scratch_all`, `rare_flash`, `mem_closed_door`, `mem_presence_behind`, `mem_alarm_echo` を単体戦闘向けに変更。
  - `status_remove` が `status: "debuff"` を扱えるようにした。
  - `pursuit` と `reflect` の説明を明文化。
  - `pursuit` は敵の次の攻撃に加算された後に消費される挙動へ変更。
- verification:
  - `jq empty data/cards.json data/statuses.json`
  - `/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/tozawa/Documents/cogame -s res://scripts/dev/spec_regression.gd`
  - `/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/tozawa/Documents/cogame -s res://scripts/dev/simulate_run.gd`
- result:
  - Spec regression checks: ok
  - Simulation finished
  - ending: `ed_hospital`
  - reload_ok: true

### DONE-2026-07-03: Relics 小反映

- status: done
- source: workbook `05_Relics`, Codex
- changed_files:
  - `data/relics.json`
  - `scripts/core/run_director.gd`
  - `scripts/dev/simulate_run.gd`
- summary:
  - `elite_hollow_eye_mask`: 敵単体に脆弱2Tへ変更。
  - `elite_eternal_hourglass`: ランダム敵表現を廃止し、敵単体へのターン開始ダメージに変更。
  - `shop_silver_bell`: カード削除1回無料から、ショップ削除費用半額へ変更。
  - `shop_mist_lantern`: 休憩回復量 +10% から +30% へ変更。
  - `shop_rusted_amulet`: 敵単体に弱体2Tへ変更。
  - `boss2_ward_clock`: 最初の被ダメージ軽減を -3 から -2 に調整し、説明を「戦闘中に最初」に合わせた。
  - `boss6_mad_ring`: 攻撃カード与ダメ +2 から +1 に調整。
  - `boss4_corridor_lantern`: ランダム敵表現を廃止し、敵単体へのターン開始ダメージに変更。
  - `boss6_cracked_handmirror`: 敵単体に脆弱2Tへ変更。
  - `turn_start_enemy_damage` と `shop_remove_cost_mul` をランタイムに追加。旧 `turn_start_random_enemy_damage` と `shop_remove_free` は互換として残した。
  - `simulate_run.gd` のレリックスコアリングに新 passive を追加。
- verification:
  - `jq empty data/relics.json data/cards.json data/statuses.json data/enemies.json data/bosses.json`
  - `/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/tozawa/Documents/cogame -s res://scripts/dev/spec_regression.gd`
  - `/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/tozawa/Documents/cogame -s res://scripts/dev/simulate_run.gd`
- result:
  - Spec regression checks: ok
  - Simulation finished
  - ending: `ed_hospital`
  - reload_ok: true
  - battles: 7
  - avg_battle_turns: 10.43
  - max_battle_turns: 31
- follow_up_for_gpt:
  - MP 獲得系レリックの数値を再調整するか決める。
  - 未使用 passive の `question_no_enemy` / `question_bonus_positive_choices` を実装するか、効果置換するか決める。
  - `boss6_shadow_tablet` を削除候補にする場合、boss_day4 報酬プールの代替を決める。

### DONE-2026-07-03: Dev verification tooling

- status: done
- source: Codex
- changed_files:
  - `scripts/dev/check.sh`
  - `scripts/dev/data_reference_check.gd`
  - `scripts/dev/simulate_run.gd`
- summary:
  - `scripts/dev/check.sh` を追加し、JSON構文、データ参照、仕様回帰、複数seedシミュレーションを一括実行できるようにした。
  - `scripts/dev/data_reference_check.gd` を追加し、カード、レリック、ボス、イベント、ステータスの参照切れを検出できるようにした。
  - `scripts/dev/simulate_run.gd` が `COGAME_SIM_SEED`, `COGAME_SIM_SLOT`, `COGAME_SIM_VERIFY_RELOAD` を読むようにした。
  - `simulate_run.gd` のサマリ出力を `key value` 形式に揃え、shell から集計しやすくした。
  - `simulate_run.gd` の seed 設定を run 開始前に移し、指定 seed の再現性を上げた。
- verification:
  - `scripts/dev/check.sh`
- result:
  - JSON syntax: ok
  - Data reference checks: ok
  - Spec regression checks: ok
  - Save reload simulation: ok
  - Multi-seed simulation: 5 seeds passed
  - aggregate: `runs=5 avg_steps=318.40 avg_battles=10.20 avg_battle_turns=4.69 max_battle_turns=20 avg_hp=58.40 avg_mp=110.60 avg_st=43.00`
- known_warnings:
  - none
- follow_up_for_gpt:
  - 2026-07-03 に既存レリックへ置換して解消済み。詳細は `DONE-2026-07-03: Boss write relic references` を参照。

### DONE-2026-07-03: Boss write relic references

- status: done
- source: Codex
- changed_files:
  - `data/bosses.json`
  - `scripts/dev/data_reference_check.gd`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - ボス勝利後の `write` 報酬が存在しない `rel_*` レリックを参照していた6件を、既存の boss レリックへ置換した。
  - `boss1_alley_shadow`: `rel_soft_shoes` -> `boss3_scarlet_ring`
  - `boss2_night_nurse`: `rel_bandage` -> `boss2_white_sheet`
  - `boss3_sand_classroom`: `rel_student_badge` -> `boss4_attendance_pin`
  - `boss4_endless_corridor`: `rel_door_chain` -> `boss4_corridor_lantern`
  - `boss5_keyring_shadow`: `rel_keyring` -> `boss6_void_watch`
  - `boss6_mirror_room`: `rel_mirror_tape` -> `boss6_cracked_handmirror`
  - `data_reference_check.gd` の `allowed_missing_relics` を空にし、今後の missing relic 参照は失敗扱いにした。
- verification:
  - `scripts/dev/check.sh`
- result:
  - Data reference checks: ok without warnings

### DONE-2026-07-03: SaveManager 保存警告対策

- status: done
- source: Codex
- changed_files:
  - `scripts/core/save_manager.gd`
  - `scripts/dev/spec_regression.gd`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - 保存時の一時ファイル名を `slot_N.json.tmp` 固定から、tick と instance id を含む一意名へ変更した。
  - 旧形式と新形式の stale temp を保存前/削除時に掃除するようにした。
  - 一時ファイルの置換に失敗しても、直書きフォールバックが成功した場合は警告を出さないようにした。
  - 直書きフォールバックまで失敗した場合だけ、保存失敗として警告する。
  - SaveManager の連続保存回帰テストを追加し、最新 payload が残ることと temp が残らないことを確認するようにした。
- verification:
  - `scripts/dev/check.sh`
  - same-slot parallel simulation smoke:
    - seed 101 / slot 1
    - seed 202 / slot 1
- result:
  - All checks passed.
  - 並行 simulation で `WARNING` / `Failed` 行なし。
