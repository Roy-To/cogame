# 旧フォルダから推測した仕様

参照元: `/Users/tozawa/Desktop/game`

## 推測できた中核ループ
- 昼パートと夜パートの二層構造
- 昼は `walk / reading / nap / shop` の4行動
- 夜は `? / rest / normal / elite / boss` ノードを進行
- 敗北時は `AP+50` を与えて Day に戻す
- Day3 と Day6 のボス報酬は `Energy +1` を必ず含む
- Day7 は特別扱いで、ボス報酬が無い最終区切り

## 旧コードとの対応
- `src/services/DayActionsService.ts`
  - 散歩のランダム効果
  - 昼寝の MP 増加
  - 読書 / ショップへの橋渡し
- `src/hooks/WireDayNightBridges.ts`
  - 散歩バフを夜開始時に消費
  - 読書3冊で `PEACE`
  - 睡眠は Day4 以降かつ1周回1回
- `src/hooks/WireNightMapBranches.ts`
  - 夜ノード種別ごとの分岐
- `src/ui/night/RestBinder.ts`
  - 回復30% / 削除 / カード3択 / 睡眠
- `src/ui/night/QuestionBridge.ts`
  - `?` イベントから MP/HP/レリック/カード/敵襲/ワープ

## Godot 側への置き換え方針
- EventBus ベースの疎結合配線は、まず `RunDirector` に集約
- 画面は 1 シーンでまとめ、後から `DayScene` / `NightScene` / `CombatScene` に分割
- `GameState` 相当は `RunState`
- カードやレリックは今は辞書データ、後で `Resource` 化
- 旧フォルダに無かったテキスト・カード詳細は仮置き

## 旧フォルダだけでは確定できないもの
- 主人公固有名、学校や家庭など昼パートの詳細設定
- 本来のカード一覧と効果
- 本番 UI デザイン
- 戦闘の完全ルール

このため、今回の Godot 版は「仕様復元用のプロトタイプ」として実装している。
