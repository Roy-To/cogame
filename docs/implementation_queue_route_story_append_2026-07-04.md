# IMPLEMENTATION_QUEUE 追記案: Route / Story / Memory Choices

Date: 2026-07-04  
Source: ChatGPT design review  
Purpose: `docs/IMPLEMENTATION_QUEUE.md` に追記して、後続の Codex 実装へ渡すための仕様キュー。

---

### GPT DESIGN REVIEW: Route / Story / Memory Choice Flow

- status: ready
- source: ChatGPT design review
- scope:
  - routes
  - endings
  - memory choices
  - books
  - final route foreshadow
  - final bosses

## Decisions

- TRUE:
  - emotional_role: 痛い真実を受け入れるルート。
  - mechanical_role: `book_key` 読了、Touch 2以上、低Distortion、高MP、retire 0 を要求する意図的な到達ルート。
  - decision: 現条件を維持。追加条件はまだ不要。

- NORMAL:
  - emotional_role: 完全ではないが現実へ戻るルート。未解決だが安定している。
  - mechanical_role: 安全運用、低〜中Distortion、最低限MPで到達できる標準クリア。
  - decision: TRUEの劣化ではなく「生きるための保留」として扱う。

- FICTION:
  - emotional_role: 理想世界の完成。本人にとっては幸福だが、現実からは戻れない。
  - mechanical_role: high Distortion route。高リスクな別勝利ではなく、「誘惑的な失敗としての勝利」。
  - decision: FICTION_CLEAR はシステム上は clear / victory 扱い。ただし物語上は BAD寄りの誘惑的成功として扱う。

- MemoryChoices:
  - decision: `seal / touch / write` をルート分岐の主軸として維持。
  - `seal`: 安全・NORMAL寄り。記憶を閉じる。
  - `touch`: TRUE寄り。記憶に触れる。
  - `write`: FICTION寄り。記憶を書き換える。
  - notes: 数値効果は今すぐ変更しない。

- retire_count:
  - decision: TRUE / FICTION / BAD条件に使う意味は合っている。
  - TRUE `retire_count == 0`: 一度も逃げずに記憶へ向き合った証。
  - FICTION `retire_count <= 2`: 崩れかけても虚構へ逃げ込む余力が残っている。
  - BAD1 `retire_count >= 3`: ルート選択以前に向き合う力が尽きた状態。
  - notes: FICTIONに retire 0 を要求しない。FICTIONは清さではなく逃避の完成。

- Distortion display:
  - decision: Distortion は隠しパラメータとして維持。
  - 内部名 `Distortion` はUIに出さない。
  - 表示名は `歪み` とする。
  - 数値は表示せず、「歪みがやや増加」「歪みが大きく増加」などの曖昧表現にする。

- boss7_fiction_world:
  - decision: HPは触らない。
  - if_tuning: phase 2 の reflect / block を小さく滑らせる。
  - priority_lever:
    1. phase 2 reflect pressure
    2. phase 2 block from `fiction_cleanse`
    3. phase 2 damage
    4. HP
  - notes: 大幅nerf不要。負け筋だけを少し丸める。

---

## Ready For Codex

### QUEUE-NEXT-001: Route / Ending Identity を仕様文書に明記する

- status: ready
- priority: high
- source: ChatGPT design review
- target_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- desired_change:
  - TRUE / NORMAL / FICTION の emotional_role と mechanical_role を仕様文書に追記する。
  - TRUE は「痛い真実を受け入れる」ルート。
  - NORMAL は「未解決だが安定して生き延びる」ルート。
  - FICTION は「誘惑的な失敗としての勝利」ルート。
- constraints:
  - route_id / ending_id / statistics key は変更しない。
  - 現在の route 条件は変更しない。
  - FICTION_CLEAR は clear 扱いを維持する。
- acceptance_checks:
  - `docs/GAME_SPEC.md` を読めば、TRUE / NORMAL / FICTION の違いが分かる。
  - FICTION が単なるハッピーエンドではないことが明記されている。
  - NORMAL が TRUE失敗の劣化ではなく、生存・保留として説明されている。

---

### QUEUE-NEXT-002: Day2/4/6 Memory Theme を確定する

- status: ready
- priority: high
- source: ChatGPT design review
- target_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
  - `data/memory_choices.json`
- desired_change:
  - Day2 / Day4 / Day6 のボス撃破後 MemoryChoice に、それぞれ共通の記憶テーマを割り当てる。
  - Day2 theme: 名前を呼ばれた記憶。
  - Day4 theme: 教室で誰かを助けられなかった記憶。
  - Day6 theme: 病室と鏡、自分自身を見る記憶。
- memory_choice_meaning:
  - Day2:
    - seal: 呼び声を聞こえなかったことにする
    - touch: 呼ばれた名前に返事をする
    - write: その声を“自分を導く声”に書き換える
  - Day4:
    - seal: あの日の教室を閉じる
    - touch: 見なかったものを見る
    - write: 誰も傷つかなかった教室に書き換える
  - Day6:
    - seal: 病室の扉を閉める / 鏡に布をかける
    - touch: 病室の自分に触れる
    - write: 鏡の向こうを本当の世界にする
- constraints:
  - 数値効果は現状維持。
  - route condition は変更しない。
  - 新specialは追加しない。
- acceptance_checks:
  - Day2 / Day4 / Day6 の memory choice text が、それぞれの記憶テーマに対応している。
  - `touch_count >= 2` が「痛い記憶へ2回以上触れた」という意味として自然に読める。
  - TRUE / NORMAL / FICTION の意味が、3回の記憶選択から自然に読める。

---

### QUEUE-NEXT-003: Boss と Memory Theme の接続を仕様化する

- status: ready
- priority: high
- source: ChatGPT design review
- target_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
  - `data/bosses.json`
- target_ids:
  - `boss1_alley_shadow`
  - `boss2_night_nurse`
  - `boss3_sand_classroom`
  - `boss4_endless_corridor`
  - `boss5_keyring_shadow`
  - `boss6_mirror_room`
- desired_change:
  - 同じDayのボス候補は、同じ記憶テーマの別角度として扱う。
- boss_theme_mapping:
  - `boss1_alley_shadow`:
    - day: 2
    - memory_theme: 名前を呼ばれた記憶
    - angle: 暗がりから追ってくる呼び声
  - `boss2_night_nurse`:
    - day: 2
    - memory_theme: 名前を呼ばれた記憶
    - angle: 病室側から呼ばれる本名・本人確認
  - `boss3_sand_classroom`:
    - day: 4
    - memory_theme: 教室で誰かを助けられなかった記憶
    - angle: その場にいた記憶、間に合わなかった期限
  - `boss4_endless_corridor`:
    - day: 4
    - memory_theme: 教室で誰かを助けられなかった記憶
    - angle: 教室へ戻れない回避のループ
  - `boss5_keyring_shadow`:
    - day: 6
    - memory_theme: 病室と鏡、自分自身を見る記憶
    - angle: 病室の扉、カルテ、開けてはいけない鍵
  - `boss6_mirror_room`:
    - day: 6
    - memory_theme: 病室と鏡、自分自身を見る記憶
    - angle: 鏡に映る病室の自分との直面
- constraints:
  - boss HP / action pattern / special はこのqueueでは触らない。
  - まずは docs と flavor text の更新を優先する。
- acceptance_checks:
  - どちらのDayボスが出ても、撃破後のMemoryChoiceが同じ記憶テーマへ自然につながる。
  - boss名・special・memory choice text の意味が矛盾しない。

---

### QUEUE-NEXT-004: MemoryChoice 表示文を更新する

- status: ready
- priority: high
- source: ChatGPT design review
- target_files:
  - `data/memory_choices.json`
- desired_change:
  - Day2 / Day4 / Day6 の `prompt_lines`、各choiceのlabel/subtext/response_linesを下記の表示文へ更新する。
  - 各選択肢は以下の構造で表示する。
    - choice label
    - flavor text
    - effect summary
- constraints:
  - Numeric effects are unchanged.
  - Route conditions are unchanged.
  - Internal name `Distortion` は表示しない。
  - Effect summary のうち、逆流値 / MP は数値表示する。
  - Touch は数値を出さず `記憶に触れる` と表示する。
  - Distortion は数値を出さず `歪みがやや増加` / `歪みが大きく増加` などで表示する。
- display_text:

#### Day2: 名前を呼ばれた記憶

```text
prompt:
暗がりの向こうから、誰かが名前を呼んでいる。
それが誰の声なのかは、まだ思い出せない。
けれど、その名前だけは、自分のもののように胸へ刺さる。

seal label:
呼び声を閉じる

seal text:
その名前は、自分のものではなかったことにする。
耳をふさいで、夜の奥へ歩き出す。

seal effect:
効果：逆流値 -20 / MP +5

touch label:
名前に返事をする

touch text:
震える声で、呼び声に応える。
忘れていた名前が、胸の奥で熱を持つ。

touch effect:
効果：逆流値 +45 / MP +15 / 記憶に触れる / 歪みがやや増加

write label:
声を導きに変える

write text:
その声は、自分を呼び戻すものではない。
この世界の奥へ導く、特別な合図だったことにする。

write effect:
効果：逆流値 +15 / MP +10 / 歪みが大きく増加
```

#### Day4: 教室で誰かを助けられなかった記憶

```text
prompt:
砂の積もった教室に、まだ誰かの気配が残っている。
助けを求めていたのか、責めていたのか、それすら曖昧だ。
ただ、あの日そこにいたことだけは、もう否定できない。

seal label:
教室を閉じる

seal text:
あの日の扉を、もう一度閉める。
声も、机も、砂の匂いも、思い出さない場所へ押し込める。

seal effect:
効果：逆流値 -20 / MP +5

touch label:
見なかったものを見る

touch text:
目をそらしていた席を見る。
そこに誰がいたのか、何を待っていたのかを、今度は確かめる。

touch effect:
効果：逆流値 +45 / MP +15 / 記憶に触れる / 歪みがやや増加

write label:
誰も傷つかなかったことにする

write text:
教室を書き換える。
誰も泣かなかった。誰も待っていなかった。すべては優しい一日だった。

write effect:
効果：逆流値 +15 / MP +10 / 歪みが大きく増加
```

#### Day6: 病室と鏡、自分自身を見る記憶

```text
prompt:
鏡の奥に、白い部屋が映っている。
ベッドの上の誰かが、こちらを見ている。
その顔を、自分だと認めるには、まだ息が足りない。

seal label:
病室の扉を閉める

seal text:
白い部屋に背を向ける。
鍵をかけ、鏡に布をかけ、見えなかったことにする。

seal effect:
効果：逆流値 -20 / MP +5

touch label:
鏡の自分に触れる

touch text:
鏡へ手を伸ばす。
冷たい面の向こうで、病室の自分が同じように手を伸ばしている。

touch effect:
効果：逆流値 +45 / MP +15 / 記憶に触れる / 歪みがやや増加

write label:
鏡の向こうを本当の世界にする

write text:
白い部屋のほうが夢だったことにする。
こちら側の街こそが、本当の居場所だったと書き換える。

write effect:
効果：逆流値 +15 / MP +10 / 歪みが大きく増加
```

- acceptance_checks:
  - Day2 choices mention name / calling voice.
  - Day4 choices mention classroom / seeing or closing the memory.
  - Day6 choices mention hospital room / mirror / self-recognition.
  - Each choice clearly shows its mechanical effect.
  - `Distortion` internal name is not exposed.
  - `spec_regression.gd` passes.

---

### QUEUE-NEXT-005: MemoryChoice Effect Display Policy を実装する

- status: ready
- priority: high
- source: ChatGPT design review
- target_files:
  - `data/memory_choices.json`
  - `scripts/ui/*`
  - `docs/GAME_SPEC.md`
- desired_change:
  - MemoryChoice の効果表示を、フレイバー文とは別に summary として表示できるようにする。
  - 逆流値 / MP は数値を明示する。
  - Touch は数値ではなく `記憶に触れる` と表示する。
  - Distortion は数値ではなく曖昧表現にする。
- effect_display_examples:
  - seal:
    - `効果：逆流値 -20 / MP +5`
  - touch:
    - `効果：逆流値 +45 / MP +15 / 記憶に触れる / 歪みがやや増加`
  - write:
    - `効果：逆流値 +15 / MP +10 / 歪みが大きく増加`
- distortion_wording_rule:
  - `distortion +1`: `歪みがやや増加`
  - `distortion +2`: `歪みが増加`
  - `distortion +3 or more`: `歪みが大きく増加`
  - `distortion -1`: `歪みがやや減少`
  - `distortion -2 or less`: `歪みが減少`
- color_policy:
  - beneficial value: blue
  - risky value: red
  - Touch / 記憶に触れる: purple or default
  - Do not rely on color alone.
  - Keep `+` / `-` signs visible.
- constraints:
  - Route conditions are unchanged.
  - Numeric effects are unchanged.
  - Distortion remains hidden as an exact value.
  - If rich text coloring is not ready, plain text effect summaries are acceptable first.
- acceptance_checks:
  - Player can tell which choices are safe, risky, or truth-facing.
  - Player cannot calculate exact Distortion total from the UI.
  - `Distortion` internal name is not exposed.
  - `seal` reads as safe.
  - `touch` reads as truth-facing but dangerous.
  - `write` reads as tempting but dangerous.

---

### QUEUE-NEXT-006: Book Reading Text を更新する

- status: ready
- priority: high
- source: ChatGPT design review
- target_files:
  - `data/events_day.json`
  - `data/fixed_day_night_events.json`
  - `data/books.json`
  - `docs/GAME_SPEC.md`
- target_ids:
  - `book_sleep`
  - `book_key`
  - `book_mirror`
- current:
  - Reading is handled by runtime state.
  - Each book has 3 reads.
  - Each read grants MP +2.
  - `book_key` completion is required for TRUE.
- desired_change:
  - `book_sleep / book_key / book_mirror` に、1回目 / 2回目 / 読了時の表示文を設定する。
  - `book_sleep`: NORMAL / 生存 / 保留。
  - `book_key`: TRUE / 真実 / 扉。
  - `book_mirror`: FICTION / 誘惑 / 理想世界。
  - 読書効果は `MP +2` を明示する。
  - 読了時の追加報酬は実データに合わせて表示する。
- constraints:
  - Book mechanics are unchanged.
  - `book_key` TRUE condition is unchanged.
  - Distortion exact value is not displayed.
  - If current data does not have `data/books.json`, place text in the existing event/book text file used by runtime.
- display_text:

#### book_sleep: 『睡眠と夢』

```text
role:
NORMAL / 生存 / 保留。
すべてを思い出さなくても、朝を迎えるための本。

choice description:
眠るための方法が、静かな言葉で書かれている。
深く考えすぎないこと。呼吸を数えること。
今夜を越えるための、やさしい逃げ道。

effect:
効果：MP +2

read_1:
眠るための手順が、丁寧に並んでいる。
まぶたを閉じること。呼吸を数えること。
思い出せないものを、無理に追いかけないこと。

effect:
効果：MP +2

read_2:
ページを追ううちに、胸のざわめきが少し遠のく。
記憶は薄くなる。けれど、足元は少しだけ安定する。
全部を見なくても、進める日があるのかもしれない。

effect:
効果：MP +2

complete:
最後のページには、朝を迎えるための方法だけが残っていた。
真実に届かなくても、今日を終わらせることはできる。
それは弱さではなく、壊れないための保留だった。

effect:
効果：MP +2 / 読了報酬：MP +10 / カード獲得 / 歪みがやや減少
```

#### book_key: 『鍵と境界』

```text
role:
TRUE / 真実 / 扉。
自分へ戻るための鍵を探す本。

choice description:
鍵、扉、名前、白い部屋。
ばらばらの言葉が、同じ場所へ向かっている。
開けるべきではない扉ほど、なぜか輪郭がはっきりしている。

effect:
効果：MP +2

read_1:
鍵の形をした栞が、ページの間に挟まっている。
それが何を開けるものなのかは、まだわからない。
けれど、指先だけが先に覚えている。

effect:
効果：MP +2

read_2:
名前、病室、扉。
繰り返し出てくる言葉が、少しずつ同じ場所へ重なっていく。
この鍵は、外へ逃げるためのものではない気がした。

effect:
効果：MP +2

complete:
鍵は、外へ出るためのものではなかった。
閉じ込められていた扉を開けるためでもない。
それは、自分自身へ戻るための鍵だった。

effect:
効果：MP +2 / 読了報酬：MP +15 / 記憶カード獲得 / 真実への鍵を得る
```

#### book_mirror: 『鏡の章』

```text
role:
FICTION / 誘惑 / 理想世界。
現実ではなく、鏡の向こうを本当の居場所にしていく本。

choice description:
鏡の向こうには、傷つかない街が描かれている。
誰も責めず、何も壊れず、すべてが都合よく整っている。
ページを開くだけで、そちら側へ呼ばれている気がする。

effect:
効果：MP +2

read_1:
鏡の向こうには、見知らぬ街が広がっている。
窓の灯りは温かく、道は迷わず、誰も声を荒げない。
そこでは、痛い記憶だけが最初から存在しない。

effect:
効果：MP +2

read_2:
ページをめくるたび、街は少しずつ自分に都合よく整っていく。
閉ざされた扉は消え、白い部屋は遠ざかり、呼び声は優しい歌に変わる。
間違っているはずなのに、胸は少し楽になる。

effect:
効果：MP +2

complete:
本は静かに告げている。
鏡の向こうこそが、本当の世界なのだと。
こちら側で幸せなら、白い部屋のほうが夢だったことにしてもいい。

effect:
効果：MP +2 / 読了報酬：MP +12 / 記憶カード獲得 / 歪みがやや増加
```

- acceptance_checks:
  - `book_sleep` が TRUE失敗の劣化ではなく、生存・保留として読める。
  - `book_key` が TRUE誘導として読める。
  - `book_mirror` が FICTION誘導として読める。
  - `book_key` completion の重要性が、攻略情報なしでも薄く伝わる。
  - Exact Distortion value is not exposed.

---

### QUEUE-NEXT-007: Final前演出文を追加する

- status: ready
- priority: medium
- source: ChatGPT design review
- target_files:
  - `data/fixed_day_night_events.json`
  - `data/events_day.json`
  - `docs/GAME_SPEC.md`
- target_ids:
  - `boss7_true_core`
  - `boss7_normal_self`
  - `boss7_fiction_world`
- desired_change:
  - Day7 Final前に、到達ルートに応じた直前演出文を表示する。
  - ルート名は直接出さない。
  - ただし、どの結末へ向かっているかは文章でほぼ分かるようにする。
- constraints:
  - Route conditions are unchanged.
  - Final boss selection is unchanged.
  - This queue only adds or updates text.
  - If Final前イベントの挿入点が未整備なら、docsに仕様だけ追記し実装は後続queueへ分離する。
- display_text:

#### TRUE Final前

```text
白い扉の前に立っている。
向こう側から、名前を呼ぶ声がする。

逃げなかった記憶だけが、手の中で鍵の形をしている。
開ければ、もう戻れない。
それでも、ここまで来たのは、そのためだった。
```

#### NORMAL Final前

```text
朝の光が、薄く差している。
扉はまだ閉じている。
名前も、教室も、白い部屋も、すべてが曖昧なままだ。

けれど、足は動く。
全部を思い出せなくても、今日を越えることはできる。
```

#### FICTION Final前

```text
街は完成している。
窓の灯りは温かく、道は迷わず、誰も責めない。

遠くで白い部屋の気配がした。
けれど、その輪郭はすぐにほどけて、街の光へ溶けていく。

ここが本当なら、もう苦しまなくていい。
```

- acceptance_checks:
  - TRUE前演出は痛い真実へ向かう感じがある。
  - NORMAL前演出は未解決だが安定している。
  - FICTION前演出は美しく、誘惑的で、不穏。
  - ルート名は表示されない。
  - Final boss ID と演出文の意味が一致している。

---

### QUEUE-NEXT-008: FICTION final phase 2 smoothing

- status: ready
- priority: high
- source: ChatGPT design review / final route-state observation
- target_files:
  - `data/bosses.json`
- target_ids:
  - `boss7_fiction_world`
- desired_change:
  - HPは維持。
  - phase 2 の圧を小幅に丸める。
  - 優先案:
    - phase 2 reflect付与量を現在値から -1。
    - それだけで不十分なら `fiction_cleanse` の block を現在値から -2。
- constraints:
  - 新specialは追加しない。
  - phase構造は変えない。
  - phase 1 は触らない。
  - damageは原則維持。必要なら後続draftで検討。
- reason:
  - FICTION は「誘惑的な失敗としての勝利」なので、危険でよい。
  - ただし phase 2 の reflect / block / vulnerable / fury が重なりすぎると、理不尽に見える可能性がある。
  - HP nerf ではなく、負け筋だけを少し滑らせる。
- acceptance_checks:
  - `scripts/dev/check.sh` が通る。
  - `COGAME_FINAL_REPORT_TARGETS="fiction" scripts/dev/final_route_report.sh` で FICTION clear が極端に簡単にならない。
  - 目安: FICTION final avg turns 10-12、avg final HP after 25-40。
  - seed 404 相当の負け筋が、完全消滅ではなく「対処可能な危険」になる。

---

### QUEUE-NEXT-009: Route Foreshadow Text Policy を仕様化する

- status: ready
- priority: medium
- source: ChatGPT design review
- target_files:
  - `docs/GAME_SPEC.md`
  - `docs/IMPLEMENTATION_QUEUE.md`
- desired_change:
  - Dayイベント / 読書 / MemoryChoice / Final前演出で、ルート傾向をどの程度匂わせるかを仕様化する。
- route_foreshadow_policy:
  - Dayイベント:
    - ルート傾向を“空気”として匂わせる。
    - 数値なし。
    - ルート名なし。
    - 条件分岐イベントは後続draft。
  - 読書:
    - `book_key` = TRUE誘導。
    - `book_mirror` = FICTION誘導。
    - `book_sleep` = NORMAL / 生存誘導。
  - MemoryChoice:
    - ルート分岐の主軸。
    - 逆流値 / MP は数値表示。
    - Touch は「記憶に触れる」。
    - Distortion は「歪み」の曖昧表示。
  - Final前演出:
    - ルート名は出さない。
    - ただし到達ルートの意味は強く匂わせる。
- constraints:
  - Distortion exact value is not displayed.
  - Route names are not directly shown in narrative text.
  - Do not add broad UI route meters in this queue.
- acceptance_checks:
  - TRUE / NORMAL / FICTION の違いが、最終到達前に薄く伝わる。
  - FICTIONが気持ちよく、同時に不穏に見える。
  - NORMALがTRUE失敗の劣化ではなく、生存・保留として見える。

---

## Draft / Needs Human Judgment

### DRAFT-NEXT-001: Conditional Route Foreshadow Events

- status: draft
- priority: medium
- source: ChatGPT design review
- target_files:
  - `data/events_day.json`
  - `data/fixed_day_night_events.json`
  - `scripts/core/run_director.gd`
- question:
  - Day3 / Day5 / Day7朝に、現在のroute傾向に応じた文章差分を出すか。
- options:
  - A: 実装しない。固定テキストのみ。
  - B: Day3 / Day5 / Day7朝だけ、route傾向に応じて固定イベント文を分岐する。
  - C: すべてのDayイベントにroute傾向差分を持たせる。
- recommendation:
  - B。ただし今すぐ実装しない。
  - まずは MemoryChoice / 読書文 / Final前演出を実装してから、必要なら追加する。
- route_hint_inputs:
  - `touch_count`
  - `distortion`
  - `completed_books`
  - `retire_count`
  - latest memory choice if available
- example_day5_variants:
  - TRUE寄り:
    - 机の上に、誰かが待っていた跡が残っている。
    - 見なければならない気がした。
  - NORMAL寄り:
    - 教室の扉は閉じたままだ。
    - 開けなければ、今日は歩ける。
  - FICTION寄り:
    - 教室は明るく、誰も泣いていない。
    - あの日は、優しい一日だった気がする。
- notes:
  - 条件分岐イベントは演出効果が大きいが、MVP必須ではない。
  - 実装方式を確認するまで `status: draft` のままにする。

---

### DRAFT-NEXT-002: FICTION をリザルト上どう扱うか

- status: draft
- priority: low
- source: ChatGPT design review
- question:
  - FICTION_CLEAR をエンディング一覧やリザルトで、TRUE/NORMALと同じ clear category に並べるか。
- options:
  - A: clear扱い。本人にとっては幸福なので、機械的には勝利。
  - B: bad扱い。現実から見れば回復失敗なので、機械的にも失敗。
  - C: clearだが注釈付き。統計上は fiction_clear、物語上は tempting bad victory。
- recommendation:
  - C。
  - 現在の `fiction_clear_count` は維持しつつ、テキストと仕様で「幸福な閉じ込め」と明記する。
- notes:
  - 今すぐ実装する必要はない。
  - エンディング一覧UIを作る段階で再検討する。

---

### DRAFT-NEXT-003: MemoryChoices 数値再調整

- status: draft
- priority: medium
- source: ChatGPT design review
- target_files:
  - `data/memory_choices.json`
- target_ids:
  - `seal`
  - `touch`
  - `write`
- question:
  - `seal / touch / write` の数値をこの段階で変えるか。
- options:
  - A: 現状維持。
  - B: `write` の Distortion を上げ、FICTION到達をより明確にする。
  - C: `touch` の Distortionを下げ、TRUE狙いを少し安定させる。
- recommendation:
  - A。
  - 現行 simulation では TRUE/FICTION とも到達しているため、まずは数値よりイベント/テキスト/Final調整を優先。
- notes:
  - テストプレイ後に、MP/逆流値/Distortion到達状況を見て再調整する。

---

### DRAFT-NEXT-004: Ending Text Consistency Review

- status: draft
- priority: medium
- source: ChatGPT design review
- target_files:
  - `docs/ED_TRUE_CLEAR.txt`
  - `docs/ED_TRUE_FAIL.txt`
  - `docs/ED_NORMAL_CLEAR.txt`
  - `docs/ED_FICTION_CLEAR.txt`
  - `docs/ED_FICTION_FAIL.txt`
  - `docs/ED_BAD1.txt`
  - `docs/ED_BAD2.txt`
- question:
  - 現在のending textが、route condition / route identity と完全に噛み合っているか。
- current_read:
  - FICTION_CLEAR:
    - 現条件と噛み合っている。
    - 「本人だけは幸福」「戻れなくなる」がFICTIONの誘惑的失敗に合う。
  - FICTION_FAIL:
    - 現条件と噛み合っている。
    - 虚構を選び、虚構にも耐えきれなかった結末。
  - BAD1:
    - `retire_count >= 3` の無気力・開始不能と噛み合う。
  - TRUE / NORMAL / BAD2:
    - 追加確認対象。
- recommendation:
  - 今すぐ文章改稿しない。
  - まずルート仕様とMemoryChoice/読書/Final前演出を入れ、ゲーム内で見てから調整する。
- notes:
  - Ending textはゲーム内表示タイミングで印象が変わるため、実装後レビューが望ましい。
