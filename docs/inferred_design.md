# 実装メモ

この文書は初期データ取り込み時点の実装メモ。現在の正規仕様は `README.md` と `docs/DATA_SCHEMA.md` を優先する。

## 新しい一次資料
- `/Users/tozawa/Downloads/memory_night_pack.zip`

この ZIP には以下が含まれていた。
- `data/cards.json`, `data/curses.json`
- `data/events_day.json`, `data/events_night.json`
- `data/day_schedule.json`
- `data/enemies.json`, `data/bosses.json`
- `data/backflow_events.json`
- `data/ending_rules.json`, `data/ending_texts.json`
- `docs/ED_*.txt`

## そこから確定できたこと
- 昼は 2 行動制で、重複行動なし
- 夜は `day_schedule.night_templates` で進行
- `E?` は危険候補列。専用確認フェーズはなく、選んだノードからエリート / 戦闘 / 夜イベント / 小休止へ直接入る
- FINAL 前に `見る / 閉じる` を選ぶ
- BF/逆流値と逆流イベントが存在する
- ボス後に `seal / touch / write` の記憶選択がある
- ループ前提の複数エンディングがある

## 今回 Godot 側へ反映したもの
- JSON を読む `DataStore`
- 固定昼イベント、昼行動イベント、夜イベント
- 開始デッキとカード報酬のデータ化
- BF/逆流値、簡易逆流、FINAL 分岐、エンディング判定
- title の tutorial yes/no
- 読書の都度選択と残り回数表示
- 選択肢効果の事前表示とカード tooltip
- save `profile/run/meta` と ending 到達履歴 / 統計

## まだ未反映の要素
- 完全なカード効果解釈
- 本番の敵 AI / ステータス処理
- 画像素材や演出
