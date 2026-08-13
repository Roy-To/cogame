# Run History Service Design

## Problem and intended outcome

完走履歴の平均・モード別集計が `scripts/core/run_director.gd` と `scripts/main.gd` に重複している。クリア扱いの Ending ID、tutorial 除外、旧履歴の未計測 Retire の扱いが将来片方だけ変更される危険がある。

履歴集計を副作用のない専用サービスへ一本化し、`RunDirector` の既存公開APIと現在の表示を維持する。

## Current behavior and relevant code paths

- `RunDirector.run_history_average()` が Loop group の時間・戦闘数を集計する。
- `RunDirector.run_history_mode_summary()` が本編のモード別クリア率・Retire平均を集計する。
- `main.gd` は Config が非セッションのプロフィール履歴も扱えるよう、上記とほぼ同じ処理を別実装している。
- `repeat_run_tempo_check.gd` と `spec_regression.gd` が表示およびDirector公開APIを検証している。

## Scope

1. `RunHistoryService` を追加し、任意の履歴配列に対する group average と mode summary を提供する。
2. クリアEnding分類、tutorial除外、モード正規化、未計測Retire除外をサービス内の単一実装にする。
3. `RunDirector` は既存メソッドを互換facadeとして残し、サービスへ委譲する。
4. `main.gd` の重複集計helperを削除し、同じサービスをプロフィール履歴にも使用する。
5. phase boundary検査と専用サービス検査を追加する。

## Non-goals

- 履歴保存形式、最大100件、save version、表示文言、レイアウトの変更。
- クリア条件、難易度、Ending分類の変更。
- 履歴の外部送信や分析基盤の追加。

## Proposed design

`scripts/core/run_history_service.gd` は `RefCounted` とし、hostやNodeを持たない純粋な集計器にする。

- `average(history, group)` は現在と同じ戻り値を返す。
- `mode_summary(history, run_mode)` は現在と同じ戻り値を返す。
- 不明なmode引数はNormalへ寄せる。履歴rowのmode欠損・不正値は既存セーブ互換規則に合わせHardへ正規化する。
- 空集計は既存互換の `{ "count": 0 }` を返す。

`RunDirector` はサービスinstanceを所有し、既存の2メソッドから現在の `run_history` を渡す。`main.gd` は独立instanceへ `_run_history_entries()` の結果を渡す。

## Compatibility and error handling

- Dictionaryに欠けた値は現在と同じ既定値で読む。
- `group == "tutorial"` はモード集計から除外する。
- `retire_count < 0` または欠損は平均のsampleに含めない。
- public method名と戻り値shapeは変更しない。

## Test and verification plan

1. 専用checkでLoop平均、モード分離、tutorial除外、clear分類、legacy Retire除外、空履歴を検証する。
2. phase boundary checkでDirectorがサービスを所有することを検証する。
3. 既存のspec regressionとrepeat-run UI checkを通す。
4. `scripts/dev/check.sh`、32枚pixel landscape QA、main scene load、`git diff --check`を実行する。

## Material tradeoffs

表示文言の整形は今回サービスへ移さない。集計データとGodot UI文言を分離し、サービスをheadless検査や将来の別画面から再利用しやすく保つ。
