# CoGame

Godot 4 用のプロトタイプです。

## 今回の更新
- `/Users/tozawa/Downloads/memory_night_pack.zip` の `data/` と `docs/` を取り込み
- JSON 駆動の進行に変更
- 昼 2 行動、夜テンプレート、ST 発火型の逆流、ボスメモリ選択、ラスボス分岐、エンディング判定を追加
- 実カード戦闘と自動保存を追加

## 含まれるもの
- `project.godot`: プロジェクト設定
- `scenes/main.tscn`: メインシーン
- `scripts/main.gd`: UI と入力の制御
- `scripts/core/data_store.gd`: JSON データ読込
- `scripts/core/save_manager.gd`: 保存 / 読込
- `scripts/core/run_state.gd`: 周回状態
- `scripts/core/run_director.gd`: ゲーム進行ロジック
- `scripts/dev/simulate_run.gd`: 1 周自動検証
- `scripts/dev/spec_regression.gd`: 仕様境界値の回帰検証
- `data/*.json`: ZIP から取り込んだゲームデータ
- `docs/ED_*.txt`: エンディング本文
- `docs/GAME_SPEC.md`: 人間向け仕様メモ
- `docs/DATA_SCHEMA.md`: 効果 DSL メモ

## 現在できること
- Day ごとの固定イベント表示
- 昼の 2 行動制
- `walk / nap / chores / shop / book` の昼イベント
- `day_schedule.json` に基づく夜ルート進行
- `C / ? / E? / BOSS / FINAL` ノード進行
  - `E?` は確認フェーズを挟まず、危険候補列としてエリート / 戦闘 / 夜イベント / 小休止へ直接接続
- タイトル画面と 3 スロットのセーブ導線
  - 新規開始時にチュートリアルをプレイするか選べる
  - チュートリアルありの場合のみ Loop1 の病院ルート固定
- 手札 / ドロー / 捨て札 / エナジーを持つターン制カード戦闘
- ステータスバー、ルート表示、ログ、戦闘意図を分けた UI
- `cards.json` / `curses.json` の `effects`, `on_draw_effects`, `battle_start_effects`, `end_turn_effects` の一部反映
- `cards.json` / `curses.json` ベースの開始デッキと報酬
- 追加カード、追加敵、追加昼イベント、追加夜イベント
- `backflow_events.json` ベースの ST 発火型逆流と Day 別の逆流テーブル
- 逆流の強制イベント / 敵歪みキューの保存と復帰
- `seal / touch / write` のボスメモリ選択
  - `data/memory_choices.json` で Day2 / Day4 / Day6 の文言と効果を管理
  - `seal`: ST -20、MP +5
  - `touch`: ST +45、MP +15、Touch +1、Distortion +1
  - `write`: ST +15、MP +10、Distortion +3
- 3回読了型の読書進行
  - 読書行動のたびに読む本を選べる
  - 読書コマンド上で各本の残り読書回数を表示
  - 毎回 MP +2
  - `book_key` 読了で `run_book_key_complete` を立て、TRUE 条件に使用
- `data/fixed_day_night_events.json` による昼開始 / 夜開始の固定イベント
  - 1日につき昼1件、夜1件を再生
  - Loop1 / Loop2+ の本文差分に対応
- 高価格版ショップ経済
  - カード 12 / 18 MP、削除 15 MP、強化 10 MP、レリック 20 / 30 / 40 MP
- イベント選択肢はラベル上に主な効果を事前表示
- カード報酬とショップのカード候補は tooltip でカード効果を確認可能
- 内部パラメータ `Distortion` と ST によるラスボス分岐 / 逆流管理
- Day7 の `TRUE / NORMAL / 虚構 / BAD1 / BAD2` 分岐
- FINAL 敗北時はリタイア処理せず、ルート専用EDへ直行
- 勝敗 / 即時終了を含む 9 種エンディング
- `ending_rules.json` / `ending_texts.json` ベースのエンディング表示
- `user://saves/slot_1.json` などへの自動保存
  - 保存 JSON は `version / slot_id / profile / run / meta` 構造
  - `profile` には `tutorial_cleared`, `seen_endings`, `statistics` も保持
  - 旧 `state` ベース save と旧 `user://run_save.json` は migration して読込

## まだ簡略化している部分
- UI 演出、立ち絵、マップ分岐表示の強化
- データ DSL の完全対応
- 複数敵や対象選択を前提にした戦闘拡張

## 次の有力候補
1. セーブスロットとリセット導線を追加する
2. 対象選択付きカードと複数敵戦闘へ拡張する
3. 昼イベントと夜イベントの演出を UI に載せる
