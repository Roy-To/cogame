# CoGame

Godot 4 用のプロトタイプです。

画像・音声・フォントは Git LFS で管理する。初回取得前に `git lfs install` を実行する。

開発再開時の調査結果と次の候補は [開発レビュー](docs/DEVELOPMENT_REVIEW_2026-12-13.md) を参照。

## ゲームの構成

昼に2回行動し、夜は分岐するマップを進んでカードで戦う。逆流の累計やボス戦後の記憶の選択が結末に影響する。ゲーム進行は JSON データで定義し、行動後に自動保存する。

## 含まれるもの
- `project.godot`: プロジェクト設定
- `scenes/main.tscn`: メインシーン
- `scripts/main.gd` がメインシーンとゲーム進行を接続
- `scripts/ui/builders/` が画面を組み立て、`scripts/ui/layout/` が画面サイズに合わせて配置を調整
- `scripts/ui/game_input_router.gd` がダイアログとゲーム中の入力を振り分け
- `scripts/core/data_store.gd`: JSON データ読込
- `scripts/core/save_manager.gd`: 保存 / 読込
- `scripts/core/run_state.gd`: 周回状態
- `scripts/core/run_director.gd`: ゲーム進行ロジック
- `scripts/dev/simulate_run.gd`: 1 周自動検証
- `scripts/dev/spec_regression.gd`: 仕様境界値の回帰検証
- `scripts/dev/encounter_template_report.sh`: encounter template 別の戦闘ターン / 被ダメ / 敗北率レポート
- `data/*.json`: `memory_night_pack.zip` を元にしたゲームデータ
- `docs/ED_*.txt`: エンディング本文
- `docs/GAME_SPEC.md`: 人間向け仕様メモ
- `docs/DATA_SCHEMA.md`: 効果 DSL メモ

## 現在できること
- Day ごとの固定イベント表示
- 昼夜の選択肢でレリックと上限を反映したHP・MP・逆流値の変化、逆流予約、不意打ちの確率や回避を確認できる。読書では進み具合と読了報酬を表示
- 通常の横画面では本文をスクロールしても選択肢が下部に残る。昼行動と戦闘後の報酬は記録欄より先に表示
- 昼の 2 行動制
- `walk / nap / chores / shop / book` の昼イベント
- `day_schedule.json` に基づく夜ルート進行
- `C / ? / E? / CHEST / BOSS / FINAL` ノード進行
  - 夜マップの候補にカーソルやフォーカスを合わせると、次の行き先とその先の到達候補数を表示。ピクセル版と縦画面は直近の道を金色、その先を水色で強調
  - 夜マップを再開したときや報酬から戻ったときに進める地点を表示。縦画面ではホイールで上下に移動でき、画面を回転しても選択中の地点を維持。フォーカス中の地点が画面外にあるときは、最初の決定操作で位置を確認できる
  - 最初の列は全候補から選択可能。以降は一部の道だけが接続され、先のマスから逆算して入口を選ぶ疎なルート構造
  - 中間マスは行き止まりにせず、宝箱 / ボス / 最終扉には直前の全ルートから合流可能
  - `E?` は確認フェーズを挟まず、危険候補列としてエリート / 戦闘 / 夜イベント / 小休止へ直接接続
  - Day1 / 3 / 5 は既存ルート終端の後に宝箱が追加され、レリック3択を1つ獲得
- タイトル画面から使えるセーブは 1 スロット
  - 方向キー・パッドでタイトルと設定を操作可能。再開できるときは Continue を、進行を置き換える確認ではキャンセルを最初に選択
  - Esc / B で難易度・実績・設定から戻る。設定は「保存して閉じる」で反映し、Esc / B では変更を破棄。チュートリアルの案内は OK で閉じる
  - New Game 時に `Normal（推奨）` / `Hard` を選択。Normal は物語・ボス・宝箱を維持した短い夜ルートかつ本編の敵HPを基本15%軽減（Day2のボス編成はさらに5%軽減）、Hard は敵の攻撃が10%強く、夜の減少HPを25%翌日に持ち越す高難度フルルート
  - New Game はラン進行だけを初期化し、チュートリアル完走などのプロフィール記録を保持
  - チュートリアル完走後の New Game は本編ルールの Loop2 から開始
  - 未完走中は Config のロック解除で本編へ移行でき、完走または解除後は Config からチュートリアルを再プレイ可能
  - チュートリアルありの場合のみ Loop1 の病院ルート固定
- Config 画面
  - Master / BGM / SE 音量、表示モード、ウィンドウサイズ、演出速度、文字倍率、高コントラスト、演出軽減、既読イベント短縮を設定可能
  - 周回短縮は Loop3 以降で既読1択イベントを自動処理し、既読の分岐選択は確認を1段省略。Loop1〜2と未読イベントは通常表示
  - Normal の Loop2 は基礎夜ルートを使用し、Hard の Loop2 は各夜に追加候補列を持つ。Loop3 以降は両モードとも、ボス・エリート・宝箱を維持しつつ重複する通常戦列を各夜最大1つ省略。失う通常戦MPは自動補填
  - ラン中のフォーカスされた実プレイ時間をフェーズ別に保存し、エンディングで総時間・戦闘時間・物語選択時間を表示
  - 完走履歴を最大100件保持し、Normal / Hard別の本編クリア率・平均Retire数と、Loop2 / Loop3以降の平均時間・平均戦闘数を比較。Configでは各集計と直近5周をいつでも確認可能
  - 選択モードをランセーブ・タイトル要約・完走履歴へ保存し、Continueでは再選択せず復元
  - `user://settings.json` に保存し、セーブスロットとは独立して起動時に反映
  - BGM / SE Audio Bus は接続済み
  - 45種のSE音源とシーン別再生処理を収録
  - タイトル / 昼 / 夜 / 通常戦 / エリート / ボス / 最終戦 / ED のBGM切替とクロスフェード基盤を収録。実音源は `data/bgm_tracks.json` の空パスへ後から割り当てる
  - Config の「診断ZIPを出力」から、保存データ・本文・端末識別子を含まない動作環境、集計値、直近64操作の診断ファイルを作成可能
- 手札 / ドロー / 捨て札 / エナジーを持つターン制カード戦闘
  - 通常の横画面では手札とターン終了を下部に固定。手札は1段5枚で、6枚目からは下の段に移動する。カードの効果全文を右欄に表示
  - 縦画面の手札は最大2段。タップでカードを拡大し、説明欄からでも敵や画面下の自分欄へドラッグして使用できる。拡大中に外側をタップすると閉じる。ドラッグ中に画面を回転したりデッキを開いたりすると操作を取り消す
  - 矢印キー / 方向パッドで手札を移動し、Q・E / LB・RBで敵を切り替える。Enter / Aで決定、T / Yでターン終了。使えるカードがない場合はターン終了を選択
  - カード拡大・ドラッグ・通常画面のマウスオーバー・キーボードやパッドのフォーカスで、与ダメージ、防御、残りEN、逆流値を表示。「そのまま終了」と「使って終了」のHP・逆流を比較できる
  - カード使用直後の残りHP・防御・撃破と、弱体・脆弱の変化を敵ごとに予測。撃破後に別の敵へ移る効果は移動先に表示し、ランダム攻撃は合計の目安を表示
  - 敵の行動欄には、このままターンを終了した場合の補正後の攻撃・防御を表示。攻撃は自分の防御で吸収する前の合計で、詳細には吸収量と基本値も表示。次の手札が封鎖される場合は上限枚数を予告し、抽選対象は伏せる
  - カード選択中は、敵ごとに防御後のダメージの変化を「被ダメ 3→0」のように表示。撃破で行動しなくなる敵と、ガードで生き残ると行動する敵も確認できる。対象を変えると追従し、選択を外すと元の行動表示に戻る
  - 山札の順番は伏せたまま、ドローによって結果が変わり得るときは「引く札で変動」と表示
  - 記憶カードの戦闘後コストをカードに表示。勝利が確定する場合は、使用済みのカードも含めて報酬前の逆流値と次戦の予約回数を表示
  - 勝利・逃走・敗北時の戦闘後効果で逆流値が100に達するたび、累計に1回加え、昼イベントと同じく次戦の開始時に抽選。予約はセーブに残り、周回終了時に解消
  - 縦画面でも逆流の予約回数と累計の危険度を同時に確認できる。複数回の抽選が重なると、発動回数と効果ごとの合計をまとめて表示。再開時に解決済みの通知は出さない
  - ターン終了時の敵の攻撃合計・防げる量・残りHP・敵の防御増加・逆流値を表示。致死時は「危険」、逆流などの抽選を含む場合は「目安」と表示
- `encounter_templates.json` による複数敵戦闘
  - 通常戦 / エリート戦はテンプレート抽選で敵グループを開始
  - `target / all_enemies / front_enemy / same_row / back_enemy / lowest_hp_enemy / highest_attack_enemy / random_enemy` の対象ルールに対応
  - 複数敵の HP / Block / 状態 / 行動順 / 選択対象を保存復帰
- ステータスバー、ルート表示、ログ、戦闘意図を分けた UI
- `cards.json` / `curses.json` の `effects`, `on_draw_effects`, `battle_start_effects`, `end_turn_effects` の一部反映
- `cards.json` / `curses.json` ベースの開始デッキと報酬
- 追加カード、追加敵、追加昼イベント、追加夜イベント
- `backflow_events.json` ベースの逆流値発火型逆流と Day 別の逆流テーブル
- 逆流の強制イベント / 敵歪みキューの保存と復帰
- 本編の逆流累計を `安定 0–7 / 注意 8–14 / 危険 15–24 / 臨界 25+` で常時表示し、境界の1回前では次段階を警告
- `seal / touch / write` のボスメモリ選択
  - `data/memory_choices.json` で Day2 / Day4 / Day6 の文言と効果を管理
  - `seal`: 逆流値 -20、MP +5
  - `touch`: 逆流値 +45、MP +15、Touch +1、Distortion +1
  - `write`: 逆流値 +15、MP +10、Distortion +3
- 2回読了型の読書進行
  - 読書行動のたびに読む本を選べる
  - 読書コマンド上で各本の残り読書回数を表示
  - 毎回 MP +2
  - `book_key` 読了で `run_book_key_complete` を立て、TRUE 条件に使用
- `data/fixed_day_night_events.json` による昼開始 / 夜開始の固定イベント
  - 1日につき昼1件、夜1件を再生
  - Loop1 / Loop2+ の本文差分に対応
- 高価格版ショップ経済
  - カード 12 / 18 MP、削除 15 MP、強化 10 MP、レリック 20 / 30 / 40 MP
  - ショップとエリートは通常12 / アンコモン10 / レア8の共有レリックプールを使用し、入手先ごとに排出率が異なる
  - 購入前にカードとデッキの比較、レリックの効果、購入後の残りMPを確認可能。強化を中止すると支払ったMPが戻る
- デッキは種類・コストごとに枚数を集計し、条件の併用や解除に対応。Dキー / パッドのXで開き、方向キーで移動、Enter / Aで拡大、Esc / Bで戻る
  - 縦画面のデッキと戦闘中の山札・捨て札・廃棄札は、カードをコスト別に並べて上下にスクロール。絞り込みや拡大中に画面を回転しても選んだカードを維持し、押下中の強化・削除は取り消す
- 小休止では上限込みのHP変化、削除対象数、ボーナス込みの報酬候補数を表示。削除の中止・補充の見送りでも小休止が終了する
- ボス・エリート・宝箱のレリックは取得前に効果と基礎EN・HPなどの変化を確認できる。選び直しても抽選・保存は発生しない
- 記憶の選択肢でMP・逆流値・逆流予約・危険度の変化を表示。記憶に触れるときは獲得カードと呪いの枚数も表示。チュートリアルでは危険度を伏せる
- 物語の「全文表示」と選択を分け、ピクセル横画面と縦画面で確認中にEsc / Bを押すと選び直せる
- カード報酬を拡大すると、同名・同種・同コストの取得前後の枚数、強化済みの内訳、関連するパワーや残りENで組み合わせられるカード枚数を表示
- 縦画面では候補数と空きスペースに合わせてカードを並べ、「見送る」を下部に表示。比較中に画面を回転しても選んだカードを維持し、戻ると同じ候補から選び直せる
- カード報酬とショップのカード候補は tooltip でカード効果を確認可能
- 縦画面のショップはカードの価格を2列で表示。削除・強化・レリックを含めて上下にスクロールできる。カードとレリックはタップで詳細と購入後のMPを確認してから購入
- 縦画面の休憩・レリック・ショップではスワイプやタッチ中断で決定せず、画面外の選択肢への最初の決定キーは表示だけを行う
- 内部パラメータ `Distortion` と逆流値によるラスボス分岐 / 逆流管理
- Day6 の夜が終わると本編のルートを判定。敗北時もペナルティを反映し、RetireやMPによる即時終了を免れれば同じ判定を行う。TRUE / 虚構は Day7 へ進み、NORMAL はその場で完結。指定の三冊を読了し、歪み12以上・累計逆流25回以上で隠し結末
- FINAL 敗北時はリタイア処理せず、ルート専用EDへ直行
- 勝敗 / 即時終了を含む 10 種エンディング
- `ending_rules.json` / `ending_texts.json` ベースのエンディング表示
- `user://saves/slot_1.json` などへの自動保存
  - 前世代を `.bak` に保持し、primary JSON 破損時は自動復旧
  - 保存 JSON は `version / slot_id / profile / run / meta` 構造
  - `profile` には `tutorial_cleared`, `seen_endings`, `statistics` も保持
  - 旧 `state` ベース save と旧 `user://run_save.json` は migration して読込

## 開発検証

`scripts/dev/check.sh`、`scripts/dev/ui_phase_smoke.sh`、`scripts/dev/pixel_landscape_qa.sh` は一時ディレクトリ内に保存先を分け、Godot の実際の保存先を確認してから実行する。画面撮影には描画可能な環境が必要。

- `scripts/dev/check.sh`: データ契約、全カード / 全レリック実行、保存復帰、ルート smoke
- `scripts/dev/performance_budget_check.gd`: day / event / night map / battle のUI更新時間、Node・Object・Resource数、メモリ予算を検証し `outputs/performance_report.json` を生成
- `scripts/dev/build_pixel_assets.py`: 全ランタイム画像を用途別の限定色ピクセル素材へ再生成・検証
- `scripts/dev/pixel_landscape_qa.sh`: 1280×720の全15フェーズと戦闘境界ケースを撮影・回帰確認
- `scripts/dev/windows_release_check.sh`: Windows設定、同梱素材、PCK、ライセンス、実行ファイルを検証
- `scripts/dev/repeat_run_tempo_report.sh`: 同一seedのLoop2/3を比較し、実行時間・操作step・戦闘数・通常戦数を集計
- `scripts/dev/run_mode_tempo_report.sh`: 同一seedのNormal/HardをAI傾向別に比較し、操作step・戦闘数・1戦あたりターン・Retire・最終MP・デッキ・レリックを集計
- `scripts/dev/package_windows_release.sh`: EXE・ライセンス・第三者表記を配布用ZIPへまとめ、SHA-256を生成
- `scripts/dev/ai_content_report.sh`: AI プロファイル別勝率、デッキ傾向、カード / レリック取得率
- `scripts/dev/special_behavior_report.sh`: 敵 special 別ターン数、被ダメ、発動ログ、敗北率
- `scripts/dev/route_margin_report.sh`: ルート条件の到達余裕度
- `scripts/dev/long_run_report.sh`: 100 seed 以上の長時間勝率検証
- `scripts/dev/content_meta_report.sh`: カード提示/取得/使用/強化、パワー発動ターン、レリック所持/パワー連携発動量を集計
- `scripts/dev/build_web_assets.mjs`: 原本画像を保持したまま、Web版専用の縮小 WebP と再変換を防ぐ `importer="keep"` の設定を `assets_web/images/` と `assets_web/generated/` に生成

## Windows リリース候補

Windows版は1280×720横画面・`pixel_art_prototype`有効・x86-64・PCK埋め込みで書き出す。Godot 4.6のWindows export template導入後、次のコマンドで検査と実ビルドをまとめて実行できる。

```bash
COGAME_WINDOWS_EXPORT=1 scripts/dev/windows_release_check.sh
```

成果物は `build/windows/CoGame.exe`。同じフォルダの `THIRD_PARTY_NOTICES.txt` と `licenses/` を一緒に配布する。

配布ZIPは次で作成する。

```bash
scripts/dev/package_windows_release.sh
```

Web／Windowsの配布ZIPを作成した後、SPDX 2.3 SBOM、source revision付きmanifest、統合SHA-256を生成する。

```bash
python3 scripts/dev/generate_release_metadata.py \
  --release-dir build/releases \
  --artifact build/releases/CoGame-Windows-x86_64-pixel.zip \
  --artifact build/releases/CoGame-Web-trial-YYYYMMDD.zip \
  --artifact build/releases/CoGame-Web-trial-YYYYMMDD-itch.zip \
  --source-repository https://github.com/OWNER/REPOSITORY \
  --source-revision "$(git rev-parse HEAD)" \
  --windows-executable build/windows/CoGame.exe
```

Windows実行ファイルのAuthenticode証明書テーブル有無は `python3 scripts/dev/windows_signature_check.py build/windows/CoGame.exe` で確認できる。証明書を用意した正式リリースでは `COGAME_WINDOWS_REQUIRE_CERTIFICATE_TABLE=1` を指定するとテーブル未付与を拒否する。この検査は署名者・タイムスタンプの暗号学的検証ではないため、署名導入時にはWindows SDKの `signtool verify /pa` も追加する。GitHub artifact attestationが生成された成果物は `gh attestation verify PATH -R OWNER/REPOSITORY` で検証する。

GitHub上の正式公開は `vMAJOR.MINOR.PATCH` タグで `.github/workflows/release.yml` を起動する。タグのcommitが `main` の系譜にあることを確認した後、バージョン入りのWeb／Windows ZIP、SPDX SBOM、manifest、統合SHA-256をGitHub Releaseへ添付する。workflowの手動実行は同じ成果物を14日間のActions artifactとして生成するだけで、Releaseは公開しない。現在のWindows実行ファイルはAuthenticode未署名であり、公開ノートにもその旨を記載する。

## スマートフォン縦画面・Web版

`Web Mobile Test` は `web/shell.html` を使い、スマートフォンではブラウザが表示できる領域から画面端の安全領域を引いたサイズをゲームに渡す。読み込み中は進捗を表示し、通信が止まった場合は再読み込みできる。

Web版は `Web Mobile Test` プリセットで `build/web/` へ書き出した後、次で通常配布用・itch用ZIPとSHA-256を作成する。両ZIPに第三者表記とフォントのライセンスを同梱する。

```bash
scripts/dev/package_web_release.sh
```

- 通常版は ZIP 内の `web-current/` の中身を同じディレクトリに展開し、HTTPS で配信する。子ディレクトリにも置ける。itch 用 ZIP は直下に `index.html` がある。
- `.wasm` を `application/wasm` で配信し、`.pck` と音声用の `.worklet.js` 2本を含む全ファイルを同時に更新する。古い HTML と新しいゲームが混在しないようキャッシュにも注意。ブラウザの保存データは配信元ごとに分かれる。
- 公開前に iOS Safari と Android Chrome の実機で、縦持ちのまま起動、タップ、回転、アドレスバーの伸縮、タブ復帰、再読み込みからの再開を確認する。

Web版とWindows版のZIP作成時に、配布ファイル内の `data/ending_texts.json`、そこから参照する全エンディング本文、クレジットを原本と照合する。Web版ではさらに、PCK 内の画像が `assets_web/` の WebP とバイト単位で一致することを検査する。欠落や不一致があれば Git LFS の取得状態とインポート設定を確認して書き出し直す。

Chromiumで起動・Canvas描画・フレーム進行・コンソールエラーを検査し、スクリーンショットとJSONレポートを保存するには次を実行する。1280×720のほか、390×844・端末倍率3の模擬環境で安全領域、表示高さの変更、回転、タイトルのタップも検査する。
初回のみ `npm install` と `npx playwright install chromium` が必要。macOSでGoogle Chromeがある場合は自動利用する。

```bash
scripts/dev/web_runtime_smoke.sh
```

## まだ簡略化している部分
- UI 演出、立ち絵、マップ分岐表示の強化
- BGM 実音源の選定・ループ加工と `data/bgm_tracks.json` への割り当て
- データ DSL の完全対応
- カード、レリック、敵の最終アート・名称とリリース向け最終数値

## 次の有力候補
1. `encounter_template_report.sh` の結果を使って通常敵 / エリート敵の最終数値を調整する
2. カード / レリック確定後に 1000 seed の最終レポートを取る
3. 昼イベントと夜イベントの演出を UI に載せる
