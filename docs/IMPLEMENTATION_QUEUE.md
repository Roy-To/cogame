# IMPLEMENTATION_QUEUE

別PCの ChatGPT で詰めた仕様を、この repo の Codex 実装作業へ渡すためのキュー。

この文書は作業指示の入口として使う。正規仕様は `README.md`, `docs/GAME_SPEC.md`, `docs/DATA_SCHEMA.md`, および `data/*.json` を優先する。

2026-12-13 の [開発レビューと次の候補](DEVELOPMENT_REVIEW_2026-12-13.md) に、再現した問題と完了条件を整理した。候補は仕様決定前の案を含む。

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
    - touch: flag / card / 逆流値 / curse
    - seal: 逆流値 / upgrade
    - write: relic / 逆流値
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
  - route_pressure: 逆流値 / Distortion / MP への影響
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

### QUEUE-001A: Enemies 現状スナップショット

- status: ready
- priority: high
- source: Codex data snapshot from `data/enemies.json`
- target_files:
  - `docs/IMPLEMENTATION_QUEUE.md`
- target_ids:
  - all enemies
- purpose:
  - GPT が `03_Enemies` の採否・役割・調整案を埋めるための現状整理。
  - JSON 変更はまだ行わず、まず `desired_role`, `keep_or_change`, `tuning`, `intended_pressure` を埋める。
- reference:
  - `docs/BATTLE_TURN_REPORT.md`
- enemies:
  - `enm_small_shadow` / 小さな影: common, HP 40, pattern `a_swipe -> a_swipe -> a_glare`, pressure: 6 damage / weak 1
  - `enm_whisper` / ささやき: common, HP 40, pattern `a_sink -> a_prick -> a_prick`, pressure: vulnerable 1 / 5 damage
  - `enm_paper_doll` / 紙人形: common, HP 40, pattern `a_fold -> a_poke -> a_poke`, pressure: block 8 / 7 damage
  - `enm_fluorescent` / 蛍光灯: common, HP 42, pattern `a_flicker -> a_buzz`, pressure: 4 damage + `curse_noise` / weak 1
  - `enm_key_piece` / 鍵の欠片: common, HP 42, pattern `a_ping -> a_shine -> a_ping`, pressure: 4 damage / block 6
  - `enm_mirror_shard` / 鏡の破片: common, HP 42, pattern `a_charge -> a_cut -> a_cut`, pressure: reflect 2 / 8 damage
  - `enm_curtain_breath` / カーテンの息: common, HP 40, pattern `a_brush -> a_wrap -> a_press`, pressure: 7 damage / block 7 / vulnerable 1
  - `enm_rollcall_mark` / 点呼の印: common, HP 44, pattern `a_tap -> a_mark -> a_hide`, pressure: 5x2 damage / weak 1 / block 8
  - `elv_corridor_guard` / 廊下の番: elite, HP 90, pattern `a_hit -> a_plate -> a_shove`, pressure: 12 damage / block 14 / 9 damage + weak 1
  - `elv_white_order` / 白い規則: elite, HP 100, pattern `a_check -> a_inject -> a_pulse`, pressure: vulnerable 2 / 10 damage + sedate 1 / 7x2 damage
  - `elv_keyring` / 鍵束: elite, HP 96, pattern `a_rattle -> a_jam -> a_lock`, pressure: weak 2 / 14 damage / special lock
  - `elv_mirror_roomlet` / 小さな鏡の部屋: elite, HP 92, pattern `a_peek -> a_crack -> a_release`, pressure: weak 1 / 13 damage + `curse_grit` / special release
  - `elv_stair_echo` / 階段の残響: elite, HP 88, pattern `a_drop -> a_wait -> a_ring -> a_punish`, pressure: 12 damage / block 14 / sedate 1 / 16 damage + vulnerable 1
- next_for_gpt:
  - 各 enemy に `desired_role` を 1 つ付ける。
  - common は target 3-6 turns、elite は target 6-10 turns を目安にする。
  - 採否・調整案が確定した enemy だけ、別項目として `status: ready` にする。

### QUEUE-002A: Bosses 現状スナップショット

- status: ready
- priority: high
- source: Codex data snapshot from `data/bosses.json`
- target_files:
  - `docs/IMPLEMENTATION_QUEUE.md`
- target_ids:
  - all bosses
- purpose:
  - GPT が `04_Bosses` の採否・ギミック役割・調整案を埋めるための現状整理。
  - JSON 変更はまだ行わず、まず `desired_role`, `main_threat`, `expected_counterplay`, `memory_choice_impact` を埋める。
- reference:
  - `docs/BATTLE_TURN_REPORT.md`
- bosses:
  - `boss1_alley_shadow` / 路地の影: Day2, HP 140, pattern `small_hit -> barrier -> combo -> big_hit`, specials: `pursuit_on_many_cards`, pressure: pursuit / weak / multi-hit
  - `boss2_night_nurse` / 夜の看護師: Day2, HP 150, pattern `inject -> drip -> check -> pulse -> white_lamp`, specials: none, pressure: sedate / heal+block / weak+vulnerable / curse
  - `boss3_sand_classroom` / 砂の教室: Day4, HP 175, pattern `attack -> defend -> debuff -> double`, specials: `task_deadline`, pressure: deadline punish / weak / vulnerable
  - `boss4_endless_corridor` / 終わらない廊下: Day4, HP 195, pattern `hit -> guard -> big`, specials: `corridor_loop`, pressure: weak / block / heavy hit
  - `boss5_keyring_shadow` / 鍵束の影: Day6, HP 170, pattern `probe -> creak -> keysound -> lockdown`, specials: `card_locking`, pressure: weak / vulnerable / card lock / block
  - `boss6_mirror_room` / 鏡の部屋: Day6, HP 230, pattern `peek -> crack -> release -> still -> close_voice`, specials: `reflect_charge`, pressure: weak / curse / reflect release / vulnerable
  - `boss7_true_core` / 記憶の本体: Final TRUE, HP 250, phases: 3, specials: none, pressure: escalating damage / vulnerable / weak / fury
  - `boss7_normal_self` / 曖昧な自分: Final NORMAL, HP 170, pattern `slash -> guard -> burst -> focus`, specials: `mirror_self`, pressure: block / multi-hit / fury
  - `boss7_fiction_world` / 理想の世界: Final FICTION, HP 270, phases: 2, specials: none, pressure: weak / fury / vulnerable / reflect
- victory_memory_choice_snapshot:
  - Day bosses share `touch: flag + memory card + 逆流値 +45 + curse`, `seal: 逆流値 -20 + upgrade 1`, `write: boss relic + 逆流値 +15`.
  - Final bosses do not define `victory_memory_choice`.
- next_for_gpt:
  - 各 boss に `desired_role`, `main_threat`, `expected_counterplay` を必ず付ける。
  - Final boss は route ごとの役割として見る。
  - 新 special を足す案は `status: draft` のままにする。

### GPT Fill Targets 回答: Enemies / Bosses 方針

- status: ready
- priority: high
- source: ChatGPT + `docs/BATTLE_TURN_REPORT.md`
- target_files:
  - `docs/IMPLEMENTATION_QUEUE.md`
- decision:
  - full-run common は常時 3-6 turns を厳守しない。
  - isolated common は 3-6 turns、full-run common はデッキ/レリック成長後なら 2-4 turns 程度まで短縮を許容する。
  - 理由: 後半の通常敵まで毎回長いとテンポが重くなる。通常敵は「役割を見せる」「HPを削る」「状態異常を試す」戦闘であり、後半は処理速度が上がってよい。
  - `elv_white_order` は追加 bump しない。5.67 turns は目標下限に近く、sedate + vulnerable + multi-hit の役割が既に強い。
  - `boss3_sand_classroom` は維持。isolated では上限寄りだが、full-run では許容範囲。プレイテストで Day4 が長い場合のみ再検討。
  - Final boss は draft 扱いで別レビューする。isolated final はルート別デッキ/レリック/HP到達状況を反映しないため、現時点でHPや火力を確定変更しない。

---

### QUEUE-001B: Enemies 役割・採否・調整方針

#### ENEMY-enm_small_shadow: 小さな影

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_small_shadow`
- current_snapshot:
  - tier: common
  - max_hp: 40
  - pattern: `a_swipe -> a_swipe -> a_glare`
  - actions:
    - `a_swipe`: 6 damage
    - `a_glare`: weak 1
- desired_role:
  - Day1-2 基準敵。攻撃と弱体の基本を見せる。
- keep_or_change:
  - 採否: 維持
  - 理由: 最初に「攻撃を受ける / weakを受ける」を理解させる役として必要。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 12 damage / 3 actions
  - status_pressure: weak
  - target_battle_turns: isolated 3-4 / full-run 2-3
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - Day1 common で事故らないこと。
  - weak 表示が理解できること。
- notes:
  - full-run で短く終わってよい基準敵。

#### ENEMY-enm_whisper: ささやき

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_whisper`
- current_snapshot:
  - tier: common
  - max_hp: 40
  - pattern: `a_sink -> a_prick -> a_prick`
  - actions:
    - `a_sink`: vulnerable 1
    - `a_prick`: 5 damage
- desired_role:
  - vulnerable 入門敵。次ターン被ダメ増加を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: 低火力だが、vulnerable後の小攻撃で「受ける順番」を学ばせられる。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 10 damage / 3 actions
  - status_pressure: vulnerable
  - target_battle_turns: isolated 3-4 / full-run 2-3
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - vulnerableが理不尽に感じないこと。
  - 防御カードの価値が見えること。
- notes:
  - 後半では早く倒されてよい。

#### ENEMY-enm_paper_doll: 紙人形

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_paper_doll`
- current_snapshot:
  - tier: common
  - max_hp: 40
  - pattern: `a_fold -> a_poke -> a_poke`
  - actions:
    - `a_fold`: block 8
    - `a_poke`: 7 damage
- desired_role:
  - 防御敵。Blockを張る敵を早めに殴る判断を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: 通常敵の中で「火力を出すターン」を要求できる。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 14 damage / 3 actions
  - status_pressure: none
  - target_battle_turns: isolated 3-4 / full-run 2-4
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - Blockで長引きすぎないこと。
  - 攻撃札追加後に処理速度が上がること。
- notes:
  - HPではなくBlockで硬さを出す役。

#### ENEMY-enm_fluorescent: 蛍光灯

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_fluorescent`
- current_snapshot:
  - tier: common
  - max_hp: 42
  - pattern: `a_flicker -> a_buzz`
  - actions:
    - `a_flicker`: 4 damage + `curse_noise`
    - `a_buzz`: weak 1
- desired_role:
  - 呪い入門敵。低火力だがデッキ汚染を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: HPや火力ではなく、戦闘後の不快感とデッキ管理を担当する。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 4 damage / 2 actions
  - status_pressure: curse / weak
  - target_battle_turns: isolated 3 / full-run 2-3
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - `curse_noise` が増えすぎないこと。
  - 呪い付与前に倒す選択が成立すること。
- notes:
  - 火力を上げない。役割はHP削りではなくデッキ圧。

#### ENEMY-enm_key_piece: 鍵の欠片

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_key_piece`
- current_snapshot:
  - tier: common
  - max_hp: 42
  - pattern: `a_ping -> a_shine -> a_ping`
  - actions:
    - `a_ping`: 4 damage
    - `a_shine`: block 6
- desired_role:
  - 軽量テンポ敵。低火力・小Blockで安全な通常戦を作る。
- keep_or_change:
  - 採否: 維持
  - 理由: 重い敵ばかりにしないための息抜き枠。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 8 damage / 3 actions
  - status_pressure: none
  - target_battle_turns: isolated 3-4 / full-run 2-3
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - 報酬戦として軽すぎても許容。
  - 後半のテンポを壊さないこと。
- notes:
  - これ以上HPを盛らない。

#### ENEMY-enm_mirror_shard: 鏡の破片

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_mirror_shard`
- current_snapshot:
  - tier: common
  - max_hp: 42
  - pattern: `a_charge -> a_cut -> a_cut`
  - actions:
    - `a_charge`: reflect 2
    - `a_cut`: 8 damage
- desired_role:
  - reflect 入門敵。攻撃連打への軽いブレーキ。
- keep_or_change:
  - 採否: 維持
  - 理由: 反射を通常敵で一度見せ、Day6 / Final の鏡系へ接続する。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 16 damage / 3 actions
  - status_pressure: reflect
  - target_battle_turns: isolated 3 / full-run 2-3
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - reflectが攻撃デッキを殺しすぎないこと。
  - intent上で反射が理解できること。
- notes:
  - 反射値は上げない。

#### ENEMY-enm_curtain_breath: カーテンの息

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_curtain_breath`
- current_snapshot:
  - tier: common
  - max_hp: 40
  - pattern: `a_brush -> a_wrap -> a_press`
  - actions:
    - `a_brush`: 7 damage
    - `a_wrap`: block 7
    - `a_press`: vulnerable 1
- desired_role:
  - 複合基準敵。攻撃・防御・vulnerableを一巡で見せる。
- keep_or_change:
  - 採否: 維持
  - 理由: 短く終わるが、通常敵の基本要素が揃っている。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 7 damage / 3 actions
  - status_pressure: vulnerable
  - target_battle_turns: isolated 3 / full-run 2-3
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - full-runで短すぎても問題なし。
  - vulnerable後に次ループへ入った時の圧を見る。
- notes:
  - commonの「軽い複合練習」枠。

#### ENEMY-enm_rollcall_mark: 点呼の印

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `enm_rollcall_mark`
- current_snapshot:
  - tier: common
  - max_hp: 44
  - pattern: `a_tap -> a_mark -> a_hide`
  - actions:
    - `a_tap`: 5x2 damage
    - `a_mark`: weak 1
    - `a_hide`: block 8
- desired_role:
  - 多段攻撃 + 弱体 + 防御の中盤寄りcommon。
- keep_or_change:
  - 採否: 維持
  - 理由: Blockのタイミングとmulti-hitの受け方を試せる。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 10 damage / 3 actions
  - status_pressure: weak
  - target_battle_turns: isolated 3 / full-run 2-4
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - multi-hitがBlock計算上わかりやすいこと。
  - weak後の火力低下が体感できること。
- notes:
  - 中盤以降のcommon抽選に寄せたい候補。

#### ENEMY-elv_corridor_guard: 廊下の番

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `elv_corridor_guard`
- current_snapshot:
  - tier: elite
  - max_hp: 90
  - pattern: `a_hit -> a_plate -> a_shove`
  - actions:
    - `a_hit`: 12 damage
    - `a_plate`: block 14
    - `a_shove`: 9 damage + weak 1
- desired_role:
  - エリート基準敵。火力・防御・弱体の総合チェック。
- keep_or_change:
  - 採否: 維持
  - 理由: isolated 8Tでエリート目標内。基準として優秀。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 21 damage / 3 actions
  - status_pressure: weak
  - target_battle_turns: 7-9
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - 報酬に見合う被弾圧があること。
  - 防御ターンに火力を合わせられること。
- notes:
  - 他elite調整の基準にする。

#### ENEMY-elv_white_order: 白い規則

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `elv_white_order`
- current_snapshot:
  - tier: elite
  - max_hp: 100
  - pattern: `a_check -> a_inject -> a_pulse`
  - actions:
    - `a_check`: vulnerable 2
    - `a_inject`: 10 damage + sedate 1
    - `a_pulse`: 7x2 damage
- desired_role:
  - 行動阻害エリート。vulnerable / sedate 下での防御計画を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: isolated 5.67Tで下限に近いが、sedateの体感リスクが高いため追加強化しない。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 24 damage / 3 actions
  - status_pressure: vulnerable / sedate
  - target_battle_turns: 6-8
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - sedateが不快すぎないこと。
  - 5-6T撃破でも被弾リスクが残ること。
- notes:
  - 追加bumpはしない。プレイテストで弱い場合のみ HP +4〜+8 を draft 再検討。

#### ENEMY-elv_keyring: 鍵束

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `elv_keyring`
- current_snapshot:
  - tier: elite
  - max_hp: 96
  - pattern: `a_rattle -> a_jam -> a_lock`
  - actions:
    - `a_rattle`: weak 2
    - `a_jam`: 14 damage
    - `a_lock`: special lock
- desired_role:
  - カードロック入門エリート。Day6ボスの前段練習。
- keep_or_change:
  - 採否: 維持
  - 理由: isolated 8Tで良好。特殊ギミックの予習として必要。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 14 damage + lock / 3 actions
  - status_pressure: weak / lock
  - target_battle_turns: 7-9
- implementation_notes:
  - 既存special前提。追加ランタイム変更なし。
- test:
  - lockの解除条件がUI/ログで理解できること。
  - Day6ボスの学習になっていること。
- notes:
  - lock数や解除条件は現状維持。

#### ENEMY-elv_mirror_roomlet: 小さな鏡の部屋

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `elv_mirror_roomlet`
- current_snapshot:
  - tier: elite
  - max_hp: 92
  - pattern: `a_peek -> a_crack -> a_release`
  - actions:
    - `a_peek`: weak 1
    - `a_crack`: 13 damage + `curse_grit`
    - `a_release`: special release
- desired_role:
  - 鏡系エリート。curseと特殊解放行動で長期デッキ圧を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: isolated 6.33Tで目標内。Day6鏡ボスへの導線になる。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 13 damage + curse / 3 actions
  - status_pressure: weak / curse / special
  - target_battle_turns: 6-8
- implementation_notes:
  - 既存special前提。追加ランタイム変更なし。
- test:
  - curse付与が過剰でないこと。
  - special releaseの意味がログで追えること。
- notes:
  - HPではなくcurse圧で重さを出す。

#### ENEMY-elv_stair_echo: 階段の残響

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-001A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/enemies.json`
- target_ids:
  - `elv_stair_echo`
- current_snapshot:
  - tier: elite
  - max_hp: 88
  - pattern: `a_drop -> a_wait -> a_ring -> a_punish`
  - actions:
    - `a_drop`: 12 damage
    - `a_wait`: block 14
    - `a_ring`: sedate 1
    - `a_punish`: 16 damage + vulnerable 1
- desired_role:
  - 予告大技エリート。溜め後の防御・バースト判断を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: isolated 6Tで下限だが、4手周期の大技が役割として明確。
- tuning:
  - max_hp: 維持
  - pattern: 維持
  - action_changes:
    - none
- intended_pressure:
  - player_damage_per_cycle: 28 damage / 4 actions
  - status_pressure: sedate / vulnerable
  - target_battle_turns: 6-8
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - `a_punish` 前に防御準備できること。
  - 6T撃破でも大技を一度見る可能性があること。
- notes:
  - HP追加より、プレイログで大技到達率を見る。

---

### QUEUE-002B: Bosses 役割・採否・調整方針

#### BOSS-boss1_alley_shadow: 路地の影

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss1_alley_shadow`
- current_snapshot:
  - boss_day_pool: 2
  - max_hp: 140
  - pattern_or_phases:
    - `small_hit -> barrier -> combo -> big_hit`
  - specials:
    - `pursuit_on_many_cards`
  - victory_memory_choice:
    - touch / seal / write: 維持
- desired_role:
  - Day2 基準ボス。カードを使いすぎると追撃されることを試す。
- keep_or_change:
  - 採否: 維持
  - 理由: full-run / isolatedともに目標内。Day2で最初の「敵ギミック」を見せる役。
- tuning:
  - max_hp: 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - `pursuit_on_many_cards`: 維持
- memory_choice_impact:
  - touch_reward: 維持
  - seal_reward: 維持
  - write_reward: 維持
  - route_pressure: 初回記憶選択で TRUE / fiction / safety の方向を作る。
- intended_pressure:
  - target_battle_turns: 9-12
  - main_threat: damage / pursuit
  - expected_counterplay: block / 手札使用枚数の抑制 / burst
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - pursuitがログとintentで理解できること。
  - Day2到達時に理不尽な敗北率にならないこと。
- notes:
  - 追撃値の追加強化はしない。

#### BOSS-boss2_night_nurse: 夜の看護師

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss2_night_nurse`
- current_snapshot:
  - boss_day_pool: 2
  - max_hp: 150
  - pattern_or_phases:
    - `inject -> drip -> check -> pulse -> white_lamp`
  - specials:
    - none
  - victory_memory_choice:
    - touch / seal / write: 維持
- desired_role:
  - Day2 デバフ理解ボス。sedate / weak / vulnerable / curse を総合的に見せる。
- keep_or_change:
  - 採否: 維持
  - 理由: 直近調整で長すぎ問題は緩和済み。Day2候補としては重めだが役割が明確。
- tuning:
  - max_hp: 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - none
- memory_choice_impact:
  - touch_reward: 維持
  - seal_reward: 維持
  - write_reward: 維持
  - route_pressure: デバフ/呪い後に、記憶選択でさらにリスクを取るかを問う。
- intended_pressure:
  - target_battle_turns: 10-13
  - main_threat: debuff / curse
  - expected_counterplay: cleanse / block / 短期火力
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - sedate + curse がDay2で重すぎないこと。
  - `drip` の回復/Blockが長期化しすぎないこと。
- notes:
  - 追加HP減少は不要。長く感じる場合はHPではなく回復/Blockを見る。

#### BOSS-boss3_sand_classroom: 砂の教室

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss3_sand_classroom`
- current_snapshot:
  - boss_day_pool: 4
  - max_hp: 175
  - pattern_or_phases:
    - `attack -> defend -> debuff -> double`
  - specials:
    - `task_deadline`
  - victory_memory_choice:
    - touch / seal / write: 維持
- desired_role:
  - Day4 deadlineボス。制限時間・タスク圧の中で火力計画を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: isolatedでは上限寄りだが、full-run平均は許容。現データでは即変更不要。
- tuning:
  - max_hp: 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - `task_deadline`: 維持
- memory_choice_impact:
  - touch_reward: 維持
  - seal_reward: 維持
  - write_reward: 維持
  - route_pressure: Day4時点でST/Distortion管理を強く意識させる。
- intended_pressure:
  - target_battle_turns: 10-14
  - main_threat: deadline / debuff
  - expected_counterplay: burst / deck control / 防御しすぎない判断
- implementation_notes:
  - JSON だけで可能。現時点では変更不要。
- test:
  - Day4実プレイで長く感じるか。
  - deadlineが理解でき、納得できる負け方になるか。
- notes:
  - プレイテストで長い場合のみ `max_hp -10` または deadline猶予調整を draft 化。

#### BOSS-boss4_endless_corridor: 終わらない廊下

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss4_endless_corridor`
- current_snapshot:
  - boss_day_pool: 4
  - max_hp: 195
  - pattern_or_phases:
    - `hit -> guard -> big`
  - specials:
    - `corridor_loop`
  - victory_memory_choice:
    - touch / seal / write: 維持
- desired_role:
  - Day4 防御・重打点ボス。ループする廊下の圧と、守るターンの判断を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: full-run 11.33T / isolated 11Tで安定。Day4候補として良い。
- tuning:
  - max_hp: 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - `corridor_loop`: 維持
- memory_choice_impact:
  - touch_reward: 維持
  - seal_reward: 維持
  - write_reward: 維持
  - route_pressure: 長めの戦闘後に、ST安全化か報酬/歪みを選ばせる。
- intended_pressure:
  - target_battle_turns: 10-12
  - main_threat: damage / block / loop
  - expected_counterplay: block / big hit予告への対応 / burst
- implementation_notes:
  - 既存special前提。追加ランタイム変更なし。
- test:
  - `corridor_loop` の効果がログで理解できること。
  - heavy hit前の防御判断が成立すること。
- notes:
  - HPは高めだがターン数は安定。維持。

#### BOSS-boss5_keyring_shadow: 鍵束の影

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss5_keyring_shadow`
- current_snapshot:
  - boss_day_pool: 6
  - max_hp: 170
  - pattern_or_phases:
    - `probe -> creak -> keysound -> lockdown`
  - specials:
    - `card_locking`
  - victory_memory_choice:
    - touch / seal / write: 維持
- desired_role:
  - Day6 カードロックボス。完成しかけたデッキの依存カードを止められた時の対応を試す。
- keep_or_change:
  - 採否: 維持
  - 理由: 直近調整後、full-run 8Tで良好。isolatedは長めだがギミック上許容。
- tuning:
  - max_hp: 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - `card_locking`: 維持
- memory_choice_impact:
  - touch_reward: 維持
  - seal_reward: 維持
  - write_reward: 維持
  - route_pressure: Day6の最後に、リスクを取ってTRUE条件へ寄せるかの圧を作る。
- intended_pressure:
  - target_battle_turns: 8-12
  - main_threat: lock / debuff
  - expected_counterplay: deck control / 代替火力 / block
- implementation_notes:
  - 既存special前提。追加ランタイム変更なし。
- test:
  - lock_count 1で十分に体感できること。
  - lock解除条件がUI/ログで理解できること。
- notes:
  - これ以上の弱体化はギミックを薄めるため不要。

#### BOSS-boss6_mirror_room: 鏡の部屋

- status: ready
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss6_mirror_room`
- current_snapshot:
  - boss_day_pool: 6
  - max_hp: 230
  - pattern_or_phases:
    - `peek -> crack -> release -> still -> close_voice`
  - specials:
    - `reflect_charge`
  - victory_memory_choice:
    - touch / seal / write: 維持
- desired_role:
  - Day6 反射・呪いボス。攻撃偏重デッキに一度立ち止まらせる。
- keep_or_change:
  - 採否: 維持
  - 理由: HPは高いが isolated 8T / full-run 7.17Tで短め。反射と呪いが主役。
- tuning:
  - max_hp: 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - `reflect_charge`: 維持
- memory_choice_impact:
  - touch_reward: 維持
  - seal_reward: 維持
  - write_reward: 維持
  - route_pressure: Day6時点の最終的な記憶選択を迫る。
- intended_pressure:
  - target_battle_turns: 8-11
  - main_threat: reflect / curse / debuff
  - expected_counterplay: 攻撃タイミング調整 / cleanse / block
- implementation_notes:
  - 既存special前提。追加ランタイム変更なし。
- test:
  - reflect releaseが唐突に見えないこと。
  - curseが最終日前に重すぎないこと。
- notes:
  - 数値上は短めだが、Day6の役割として維持。

#### BOSS-boss7_true_core: 記憶の本体

- status: draft
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss7_true_core`
- current_snapshot:
  - boss_day_pool: final
  - max_hp: 250
  - pattern_or_phases:
    - phases: 3
  - specials:
    - none
  - victory_memory_choice:
    - none
- desired_role:
  - Final TRUE 総合試験。Touchを重ねたプレイヤーに、弱体・脆弱・火力上昇を総合的に受けさせる。
- keep_or_change:
  - 採否: 要判断
  - 理由: isolatedでは10Tだが avg_hp_after 0.00。route-specific状態なしでは危険度を確定できない。
- tuning:
  - max_hp: tentative 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - none
- memory_choice_impact:
  - touch_reward: Finalの到達条件側で評価
  - seal_reward: none
  - write_reward: none
  - route_pressure: TRUE到達に必要なtouch選択の代償が、最終戦のリスクとして返る。
- intended_pressure:
  - target_battle_turns: route-state込みで 9-12
  - main_threat: damage / vulnerable / weak / fury
  - expected_counterplay: block / cleanse / memory cards / 完成デッキの総合力
- implementation_notes:
  - draft。現時点でJSON変更しない。
  - route-specific final benchmarkが必要。
- test:
  - TRUE到達想定デッキ/レリック/HPで勝率を見る。
  - TRUE FAILが理不尽でなく納得できること。
- notes:
  - 先に `simulate_run.gd` でfinal到達時の実デッキを保存して評価する。

#### BOSS-boss7_normal_self: 曖昧な自分

- status: draft
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss7_normal_self`
- current_snapshot:
  - boss_day_pool: final
  - max_hp: 170
  - pattern_or_phases:
    - `slash -> guard -> burst -> focus`
  - specials:
    - `mirror_self`
  - victory_memory_choice:
    - none
- desired_role:
  - Final NORMAL 自己確認戦。強すぎないが、守りと火力のバランスを最後に確認する。
- keep_or_change:
  - 採否: 要判断
  - 理由: isolated 13.67Tで上限寄り、avg_hp_after 3.67で危険度高め。NORMAL到達時の実デッキで再評価する。
- tuning:
  - max_hp: tentative 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - `mirror_self`: 維持。ただし既存ランタイム挙動確認が必要。
- memory_choice_impact:
  - touch_reward: none
  - seal_reward: none
  - write_reward: none
  - route_pressure: touch不足/Distortion低〜中のルートで、構築の素直さを試す。
- intended_pressure:
  - target_battle_turns: route-state込みで 8-11
  - main_threat: block / multi-hit / fury
  - expected_counterplay: block / burst / 自己強化前に削る
- implementation_notes:
  - draft。現時点でJSON変更しない。
  - `mirror_self` が既存specialとして安定しているか確認。
- test:
  - NORMAL到達時の平均HPで勝てること。
  - TRUE/fictionより理不尽に難しくならないこと。
- notes:
  - 必要なら後で HP -10〜-20 を検討。ただし今は保留。

#### BOSS-boss7_fiction_world: 理想の世界

- status: draft
- priority: high
- source: ChatGPT / `QUEUE-002A` / `BATTLE_TURN_REPORT`
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss7_fiction_world`
- current_snapshot:
  - boss_day_pool: final
  - max_hp: 270
  - pattern_or_phases:
    - phases: 2
  - specials:
    - none
  - victory_memory_choice:
    - none
- desired_role:
  - Final FICTION 歪み完成戦。高HP・反射・furyで、理想世界に閉じる重さを出す。
- keep_or_change:
  - 採否: 要判断
  - 理由: isolated 9.33Tだが avg_hp_after 0.00。ターン数だけではなく敗北リスクが高い。
- tuning:
  - max_hp: tentative 維持
  - pattern_or_phase_changes:
    - none
  - action_changes:
    - none
  - special_changes:
    - none
- memory_choice_impact:
  - touch_reward: none
  - seal_reward: none
  - write_reward: none
  - route_pressure: write/Distortion寄りの代償が、最終戦の反射・fury圧として返る。
- intended_pressure:
  - target_battle_turns: route-state込みで 9-12
  - main_threat: reflect / vulnerable / fury
  - expected_counterplay: 攻撃タイミング調整 / block / deck control
- implementation_notes:
  - draft。現時点でJSON変更しない。
  - route-specific final benchmarkが必要。
- test:
  - fiction到達時の実デッキで、勝利ED/崩壊EDの比率を見る。
  - reflectで攻撃寄りデッキが即死しないこと。
- notes:
  - HP 270は重いが、fiction routeの到達感として一旦保留。

---

### QUEUE-002C: Final Boss route-state benchmark を追加する

- status: draft
- priority: high
- source: ChatGPT / `BATTLE_TURN_REPORT`
- target_files:
  - `scripts/dev/simulate_run.gd`
  - `scripts/dev/battle_benchmark.sh`
  - `docs/BATTLE_TURN_REPORT.md`
- target_ids:
  - `boss7_true_core`
  - `boss7_normal_self`
  - `boss7_fiction_world`
- current:
  - Final boss は isolated benchmark のみ。
  - isolated final は route-specific deck / relic / current HP / memory choice history を反映していない。
- change:
  - まだ実装しない。
  - まず仕様案として、final到達時の run state を保存し、その状態から各Finalを再戦できる benchmark を検討する。
- reason:
  - Finalはターン数だけでなく、到達時HP・デッキ完成度・Touch/Distortion経路で難度が大きく変わる。
- test:
  - TRUE / NORMAL / FICTION それぞれの到達サンプルを 5 seed 以上保存。
  - final勝率、平均残HP、平均ターン、敗北ED比率を見る。
- notes:
  - 新しいspecialやAI変更はまだ入れない。
  - FinalのHP/火力調整はこの結果後に行う。

### QUEUE-003: Relics の既存 42 件だけを整理する

- status: done
- priority: medium
- source: workbook `05_Relics`
- target_files:
  - `data/relics.json`
  - `docs/RELICS_AUDIT_2026-07-07.md`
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
- audit_result:
  - 2026-07-07 に `docs/RELICS_AUDIT_2026-07-07.md` を追加した。
  - 現行 `data/relics.json` は 42 件。pool は `elite` 12、`shop` 12、`boss_day2` 6、`boss_day4` 6、`boss_day6` 6。
  - workbook にだけある 6 件は引き続き追加しない。
  - 2026-07-03 の小反映で、単体戦闘前提への置換と主要な説明ずれ修正は反映済み。
  - `QUEUE-003` として一括実装すべき安全な JSON 変更は残っていない。
  - 残件は `QUEUE-006` に集約する。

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
  - 現行効果は `seal: 逆流値 -20, MP +5`, `touch: 逆流値 +45, MP +15, Touch +1, Distortion +1`, `write: 逆流値 +15, MP +10, Distortion +3`。
  - workbook では「数値はテストプレイ後に再調整」。
- change:
  - まだ実装しない。
  - Enemies/Bosses/Relics の調整後、到達 MP、逆流値、Distortion を見て再設計する。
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
  - イベント報酬はカード/レリック/MP/逆流値の基準値に依存する。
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

### DONE-2026-07-03: Battle turn report tooling

- status: done
- source: Codex
- changed_files:
  - `scripts/dev/simulate_run.gd`
  - `scripts/dev/battle_turn_report.sh`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - `simulate_run.gd` に敵ID/ボスIDごとの戦闘ターン集計 `battle_turns_by_enemy` を追加した。
  - `COGAME_SIM_BATTLE_LOG=1` のとき、戦闘ごとの TSV 行 `battle_row` を出力するようにした。
  - 複数seedを回して、敵/ボスごとの `count`, `avg_turns`, `max_turns`, `avg_hp_after` を集計する `scripts/dev/battle_turn_report.sh` を追加した。
- usage:
  - `scripts/dev/battle_turn_report.sh`
  - `COGAME_BATTLE_REPORT_SEEDS="101 202 303" scripts/dev/battle_turn_report.sh`
- verification:
  - `COGAME_BATTLE_REPORT_SEEDS="101 202 303" scripts/dev/battle_turn_report.sh`
  - `scripts/dev/check.sh`
- result:
  - Battle turn rows/aggregate output: ok
  - All checks passed.

### DONE-2026-07-03: Isolated battle benchmark tooling

- status: done
- source: Codex
- changed_files:
  - `scripts/dev/simulate_run.gd`
  - `scripts/dev/battle_benchmark.sh`
  - `docs/BATTLE_TURN_REPORT.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - `COGAME_SIM_BATTLE_ONLY_ID` を追加し、任意の enemy/boss ID を単体戦闘として強制実行できるようにした。
  - 全 enemy/boss を複数seedで個別実行し、`count`, `avg_turns`, `max_turns`, `avg_hp_after` を出す `scripts/dev/battle_benchmark.sh` を追加した。
  - `docs/BATTLE_TURN_REPORT.md` に isolated benchmark の集計結果と読み取りメモを追記した。
- usage:
  - `scripts/dev/battle_benchmark.sh`
  - `COGAME_BATTLE_BENCH_IDS="enm_small_shadow boss2_night_nurse" COGAME_BATTLE_BENCH_SEEDS="101 202 303" scripts/dev/battle_benchmark.sh`
- verification:
  - `scripts/dev/battle_benchmark.sh`
  - `scripts/dev/check.sh`
- result:
  - Isolated benchmark rows/aggregate output: ok
  - All checks passed.

### DONE-2026-07-03: Battle balance summary tooling

- status: done
- source: Codex
- changed_files:
  - `scripts/dev/battle_balance_summary.sh`
  - `docs/BATTLE_TURN_REPORT.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - full-run report と isolated benchmark を連続実行し、aggregate と `Balance Findings` を出す `scripts/dev/battle_balance_summary.sh` を追加した。
  - kind ごとのターン数目安を超過/不足した enemy/boss を `warn` として抽出するようにした。
  - full-run でサンプル数が少ない行は `info` として表示するようにした。
- usage:
  - `scripts/dev/battle_balance_summary.sh`
- verification:
  - `scripts/dev/battle_balance_summary.sh`
- result:
  - Balance summary output: ok

### DONE-2026-07-03: Small enemy/boss outlier tuning

- status: done
- source: Codex, `scripts/dev/battle_balance_summary.sh`
- changed_files:
  - `data/enemies.json`
  - `data/bosses.json`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - 短すぎる common 下位グループを小幅にHP増加した。
    - `enm_small_shadow`: HP 36 -> 40
    - `enm_whisper`: HP 32 -> 40
    - `enm_fluorescent`: HP 34 -> 42
    - `enm_key_piece`: HP 28 -> 42
    - `enm_mirror_shard`: HP 38 -> 42
  - 短めだった elite の `elv_white_order` を HP 84 -> 100 に調整した。
  - 長めだった `boss2_night_nurse` は HP 160 -> 150、`b2_drip` の heal 12 -> 6 / block 8 -> 4 に調整した。
  - 長めだった `boss5_keyring_shadow` は HP 210 -> 170、`b5_lockdown` block 20 -> 12、`card_locking.lock_count` 2 -> 1、`unlock_block_req` 14 -> 10 に調整した。
- verification:
  - targeted isolated benchmark:
    - `COGAME_BATTLE_BENCH_IDS="enm_small_shadow enm_whisper enm_fluorescent enm_key_piece enm_mirror_shard elv_white_order boss2_night_nurse boss5_keyring_shadow" COGAME_BATTLE_BENCH_SEEDS="101 202 303" scripts/dev/battle_benchmark.sh`
  - `scripts/dev/battle_balance_summary.sh`
  - `scripts/dev/check.sh`
- result:
  - targeted benchmark: `boss2_night_nurse` improved to avg 13.00 turns; `boss5_keyring_shadow` improved to avg 14.67 turns.
  - selected common enemies moved closer to 3 turns in isolated benchmark.
  - `scripts/dev/check.sh`: All checks passed.
- notes:
  - `boss5_keyring_shadow` can still be slightly long in isolated benchmark, but further changes would materially alter the card-locking gimmick; wait for GPT/playtest direction.
  - full-run common battles remain generally short because deck/relic growth compresses late common fights. Avoid raising all common HP blindly until target turn policy is confirmed.

### DONE-2026-07-04: GPT handoff battle report refresh

- status: done
- source: Codex, `scripts/dev/battle_balance_summary.sh`
- changed_files:
  - `docs/BATTLE_TURN_REPORT.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - 2026-07-04 の small enemy/boss outlier tuning 後のデータで `docs/BATTLE_TURN_REPORT.md` を再生成した。
  - full-run aggregate、isolated benchmark aggregate、balance findings、GPT fill targets を現行値に更新した。
- verification:
  - `scripts/dev/battle_balance_summary.sh`
- result:
  - Latest full-run / isolated / balance findings reflected in `docs/BATTLE_TURN_REPORT.md`.

### DONE-2026-07-04: Final route-state observation tooling

- status: done
- source: Codex, `QUEUE-002C`
- changed_files:
  - `scripts/core/run_director.gd`
  - `scripts/dev/simulate_run.gd`
  - `scripts/dev/final_route_report.sh`
  - `docs/BATTLE_TURN_REPORT.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - `COGAME_SIM_SKIP_TUTORIAL=1` を追加し、loop1 tutorial ending を飛ばした simulation を実行できるようにした。
  - `COGAME_SIM_FINAL_LOG=1` を追加し、Final entry 時点の route候補、boss_id、HP/MP/逆流値/Touch/Distortion、deck/relic数をTSV出力できるようにした。
  - 複数seedで Final entry 状態と ending を集計する `scripts/dev/final_route_report.sh` を追加した。
  - `docs/BATTLE_TURN_REPORT.md` に Final route-state observation を追記した。
- verification:
  - `COGAME_FINAL_REPORT_SEEDS="101 202 303" scripts/dev/final_route_report.sh`
  - `scripts/dev/final_route_report.sh`
- result:
  - 10 seed sample はすべて NORMAL route / `boss7_normal_self` に到達。
  - NORMAL final は 10/10 clear、avg Final-entry HP 64.00。
- notes:
  - TRUE/FICTION は現AIではサンプルが出ていない。Final boss tuning には、TRUE/FICTION を狙う route-specific setup かAI方針変更が必要。

### DONE-2026-07-04: TRUE/FICTION route-targeted simulation policy

- status: done
- source: Codex, follow-up from Final route-state observation
- changed_files:
  - `scripts/dev/simulate_run.gd`
  - `scripts/dev/final_route_report.sh`
  - `docs/BATTLE_TURN_REPORT.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - `COGAME_SIM_ROUTE_TARGET` を追加し、`normal` / `true` / `fiction` の route-targeted simulation AI を切り替えられるようにした。
  - `true` target は `book_key`、Touch 2、低 distortion、no-retire survival を優先する。
  - `fiction` target は `book_mirror`、distortion gain、FICTION route entry を優先しつつ、低HP時は休憩を許容する。
  - `scripts/dev/final_route_report.sh` を target 別実行・集計に変更し、`retire_count` も出力するようにした。
  - Final 前に instant ending へ落ちたケースも `instant` 行として集計できるようにした。
  - battle deck / discard shuffle を `RunDirector.rng` ベースに寄せ、`COGAME_SIM_SEED` の再現性を改善した。
- verification:
  - `COGAME_FINAL_REPORT_SEEDS="101 202 303" COGAME_FINAL_REPORT_TARGETS="normal true fiction" scripts/dev/final_route_report.sh`
  - `COGAME_FINAL_REPORT_SEEDS="101 202 303" COGAME_FINAL_REPORT_TARGETS="true fiction" scripts/dev/final_route_report.sh`
  - two-run deterministic diff:
    - `COGAME_FINAL_REPORT_SEEDS="101 202 303" COGAME_FINAL_REPORT_TARGETS="normal true fiction" scripts/dev/final_route_report.sh`
  - `scripts/dev/final_route_report.sh`
- result:
  - default 10 seed sample:
    - `normal`: NORMAL 10/10、clear 10/10。
    - `true`: TRUE 10/10、clear 9/10。
    - `fiction`: FICTION 9/10、FICTION samples clear 8/9。1件は pre-Final instant。
- notes:
  - `COGAME_SIM_ROUTE_TARGET` はルートを強制するものではなく、方針を寄せる simulation AI。失敗サンプルも route condition / survival pressure の材料として残す。
  - report は同じ `COGAME_SIM_SEED` set なら再現する。判断を強める場合は target ごとに seed 数を増やす。
  - 次の仕様検討では `boss7_true_core` と `boss7_fiction_world` を Final-entry状態つきで見られる。優先度は FICTION 側がやや高い。

### DONE-2026-07-04: TRUE/FICTION final swing observation

- status: done
- source: Codex, route-targeted final report + battle trace
- changed_files:
  - `scripts/dev/simulate_run.gd`
  - `scripts/dev/final_route_report.sh`
  - `docs/BATTLE_TURN_REPORT.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- summary:
  - `COGAME_SIM_BATTLE_TRACE=1` を追加し、Final戦だけ turn / HP / block / energy / enemy HP / status / hand / choice を追えるようにした。
  - `scripts/dev/final_route_report.sh` に `final_turns` と `final_hp_after` を追加した。
  - `boss7_true_core` の1敗と `boss7_fiction_world` のswingを該当seedで確認した。
- verification:
  - `scripts/dev/final_route_report.sh`
  - targeted traces:
    - `COGAME_SIM_ROUTE_TARGET=true COGAME_SIM_SEED=1001 COGAME_SIM_BATTLE_TRACE=1 ... simulate_run.gd`
    - `COGAME_SIM_ROUTE_TARGET=fiction COGAME_SIM_SEED=404 COGAME_SIM_BATTLE_TRACE=1 ... simulate_run.gd`
    - `COGAME_SIM_ROUTE_TARGET=fiction COGAME_SIM_SEED=505 COGAME_SIM_BATTLE_TRACE=1 ... simulate_run.gd`
- result:
  - TRUE target: TRUE 10/10, clear 9/10, avg final turns 8.80, avg final HP after 35.60.
  - TRUE failure seed `1001`: Final entry HP 31/80、turn 7 death、enemy HP 40 remaining。低HP入場 + draw/deck shape の影響が大きく、即nerf判断は不要。
  - FICTION target: FICTION 9/10, FICTION clear 8/9, avg final turns 11.67, avg final HP after 30.56。
  - FICTION failure seed `404`: Final entry HP 70/70、turn 9 death、enemy HP 39 remaining。phase 2 の `fiction_cleanse` + `reflect_charge` + `d2_crown` reflect + vulnerable/fury が負け筋。
  - FICTION instant seed `505`: Final未到達、day 6 `retire_count=3`。これは `boss7_fiction_world` ではなく route-target/survival pressure の問題。
- notes:
  - TRUE は現時点では保留でよい。
  - FICTION を触るなら大きなHP nerfではなく、phase 2 の反射/追加block/ダメージのどれかを小さく滑らせるのが候補。
  - 判断を固めるなら `COGAME_FINAL_REPORT_TARGETS=fiction` で seed 数を増やしてから小幅調整する。

### GPT DESIGN REVIEW: Route / Story / Memory Choice Flow

- status: ready
- source: ChatGPT design review, `docs/implementation_queue_route_story_append_2026-07-04.md`
- scope:
  - routes
  - endings
  - memory choices
  - books
  - final route foreshadow
  - final bosses
- summary:
  - TRUE / NORMAL / FICTION の emotional_role / mechanical_role を確定。
  - FICTION は system上 clear だが、物語上は「誘惑的な失敗としての勝利」として扱う。
  - `seal / touch / write` は route分岐の主軸として維持し、数値効果は現時点では変更しない。
  - 当時の案は TRUE が Retire 0 回、FICTION が 2 回以下。2026-12-13 時点の実装は `data/ending_rules.json` に従い、上限は TRUE 1 回、NORMAL 2 回、FICTION 3 回。BAD1 は Retire 3 回以上かつ歪みが FICTION 閾値未満。
  - Distortion は隠しパラメータとして維持し、UI表示名は `歪み`、数値は表示しない。
  - `boss7_fiction_world` はHPを触らず、調整するなら phase 2 の reflect / block を小幅に丸める。
- ready_queue:
  - `QUEUE-NEXT-001`: Route / Ending Identity を仕様文書に明記する。
  - `QUEUE-NEXT-002`: Day2/4/6 Memory Theme を確定する。
  - `QUEUE-NEXT-003`: Boss と Memory Theme の接続を仕様化する。
  - `QUEUE-NEXT-004`: MemoryChoice 表示文を更新する。
  - `QUEUE-NEXT-005`: MemoryChoice Effect Display Policy を実装する。
  - `QUEUE-NEXT-006`: Book Reading Text を更新する。
  - `QUEUE-NEXT-007`: Final前演出文を追加する。
  - `QUEUE-NEXT-008`: FICTION final phase 2 smoothing。
  - `QUEUE-NEXT-009`: Route Foreshadow Text Policy を仕様化する。
- draft_queue:
  - `DRAFT-NEXT-001`: Conditional Route Foreshadow Events。
  - `DRAFT-NEXT-002`: FICTION をリザルト上どう扱うか。
  - `DRAFT-NEXT-003`: MemoryChoices 数値再調整。
  - `DRAFT-NEXT-004`: Ending Text Consistency Review。
- implementation_notes:
  - 詳細な表示文、選択肢文、book文、Final前演出文、acceptance checks は `docs/implementation_queue_route_story_append_2026-07-04.md` を参照する。
  - Codex実装時は、ready_queue を小さく分けて進める。特に `QUEUE-NEXT-004` と `QUEUE-NEXT-006` はテキスト量が多いため、データ構造確認後に実装する。
  - `QUEUE-NEXT-005` は UI 実装確認が必要。rich text coloring が難しければ plain text summary から始める。
  - `QUEUE-NEXT-007` は Final前イベント挿入点が未整備なら、まず仕様文書への追記だけで止める。
  - `QUEUE-NEXT-008` は小幅調整後、`COGAME_FINAL_REPORT_TARGETS="fiction" scripts/dev/final_route_report.sh` と `scripts/dev/check.sh` で確認する。

### DONE-2026-07-04: Route identity policy and FICTION phase 2 smoothing

- status: done
- source: Codex, `QUEUE-NEXT-001` / `QUEUE-NEXT-009` / `QUEUE-NEXT-008`
- changed_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
  - `data/bosses.json`
- summary:
  - `docs/GAME_SPEC.md` に TRUE / NORMAL / FICTION の emotional_role / mechanical_role を追記した。
  - `docs/GAME_SPEC.md` に Route Foreshadow Policy を追記した。
  - FICTION は「system上 clear だが、物語上は誘惑的な失敗としての勝利」と明記した。
  - Distortion は隠しパラメータとして維持し、UI表示では `歪み` の曖昧表現にする方針を明記した。
  - `boss7_fiction_world` phase 2 の `d2_crown` reflect 付与を 2 -> 1 に下げた。
- constraints_confirmed:
  - route_id / ending_id / statistics key は変更していない。
  - route conditions は変更していない。
  - `boss7_fiction_world` のHP、phase構造、phase 1、damage は変更していない。
- verification:
  - `scripts/dev/check.sh`
  - `COGAME_FINAL_REPORT_TARGETS="fiction" scripts/dev/final_route_report.sh`
- result:
  - `scripts/dev/check.sh`: passed。
  - FICTION target 10 seed sample:
    - FICTION 9/10、FICTION samples clear 9/9。
    - pre-Final instant 1/10 は維持。
    - avg final turns 12.00。
    - avg final HP after 34.33。
  - seed 404 相当の負け筋は turn 12 clear / final HP after 14 になり、「完全消滅」ではなく対処可能な危険に寄った。
  - 目安の avg final turns 10-12 / avg final HP after 25-40 内に収まった。

### DONE-2026-07-06: Memory theme text and effect display

- status: done
- source: Codex, `QUEUE-NEXT-002` / `QUEUE-NEXT-003` / `QUEUE-NEXT-004` / plain-text portion of `QUEUE-NEXT-005`
- changed_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
  - `data/memory_choices.json`
  - `data/bosses.json`
  - `scripts/main.gd`
- summary:
  - Day2 / Day4 / Day6 の MemoryChoice theme を仕様文書に追記した。
  - Day2 は「名前を呼ばれた記憶」、Day4 は「教室で誰かを助けられなかった記憶」、Day6 は「病室と鏡、自分自身を見る記憶」に確定した。
  - Day2 / Day4 / Day6 の `prompt_lines`、`label`、`subtext`、`response_lines`、`effect_summary` を新しい表示文へ更新した。
  - Day2/4/6 boss 候補に `memory_theme` / `memory_theme_angle` メタデータを追加した。
  - MemoryChoice UI から exact `Touch` / `Distortion` 表示を外し、`記憶に触れる` / `歪みがやや増加` / `歪みが大きく増加` などの summary 表示に変更した。
  - 通常イベント効果サマリの `歪み +N` / `歪み -N` も曖昧表現へ寄せた。
- constraints_confirmed:
  - MemoryChoice の numeric effects は変更していない。
  - route conditions は変更していない。
  - boss HP / action pattern / special は変更していない。
  - rich text coloring は未実装。plain text summary までを今回の範囲とした。
- verification:
  - `jq empty data/memory_choices.json data/bosses.json`
  - `scripts/dev/check.sh`
  - `git diff --check`
- result:
  - All checks passed.

### DONE-2026-07-06: Book reading text dataization

- status: done
- source: Codex, `QUEUE-NEXT-006`
- changed_files:
  - `data/books.json`
  - `data/events_day.json`
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
  - `scripts/core/data_store.gd`
  - `scripts/core/run_director.gd`
  - `scripts/dev/spec_regression.gd`
  - `scripts/main.gd`
- summary:
  - `book_sleep` / `book_key` / `book_mirror` の 1回目 / 2回目 / 読了時テキストを `data/books.json` に追加した。
  - `RunDirector` の読書ログを `data/books.json` 参照に変更し、各読書で本文と効果 summary を表示するようにした。
  - `book_key` の表示タイトルを `鍵と境界` に統一した。
  - `book_mirror` の表示タイトルを `鏡の章` に統一した。
  - 読書選択肢の表記ゆれを修正した。
  - 回帰テストに本データのタイトル取得と読書ログ反映チェックを追加した。
- constraints_confirmed:
  - 各読書の `MP +2` は変更していない。
  - 読了報酬の MP / カード獲得 / flag / distortion 変更は既存ロジックを維持した。
  - `book_key` TRUE condition は変更していない。
  - Exact Distortion value は表示していない。
- verification:
  - `jq empty data/books.json data/events_day.json data/memory_choices.json data/bosses.json`
  - `scripts/dev/check.sh`
  - `git diff --check`
- result:
  - All checks passed.

### DONE-2026-07-06: Final prelude route text

- status: done
- source: Codex, `QUEUE-NEXT-007`
- changed_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
  - `scripts/core/run_director.gd`
  - `scripts/dev/spec_regression.gd`
- summary:
  - Day7 Final 直前に `true` / `normal` / `fiction` それぞれの演出文を表示するようにした。
  - Final boss 開始ログを route label 表示から汎用文へ変更した。
  - 回帰テストに Final 前演出の主要文言と route id 非表示チェックを追加した。
- constraints_confirmed:
  - Route conditions は変更していない。
  - Final boss selection は変更していない。
  - 追加したのは Final 直前の表示文のみ。
  - 演出文には `TRUE` / `NORMAL` / `FICTION` の route id を表示していない。
- verification:
  - `scripts/dev/check.sh`
  - `git diff --check`
- result:
  - All checks passed.

### HANDOFF-2026-07-06: Draft next design review for GPT

- status: handoff
- source: Codex
- handoff_file:
  - `docs/GPT_DRAFT_NEXT_HANDOFF_2026-07-06.md`
- purpose:
  - `DRAFT-NEXT-001` through `DRAFT-NEXT-004` を GPT と相談し、Codex が実装可能な ready queue へ変換する。
- includes:
  - 実装済み ready queue の前提整理。
  - GPT に渡すべき参照ファイル一覧。
  - Conditional Route Foreshadow Events / FICTION Result Framing / MemoryChoices Numeric Retuning / Ending Text Consistency Review の判断テンプレ。
- next_expected_output:
  - `docs/IMPLEMENTATION_QUEUE.md` に貼り付け可能な `GPT DESIGN REVIEW: Draft Next Decisions` Markdown。
- latest_refresh:
  - 2026-07-07 に `PLAYTEST-UI-001` through `PLAYTEST-UI-008` の実装状況を反映した。
  - 2026-07-16 に `PLAYTEST-UI-006` を実装し、`FICTION_CLEAR` は `特殊クリア（FICTION）` として確定した。
  - `DRAFT-NEXT-002: FICTION Result Framing` の依存は解消済み。

## PLAYTEST UI IMPROVEMENT PASS

目的:

- 外部プレイテスト前に、ゲーム内容ではなく「表示が読めない」「次に何をすればいいか分からない」問題へフィードバックが吸われるのを減らす。
- 豪華な演出ではなく、判断に必要な情報、選択結果、ログ、進行状態を初見でも追えるようにする。

現行UIの観察:

- 主要画面は `scripts/main.gd` に集約されている。
- 3カラム構成で、左に Run Status / Night Route / Relics、中央に Current Scene / Action Deck、右に Deck / Battle / Recent Log がある。
- 戦闘中の敵HP、Block、状態、次行動、手札/山札/捨て札は存在するが、複数箇所に分散していて初見では読みにくい。
- カードボタンは効果文を持つが、なぜ押せないか、現在Energyで何が使えるかの視認性が弱い。
- `Touch`、raw memory flag、raw status id など、実装名に近い情報がプレイテスト画面に残っている。
- Recent Log は有用だが、重要な結果と細かい処理ログが同じ粒度で並ぶため、敗因や選択結果を追いにくい。

### PLAYTEST-UI-001: Battle readability panel

- status: done
- priority: high
- target_files:
  - `scripts/main.gd`
  - `scripts/core/run_director.gd`
- problem:
  - 戦闘中、敵の次行動、敵HP/Block、プレイヤーEnergy/Block、手札/山札/捨て札が分散表示され、テスターが判断しにくい。
- desired_change:
  - 右カラムの `Deck / Battle` 表示を、戦闘中だけ「Battle Summary」として読みやすく再構成する。
  - 敵: HP / Block / Status / Next Intent。
  - プレイヤー: Energy / Block / Status。
  - カード束: Hand / Draw / Discard / Exhaust。
  - 手札一覧: 番号、コスト、カード名、短い効果文。
  - `battle_intent_label` は `次の敵行動:` のような日本語ラベルにする。
- constraints:
  - 戦闘ロジックは変更しない。
  - カードデータは変更しない。
  - まずは plain text でよい。
- acceptance_checks:
  - 戦闘中に敵の次行動、敵HP、プレイヤーEnergy、手札枚数、山札/捨て札枚数が同一パネル内で読める。
  - 戦闘外のデッキ/レリック表示は壊れない。
  - `scripts/dev/check.sh` が通る。
- result:
  - `Deck / Battle` パネルを戦闘中は `Battle Summary` として表示するようにした。
  - 敵HP/Block/状態/次行動、プレイヤーEnergy/Block/状態、手札/山札/捨て札/廃棄、手札一覧を同一パネルに集約した。
  - 主要 status 表示を日本語ラベルへ寄せた。
  - `scripts/dev/check.sh`: passed。
  - `git diff --check`: passed。

### PLAYTEST-UI-002: Action button clarity and disabled reasons

- status: done
- priority: high
- target_files:
  - `scripts/main.gd`
- problem:
  - カードや昼行動が押せない理由が、ボタン本文だけでは分かりにくい。
- desired_change:
  - 戦闘カードが押せない場合、`Energy不足` / `LOCK` / `使用不可` をボタン本文または tooltip に出す。
  - 昼行動が locked / already used の場合、同じボタン上で理由を読めるようにする。
  - 報酬・ショップ・削除のボタンでも、価格や使用条件が一目で分かる表示へ寄せる。
- constraints:
  - UI文言のみ。ロジックや価格は変更しない。
- acceptance_checks:
  - テスターが「なぜ押せないか」をログを読まずに判断できる。
  - 長いボタン文言が潰れない。
- result:
  - 昼行動の使用済み / チュートリアルロック / 昼行動切れをボタン本文と tooltip に表示するようにした。
  - 戦闘カードの `LOCK` / 使用不可 / Energy不足をボタン本文と tooltip に表示するようにした。
  - ショップのカード / レリック / 削除 / 強化で、MP不足や使用済み理由を表示し、実行前に判断できるようにした。
  - Action Deck ボタンの最小高を少し上げ、追加理由文が潰れにくいようにした。
  - `scripts/dev/check.sh`: passed。
  - `git diff --check`: passed。

### PLAYTEST-UI-003: Log readability pass

- status: done
- priority: medium
- target_files:
  - `scripts/main.gd`
  - `scripts/core/run_state.gd`
  - `scripts/core/run_director.gd`
- problem:
  - Recent Log がすべて同じ見た目で、重要結果・細かい処理・状態変化を区別しにくい。
- desired_change:
  - まずはログ本文に phase marker / battle marker / reward marker を追加する。
  - 重要イベント、ダメージ、獲得、敗北、Ending 到達が目で追いやすいようにする。
  - 必要ならログ保持件数を 32 から少し増やす。
- constraints:
  - 保存形式に影響する変更は慎重にする。
  - RichText 色分けは後続でもよい。
- acceptance_checks:
  - 直近の選択結果と戦闘結果が Recent Log から説明できる。
  - Save / reload 後もログ表示が壊れない。
- result:
  - 保存ログの本文は維持しつつ、表示時に `戦闘` / `獲得` / `状態` / `選択` / `進行` / `結末` / `ログ` のタグを付けるようにした。
  - Recent Log 表示を `Lx Dy | [タグ] 本文` 形式に整え、Loop / Day とイベント種別を同時に追えるようにした。
  - ログ保持件数を 32 から 48 に増やした。
  - RichText 色分けは未実装。plain text marker までを今回の範囲とした。

### PLAYTEST-UI-004: Status glossary and Japanese labels

- status: done
- priority: medium
- target_files:
  - `scripts/main.gd`
  - `scripts/core/run_director.gd`
  - `docs/GAME_SPEC.md`
- problem:
  - `weak` / `vulnerable` / `sedate` / `reflect` / `fury` などの raw status id は初見テスターに意味が伝わりにくい。
- desired_change:
  - 画面表示では日本語ラベルと短い説明に寄せる。
  - 例: `weak` = 弱体、`vulnerable` = 脆弱、`sedate` = 鎮静、`reflect` = 反射、`fury` = 怒気。
  - tooltip または専用パネルで「次の敵行動」や主要状態異常の意味を確認できるようにする。
- constraints:
  - 内部IDは変更しない。
  - data JSON の status id は変更しない。
- acceptance_checks:
  - 戦闘中の raw status id が主要表示から消える。
  - 効果の意味を初見でも推測できる。
- result:
  - 戦闘本文と Battle Summary の主要 status 表示を日本語ラベルへ寄せた。
  - カード / イベント効果サマリの `status_add` / `status_remove` も日本語ラベルを使うようにした。
  - 敵の次行動表示を `攻撃` / `防御` / `妨害` / `特殊` などの日本語ラベルへ寄せた。
  - `Block` / `Fury` / `Reflect` の主要UI表示を `防御` / `怒気` / `反射` へ寄せた。
  - `Touch` のHUDラベルを `記憶接触` に変更した。内部カウントは変更していない。
  - 内部ID、data JSON、戦闘ロジックは変更していない。

### PLAYTEST-UI-005: Route and memory information presentation

- status: done
- priority: medium
- target_files:
  - `scripts/main.gd`
  - `docs/GAME_SPEC.md`
- problem:
  - `Touch` や memory flag が実装寄りに表示されており、route foreshadow policy とややズレる可能性がある。
- question:
  - プレイテスト版では exact `Touch` をHUDに出すか、`記憶接触` のような日本語ラベルに留めるか。
  - memory flags を表示するか、開発/debug表示へ退避するか。
- recommendation:
  - 通常プレイ画面では `Touch` を `記憶接触` に改名し、raw memory flag は非表示または debug only にする。
  - route meter は追加しない。
- acceptance_checks:
  - ルート傾向は読書・記憶選択・Final前演出から伝わる。
  - 実装名がプレイテスト画面で目立たない。
- result:
  - `PLAYTEST-UI-004` で HUD の `Touch` を `記憶接触` に改名した。
  - `Relics / Flags` パネルを `Relics / Memory` に改名した。
  - 通常UIでは raw memory flag 名を表示せず、`記憶の痕跡 N件` として表示するようにした。
  - debug ON のときだけ raw memory flag 名を表示する。
  - route meter は追加していない。

### PLAYTEST-UI-006: Ending and result screen clarity

- status: done
- priority: medium
- target_files:
  - `scripts/main.gd`
  - `data/ending_texts.json`
  - `docs/ED_*.txt`
- problem:
  - Ending 到達後、テスターが「どの種類の結末だったか」「なぜそうなったか」を整理しにくい可能性がある。
- decision:
  - `FICTION_CLEAR` はシステム上の勝利を維持し、リザルトでは `特殊クリア（FICTION）` と表示する。
  - 「勝利として記録されるが、現実への帰還ではない」と明記し、通常クリアとの違いを隠さない。
  - NORMAL は TRUE 未達ではなく、独立した `クリア（NORMAL）` として表示する。
- result:
  - 結末タイトル、結果区分、到達理由、Loop / Day / HP / MP / デッキ / レリック / 逆流累計を本文より先に表示するようにした。
  - desktop / mobile の両リザルト表示で同じ結果文言を使用する。
  - 結果文言を `data/ending_texts.json` の `result_label` / `result_reason` へデータ化した。
  - hidden Distortion の正確な値は表示しない。

### PLAYTEST-UI-007: First-run tester safety and controls

- status: done
- priority: low
- target_files:
  - `scripts/main.gd`
  - `scripts/core/save_manager.gd`
- problem:
  - セーブスロット、新規開始、タイトルへ戻る、削除がテスターにとって少し怖い可能性がある。
- desired_change:
  - タイトル/スロット画面の文言をプレイテスト向けに整理する。
  - 新規開始、続きから、削除の結果を明確にする。
  - 削除は確認文を強める。
- constraints:
  - Save shape は変更しない。
- acceptance_checks:
  - テスターが既存スロットを誤って消しにくい。
- result:
  - タイトル画面の続きから、新規開始、上書き開始、削除の文言をプレイテスト向けに明確化した。
  - 既存スロットを新規開始する場合、保存が消えることをチュートリアル選択前に明示するようにした。
  - 保存削除は即時実行せず、戻せない操作であることを示す確認パネルを挟むようにした。
  - 現在プレイ中のスロット削除は無効化し、理由を tooltip に出す。
  - Save shape は変更していない。

### PLAYTEST-UI-008: Visual hierarchy and responsive cleanup

- status: done
- priority: low
- target_files:
  - `scripts/main.gd`
- problem:
  - 現在の3カラムUIは情報密度が高く、画面サイズによっては読む順序が曖昧になる可能性がある。
- desired_change:
  - 実プレイ確認後、余白、見出し、パネル順、最小幅、スクロール挙動を調整する。
- constraints:
  - この段階で豪華なアニメーションや完成版アートは作り込まない。
- acceptance_checks:
  - 13インチ程度の画面でも主要情報が重ならず読める。
  - ボタン内テキストが潰れない。
- result:
  - タイトル画面の外側余白を詰め、スロットカードに最小幅/高さを設定した。
  - タイトル画面の主要ボタンに最小高さを設定し、長い日本語ラベルでも潰れにくくした。
  - 本格的なビジュアル再設計や完成版アート追加は行っていない。

### PLAYTEST-UI-009: Small-screen playtest layout pass

- status: done
- priority: high
- target_files:
  - `scripts/main.gd`
- problem:
  - 13インチ/小さめ画面では3カラムUIと3列 action grid が詰まりやすく、戦闘中の視線誘導やログ/行動ボタンの優先順位が弱い。
  - `scripts/dev/check.sh` では拾えない `scripts/main.gd` の scene 起動時 parse error が残っていた。
- desired_change:
  - Godot実機起動でタイトル、昼、夜マップ、戦闘、報酬、記憶選択の表示崩れを確認する。
  - 小さめ画面では左右カラム幅、余白、パネル間隔、action grid列数、ログ/本文/戦闘欄の高さを調整する。
  - 既存 `scripts/main.gd` の範囲で行い、ゲームロジックやデータは変更しない。
- result:
  - `main.gd` の scene 起動時 parse error を修正した。
  - 画面幅が狭い場合、外側余白とカラム間隔を詰め、左右カラム最小幅を小さくする responsive layout を追加した。
  - 小さめ画面では Action Deck を3列から2列にし、ボタン本文が潰れにくいようにした。
  - scene本文、battle summary、recent log の最小高さを小さめ画面向けに調整した。
  - effect summary / memory choice detail のインデント崩れを修正し、UI文言生成が正常にロードされるようにした。
- verification:
  - `/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/tozawa/Documents/cogame scenes/main.tscn --quit`
  - `scripts/dev/check.sh`
  - `git diff --check`

### BALANCE-2026-07-16: Long battle tempo pass

- status: done
- priority: high
- target_files:
  - `data/bosses.json`
- problem:
  - 夜の看護師、終わらない廊下、FICTION Final が、防御・回復・軽減の重なりで危険度以上に長期化していた。
- policy:
  - 攻撃パターンと主要ギミックは維持し、HPと防御的な遅延だけを小幅に下げる。
  - FICTION Final は TRUE / NORMAL より長い戦闘のままにする。
- changes:
  - 夜の看護師: HP 140 -> 130、回復 5 -> 3、防御 12 -> 8。
  - 終わらない廊下: HP 175 -> 145、防御 15 -> 10、軽減 25% -> 15%、解除要求 25 -> 18 damage。
  - 理想の世界: HP 210 -> 170、毎ターン防御 5 -> 2、主要防御 18 -> 14 / 10 -> 8。
- verification:
  - isolated 10 seed: 夜の看護師 avg 11.3 / max 12 turns / loss 0%。
  - isolated 10 seed: 終わらない廊下 avg 15.1 / max 16 turns / loss 0%。
  - isolated 10 seed: FICTION Final avg 24.6 / max 26 turns / loss 0%。
  - route-targeted FICTION 10 seed: Final到達 9件、9勝、avg 7.22 turns。1件は Final 前の instant ending。

### BALANCE-2026-07-18: Anti-stall tempo follow-up

- status: done
- priority: high
- target_files:
  - `data/bosses.json`
  - `scripts/dev/battle_balance_summary.sh`
- problem:
  - 弱体化後は敗北率が十分下がった一方、低火力デッキで Day2 / Day4 ボスが長期化し、守り続けても決着がつかないケースが残っていた。
  - 複数敵編成の集計で `day` 列が後段に反映されず、被ダメージを敗北率として誤検出していた。
- changes:
  - 路地の影: HP 140 -> 125、防御 8 -> 5。
  - 砂の教室: HP 175 -> 155、防御 12 -> 8、課題要求ダメージ 30 -> 24。防御行動に怒気 +1 を追加し、長期戦の圧を残す。
  - 終わらない廊下: HP 145 -> 130、防御 10 -> 6、軽減 15% -> 10%、解除要求 18 -> 15 damage。防御行動に怒気 +1 を追加した。
  - 編成集計の `day` 列と後段の列番号を修正した。
- verification:
  - full-run: 路地の影編成 avg 10.67 -> 8.67、砂の教室編成 avg 15.00 -> 11.00、終わらない廊下編成 avg 11.14 -> 9.00 turns。全件勝利。
  - isolated: 路地の影 avg 10.33 -> 9.00、砂の教室 avg 14.00 -> 12.00、終わらない廊下 avg 15.67 -> 12.00 turns。
  - Day5-6 route-targeted 30 seed: 30勝 0敗。
  - AI profile 45 run: 43 clear。残り2件は FICTION 条件未達の instant ending で、戦闘敗北ではない。
  - beginner max battle: 54 -> 48 turns。数値調整で短縮したが、初心者AIのカード優先度による長期化は別課題として残る。
  - `battle_balance_summary.sh` で編成の loss rate が正しく 0.00 と表示されることを確認。
  - `spec_regression.gd` の廊下軽減率と解除要求の期待値を現行調整に合わせた。
  - `scripts/dev/check.sh`: all checks passed。

### CONFIG-2026-07-16: Config and audio bus foundation

- status: done
- priority: high
- target_files:
  - `scripts/main.gd`
  - `scripts/core/settings_manager.gd`
  - `scripts/dev/settings_check.gd`
- result:
  - タイトルの仮 Config notice を実設定画面へ置き換えた。
  - Master / BGM / SE 音量、windowed / fullscreen、3段階のウィンドウサイズ、標準 / 高速 / 演出なしを追加した。
  - 設定を `user://settings.json` へ保存し、起動時に適用する。
  - `BGM` / `SE` Audio Bus を実行時に保証し、0音量では mute にする。
  - 当時は音源アセットと AudioStreamPlayer は未追加だったが、2026-07-19 に45種のSEと `SePlayer` を追加済み。BGMは未収録。
- verification:
  - Config実機起動とレイアウト確認。
  - `scripts/dev/settings_check.gd`。
  - `scripts/dev/ui_phase_smoke.sh` に Config phase を追加。
  - `scripts/dev/check.sh`。
  - `git diff --check`。

### RELEASE-2026-07-29: TRUE route, runtime assets, and encounter tempo closeout

- status: done
- priority: high
- target_files:
  - `scripts/dev/simulate_run.gd`
  - `data/encounter_templates.json`
  - `data/encounter_templates_expansion.json`
  - `export_presets.cfg`
  - `scripts/dev/windows_release_check.sh`
- changes:
  - TRUE狙いの検証AIが逆流予算を超えて記憶カードを連打しないよう、予約済みの戦闘後効果を含む逆流回数を予測するようにした。
  - TRUE狙いの昼行動を、鍵の本を優先しつつ逆流値・MP・HPを評価する方式へ変更した。エンディング条件自体は変更していない。
  - 長期化していた通常4〜5体編成と一部エリート編成のHP倍率を下げ、敵個体の行動・役割・攻撃値は維持した。
  - 当初の396枚を、生成管理391枚・採用UIマップ3枚・未参照旧版2枚に分類した。さらに検証で実績アイコン10枚の未変換を検出して生成管理へ追加した。
  - 最終状態は生成管理401枚・採用UIマップ3枚・未参照旧版2枚。配布PCKは旧版2枚を除外し404枚を監査する。
- verification:
  - TRUE route smoke 10 seed: 10/10 TRUE clear。
  - targeted isolated benchmark: 通常編成 avg 6.67〜8.33 turns、エリート編成 avg 7.67 turns、loss 0。
  - Day6鍵束ボスは完成デッキ実ランを優先し、HP倍率を変更しない。
  - pixel asset verify: 401 logical paths。
  - Windows PCK / executable audit: 404 runtime pixel assets。
  - `scripts/dev/check.sh`: all checks passed。
  - `scripts/dev/pixel_landscape_qa.sh`: 27 screenshots passed。

### TEMPO-2026-08-01: Repeat-run pacing assist

- status: done
- priority: high
- target_files:
  - `scripts/main.gd`
  - `scripts/core/run_director.gd`
  - `scripts/core/save_manager.gd`
  - `scripts/core/settings_manager.gd`
- changes:
  - イベント既読IDをラン内ではなくプロフィールへ保存し、周回をまたいで判定できるようにした。
  - Loop3以降に限り、既読の1択イベントを自動処理する。未読、Loop1、初回本編のLoop2、複数選択イベントは自動決定しない。
  - モバイル系UIでは、Loop3以降の既読分岐イベントに限り選択確認を1段省略する。
  - Configに既読イベント短縮のON/OFFと演出速度「最速」(2.0x)を追加した。
  - Loop3以降は各夜の重複通常戦列を最大1つ削除する。エリート・ボス・宝箱・最終戦は維持し、通常戦で得る固定MP 3は夜開始時に補填する。
  - 実プレイ時間とフェーズ別時間をランセーブへ記録し、エンディングに総時間・戦闘・物語選択の内訳を表示する。タイトル、Config、非フォーカス時間は除外する。
  - 完走時の時間内訳、戦闘回数、エンディングをプロフィールへ最大100件保存し、Loop2とLoop3+の平均時間・平均戦闘数を終了画面で比較する。
  - ConfigにLoop2 / Loop3+の平均（サンプル数付き）と直近5周のループ・エンディング・時間・戦闘数を表示する。
- verification:
  - `repeat_run_tempo_check.gd`: Loop2・未読・複数選択の誤スキップなし、Loop3既読1択の自動処理を確認。
  - 同チェックでアクティブ時間の加算、Config中の停止、終了画面の時間書式を確認。
  - 完走履歴の保存移行、エンディング名、戦闘回数、終了画面とConfigのLoop2 / Loop3+平均、直近5周の表示を確認。
  - `settings_check.gd`: 設定移行、2.0x、周回短縮OFFの保持を確認。
  - `spec_regression.gd`: 既読履歴の保存・復元を含め全項目合格。
  - 同一5 seed実測: Loop2 avg 686.00 steps / 19.60 battles / 14.60 common、Loop3 avg 510.40 steps / 12.60 battles / 6.60 common。
  - Loop3削減率: steps 25.6%、全戦闘35.7%、通常戦54.8%。全10 run clear。
  - Loop3 route-targeted 10 seedずつ: TRUE 10/10 clear、FICTION 10/10 clear。
  - `repeat_run_tempo_report.sh` を追加し、Loop3のstep 15%以上・全戦闘20%以上・通常戦35%以上の削減を回帰条件にした。
  - `scripts/dev/check.sh`: all checks passed。
