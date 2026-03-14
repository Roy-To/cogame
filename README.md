# CoGame

Godot 4 用のプロトタイプです。

## 今回の方針
- `/Users/tozawa/Desktop/game` の TypeScript 断片から仕様を復元
- Godot / GDScript に寄せた単一シーンのプレイアブル雛形を構築
- 昼パート、夜パート、7日進行、カード報酬、休憩所、簡易ボス報酬を先に再現

## 含まれるもの
- `project.godot`: プロジェクト設定
- `scenes/main.tscn`: メインシーン
- `scripts/main.gd`: UI と入力の制御
- `scripts/core/run_state.gd`: 周回状態
- `scripts/core/run_director.gd`: ゲーム進行ロジック
- `scripts/data/card_library.gd`: 仮カードデータ
- `docs/inferred_design.md`: 旧フォルダから推測した仕様メモ

## 復元した仕様
- 昼パートの行動: 散歩 / 読書 / 昼寝 / 夢日記ショップ
- 夜パートのノード: `?` / `rest` / `normal` / `elite` / `boss`
- 休憩所の選択肢: 回復30% / カード削除 / カード3択 / 睡眠
- Day3 / Day6 のボス報酬で Energy +1
- Day7 終了
- 敗北時は AP +50 で翌日に持ち越し

## 未実装または簡略化している部分
- 実際のターン制カードバトル
- 本格的なマップ分岐
- キャラ立ち絵、アニメーション、セーブ
- 元フォルダに存在しなかった詳細カードデータ、イベント本文、シナリオ分岐

## 次の有力候補
1. 戦闘を本物のデッキビルド式にする
2. 昼パートを選択肢イベント画面にする
3. 夜マップを Slay the Spire 風の分岐マップにする
