# Relics Audit 2026-07-07

対象: `QUEUE-003: Relics の既存 42 件だけを整理する`

## Summary

- `data/relics.json` は 42 件。
- pool 内訳は `elite` 12、`shop` 12、`boss_day2` 6、`boss_day4` 6、`boss_day6` 6。
- rarity 内訳は `common` 8、`uncommon` 8、`rare` 8、`boss` 18。
- workbook にだけある 6 件は追加しない方針を維持する。
- 2026-07-03 の小反映で、単体戦闘前提への置換と主要な説明ずれ修正は済み。
- 現時点で `QUEUE-003` として一括実装すべき安全な JSON 変更は残っていない。
- 残件は `QUEUE-006` に集約し、GPT/プレイテスト判断後に小さく実装する。

## Pool Audit

### Elite pool

- count: 12
- current status: usable
- notes:
  - common / uncommon / rare が各 4 件で、抽選プールの形は安定している。
  - `elite_hollow_eye_mask` と `elite_eternal_hourglass` は単体戦闘向けに反映済み。
  - `elite_whisper_bell` と `elite_soul_devouring_mask` は MP 経済に触るため、数値再調整はプレイテスト後でよい。

### Shop pool

- count: 12
- current status: usable, with 2 runtime gaps
- notes:
  - common / uncommon / rare が各 4 件で、抽選プールの形は安定している。
  - `shop_small_compass` の `question_no_enemy` は現ランタイムでは未使用。
  - `shop_void_pendant` の `question_bonus_positive_choices` は現ランタイムでは未使用。
  - `shop_rotten_ring`、`shop_green_phial`、`shop_golden_watch` は MP 経済に触るため、数値変更は route 到達サンプルを見てからにする。
  - `shop_silver_bell`、`shop_mist_lantern`、`shop_rusted_amulet` は 2026-07-03 に反映済み。

### Boss Day2 pool

- count: 6
- current status: usable
- notes:
  - 全件 `on_gain_effects` で `base_energy_add: 1` を持つ。
  - `boss2_ward_clock` は説明と効果が「戦闘中に最初」へ修正済み。
  - 明確な runtime gap はない。

### Boss Day4 pool

- count: 6
- current status: usable, with 1 balance overlap watch
- notes:
  - 全件 `on_gain_effects` で `base_energy_add: 1` を持つ。
  - `boss4_corridor_lantern` は単体戦闘向けに反映済み。
  - `boss6_mad_ring` は攻撃カード与ダメ +1 へ調整済み。
  - `boss6_shadow_tablet` は `boss3_moon_amulet` の上位版に近いが、削除すると boss_day4 pool が 5 件に縮む。削除ではなく、効果置換または数値維持でプレイテスト確認が妥当。
  - `boss4_attendance_pin` は MP 経済に触るため、数値変更はプレイテスト後でよい。

### Boss Day6 pool

- count: 6
- current status: usable
- notes:
  - 全件 `on_gain_effects` で `base_energy_add: 1` を持つ。
  - `boss6_cracked_handmirror` は単体戦闘向けに反映済み。
  - `boss6_void_watch` の random hand cost down はランタイム対応済み。
  - 明確な runtime gap はない。

## Runtime Gap

### `shop_small_compass`

- current desc: `夜イベントで敵が出現しなくなる。`
- current passive: `question_no_enemy`
- runtime status: not implemented
- risk:
  - 説明上は効果があるが、現状では所持しても ? マスの敵出現を止めない。
- recommendation:
  - すぐ実装せず、`QUEUE-006` で「実装 / 効果置換 / 説明変更」の判断を取る。

### `shop_void_pendant`

- current desc: `夜イベントの報酬を2回選べる（良い効果のみ）。`
- current passive: `question_bonus_positive_choices`
- runtime status: not implemented
- risk:
  - 説明上は効果があるが、現状では ? マス報酬選択に影響しない。
- recommendation:
  - すぐ実装せず、`QUEUE-006` で「実装 / 効果置換 / 説明変更」の判断を取る。

## MP Economy Watch List

以下は runtime gap ではないが、TRUE / NORMAL / FICTION の到達条件に影響するため、単独で数値変更しない。

- `elite_whisper_bell`: battle win MP +2
- `elite_soul_devouring_mask`: battle end HP +2 / MP +1
- `shop_black_diary`: day action MP +2
- `shop_rotten_ring`: day MP gain flat +5
- `shop_green_phial`: battle end MP +5
- `shop_golden_watch`: day MP gain +50%
- `boss4_attendance_pin`: battle end MP +3

Recommendation:

- route-targeted simulation と外部プレイテスト後に `QUEUE-004` / `QUEUE-006` と合わせて判断する。
- 調整する場合は、単体 relic の強弱だけでなく Final route entry の MP / 逆流値 / Distortion 分布を見る。

## Already Reflected From QUEUE-003

- `elite_hollow_eye_mask`: 敵単体に脆弱2T。
- `elite_eternal_hourglass`: ターン開始時、敵単体に3ダメージ。
- `shop_silver_bell`: shop remove cost half。
- `shop_mist_lantern`: rest heal +30%。
- `shop_rusted_amulet`: 敵単体に弱体2T。
- `boss2_ward_clock`: first hit reduction -2。
- `boss6_mad_ring`: attack damage +1。
- `boss4_corridor_lantern`: ターン開始時、敵単体に2ダメージ。
- `boss6_cracked_handmirror`: 敵単体に脆弱2T。

## Decision

`QUEUE-003` は棚卸し上、完了扱いでよい。

理由:

- 42 件の pool 構成は安定している。
- 高優先度の単体戦闘化と説明ずれ修正は反映済み。
- 残件は安全な一括 JSON 変更ではなく、仕様判断が必要な `QUEUE-006` 領域。

Next:

- `QUEUE-006` で `shop_small_compass` / `shop_void_pendant` の未使用 passive をどう扱うか決める。
- MP 経済 watch list は route-targeted simulation とプレイテスト後に扱う。
