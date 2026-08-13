# Phase Presenter Physical Split Design

## Goal

`scripts/main.gd` に集中している phase 別の表示判断を、phase group ごとの Presenter へ物理分離する。ゲーム進行、保存形式、コマンド名、表示文言は変更しない。

## Current state

- `PhaseRegistry` が phase の group と surface を定義している。
- `PhaseCommandBus` が UI command から `RunDirector` への実行境界を提供している。
- しかし action DTO の組み立て、本文、補助文言は `main.gd` の大きな `match state.phase` に残っている。
- そのため phase の追加や変更が巨大 UI root の編集を要求し、phase 単位の所有権がコード配置に反映されていない。

## Design

### Action Presenter boundary

`scripts/ui/presenters/phase_action_presenter.gd` を単一入口とし、表示責務が近い phase owner ごとに次の Presenter へ委譲する。全登録 phase が owner を持つことは `PhaseRegistry` を使った契約検査で保証する。

- story: event, final_choice, memory_choice, ended
- day: day, shop
- route: night_map, rest
- battle: battle
- reward: card_reward, relic_reward, card_delete, card_upgrade

各 Presenter は既存と同一の action Dictionary を返す。Dictionary のキーと command 名は互換性契約として維持する。既存 helper は段階移行中の host adapter として利用し、ゲーム進行は呼ばない。

### Copy Presenter boundary

phase title、scene detail、action hint を `phase_copy_presenter.gd` に移す。story pagination の状態管理と Node 描画は `main.gd` に残し、Presenter は表示用の文字列だけを返す。

### Root responsibility

`main.gd` は Node の所有、入力、animation、Presenter 出力の render に限定する。

### Director service boundary

副作用のまとまりが明確な shop と reward/memory choice を、それぞれ `ShopService` と `RewardService` へ移す。`RunDirector` の既存 public method は互換 facade として残し、既存 UI、test、save load の呼び出し面を変更しない。Service は `WeakRef` で director に bind し、循環参照を作らない。

## Verification

- 全登録 phase が action Presenter の owner を持つことを境界検査で保証する。
- 未知 phase は空 action と既定 copy に安全にフォールバックする。
- 既存の phase、story pagination、gamepad、screenshot、simulation 検査をすべて通す。
- `main.gd` の phase action switch が薄い委譲へ置き換わっていることを確認する。

## Non-goals

- 表示文言や UI レイアウトの変更
- gameplay rule、RNG、save data の変更
- battle engine、event/day progression を含む `RunDirector` の全面書き換え
