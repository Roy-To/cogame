# Normal の戦闘テンポ調整（2026-12-13）

本編 Normal の Day2 ボス編成に限り、HP に 0.95 倍の補正を追加した。編成と各敵の係数を適用して四捨五入した後、既存の Normal 補正（0.85 倍、切り上げ）を適用する。たとえば基礎 HP 100、他の編成係数が等倍の場合は 85 から 81 になる。チュートリアル、Hard、開始済みの戦闘、攻撃力、報酬、エンディング条件は維持する。

## 測定

Godot 4.6 で Loop2 のシード 101、202、303、404、505、606、707、808、909、1010 を各条件で比較した。手数はシミュレーターの `steps`、1戦の平均は総戦闘ターン数を総戦闘数で割った値。自動操作の結果であり、実際のプレイヤーのクリア率や所要時間は未測定。

`beginner` の調整前 Normal では Day2 ボスが平均24.5ターンかかっていた。Day4 ボスは16.1、Day6 ボスは11.8で、最初のボス戦が最も長かった。Day2 はまだボスレリックがなく、後半と同じ火力を出しにくい。そこで他の日や通常戦を変えず、最初のボス戦だけで3種類の係数を試した。

| 操作 | モード | 追加係数 | Day2 ボス平均ターン | 1戦の平均ターン | 平均手数 | クリア |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| beginner | Normal | 1.00 | 24.5 | 10.38 | 852.6 | 9/10 |
| beginner | Normal | **0.95** | **22.6** | **9.19** | **771.4** | **10/10** |
| beginner | Normal | 0.90 | 21.1 | 10.20 | 838.0 | 10/10 |
| beginner | Normal | 0.80 | 19.3 | 10.78 | 905.4 | 10/10 |
| beginner | Hard | 1.00 | 26.8 | 10.27 | 942.1 | 10/10 |
| optimal | Normal | 1.00 | 13.6 | 6.06 | 525.2 | 10/10 |
| optimal | Normal | **0.95** | **12.9** | **5.94** | **520.9** | **10/10** |
| optimal | Normal | 0.90 | 12.3 | 5.93 | 523.6 | 10/10 |
| optimal | Normal | 0.80 | 10.8 | 6.05 | 533.0 | 10/10 |
| optimal | Hard | 1.00 | 16.3 | 7.12 | 623.0 | 10/10 |

0.95 は試した中で最小の変更で、両方の操作方針で初回ボス戦と総手数が短縮された。戦闘が終わるターンが変わると、以降の乱数消費や報酬・デッキも変わり得る。HP の減少幅と周回全体の手数は比例しなかった。初回調査と同じ3シードだけでは、調整後も `beginner` の1戦平均は Normal 10.02、Hard 8.53 となり、一部の周回では逆転が残る。

## 別シードでの確認

係数選定に使わなかった 1111 から 2020 までの 101 刻みの10シードで、`beginner` の Normal 平均手数は 888.6 から 847.8 に、Day2 ボス平均ターンは 25.7 から 23.6 に短縮した。調整前後とも全10周でクリアした。

| 全20シードの beginner | Day2 ボス平均ターン | 1戦の平均ターン | 平均手数 | クリア |
| --- | ---: | ---: | ---: | ---: |
| Normal 調整前 | 25.1 | 10.50 | 870.6 | 19/20 |
| Normal 調整後 | 23.1 | 9.68 | 809.6 | 20/20 |
| Hard | 27.95 | 11.28 | 1015.65 | 19/20 |

## 再計測

`scripts/dev/run_mode_tempo_report.sh` の末尾に `avg_day2_boss_turns` を追加した。対象戦に到達した周回だけで平均し、該当しない場合は `n/a` を表示する。

```bash
(
  set -eu
  ROOT_DIR="$PWD"
  GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
  export GODOT_BIN
  source scripts/dev/isolated_home.sh
  trap 'rm -rf "$COGAME_TEST_HOME"' EXIT
  "$GODOT_BIN" --headless --path . -s res://scripts/dev/verify_test_home.gd
  export COGAME_RUN_MODE_SEEDS="101 202 303 404 505 606 707 808 909 1010"
  for profile in beginner optimal; do
    COGAME_SIM_AI_PROFILE="$profile" scripts/dev/run_mode_tempo_report.sh
  done
)
```
