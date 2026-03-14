# CoGame

Godot 4 用のプロトタイプです。

## 今回の更新
- `/Users/tozawa/Downloads/memory_night_pack.zip` の `data/` と `docs/` を取り込み
- JSON 駆動の進行に変更
- 昼 2 行動、夜テンプレート、BF/ST、逆流、ボスメモリ選択、エンディング判定を追加

## 含まれるもの
- `project.godot`: プロジェクト設定
- `scenes/main.tscn`: メインシーン
- `scripts/main.gd`: UI と入力の制御
- `scripts/core/data_store.gd`: JSON データ読込
- `scripts/core/run_state.gd`: 周回状態
- `scripts/core/run_director.gd`: ゲーム進行ロジック
- `data/*.json`: ZIP から取り込んだゲームデータ
- `docs/ED_*.txt`: エンディング本文
- `docs/GAME_SPEC.md`: 人間向け仕様メモ
- `docs/DATA_SCHEMA.md`: 効果 DSL メモ

## 現在できること
- Day ごとの固定イベント表示
- 昼の 2 行動制
- `walk / nap / chores / shop / book` の昼イベント
- `day_schedule.json` に基づく夜ルート進行
- `C / ? / E? / BOSS / FINAL` ノードの簡易処理
- `cards.json` / `curses.json` ベースの開始デッキと報酬
- `backflow_events.json` ベースの BF/ST と逆流予兆
- `bosses.json` ベースのボスメモリ選択
- `ending_rules.json` / `ending_texts.json` ベースのエンディング表示

## まだ簡略化している部分
- 実際のターン制カードバトル
- セーブ / ロード
- UI 演出、立ち絵、マップ分岐表示の強化
- データ DSL の完全対応

## 次の有力候補
1. バトルを実カード戦闘に置き換える
2. BF/ST と逆流の適用タイミングをさらに厳密化する
3. ループ進行をセーブ対応にする
