import fs from "node:fs/promises";
import path from "node:path";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const ROOT = "/Users/tozawa/Documents/cogame";
const GENERATED = "2026-07-15";
const OUT = path.join(ROOT, "outputs", "image_generation_requests_20260715");
const OUTPUT_FILE = path.join(OUT, "画像生成依頼案_20260715.xlsx");

const readJson = async (name) => JSON.parse(await fs.readFile(path.join(ROOT, "data", name), "utf8"));
const [baseCards, expansionCards, curses, dayEvents, nightEvents, endingTexts] = await Promise.all([
  readJson("cards.json"), readJson("cards_expansion.json"), readJson("curses.json"),
  readJson("events_day.json"), readJson("events_night.json"), readJson("ending_texts.json"),
]);
const cards = [...baseCards, ...expansionCards, ...curses];

const exists = async (relativePath) => {
  try { await fs.access(path.join(ROOT, relativePath)); return true; } catch { return false; }
};
const clean = (value) => String(value ?? "").replaceAll("\n", " ").replace(/\s+/g, " ").trim();
const short = (value, max = 120) => clean(value).length > max ? `${clean(value).slice(0, max - 1)}…` : clean(value);
const ja = { attack: "アタック", skill: "スキル", power: "パワー", memory: "記憶", curse: "呪い", common: "コモン", uncommon: "アンコモン", rare: "レア" };
const label = (value) => ja[value] ?? value ?? "";

function colName(n) {
  let result = "";
  while (n) { n--; result = String.fromCharCode(65 + n % 26) + result; n = Math.floor(n / 26); }
  return result;
}

function promptBlock(number, item) {
  return [
    `画像${number}`,
    `名前：${item.name}`,
    `用途：${item.use}`,
    `モチーフ：${item.motif}`,
    `構図・視点：${item.composition}`,
    `色：${item.colors}`,
    `特徴：${item.features}`,
    `避けたい要素：${item.avoid}`,
  ].join("\n");
}

const commonSpecs = [
  ["全通常イラスト共通", "敵画像と同じ、紙・布・金属の質感を残したダークファンタジー調。病院、失われた記憶、静かな異常を共通世界観にする。", "用途別", "PNG / sRGB", "過度な写真調、3DCG感、アニメ塗り、ドット絵、読める文字、既存作品の固有デザインを避ける。"],
  ["カード固有イラスト", "カード窓用の背景込み一枚絵。人物・手・道具・現象を一点に絞り、縮小しても効果の方向が分かる。", "1280×832（20:13）", "PNG / RGBまたはRGBA", "重要物は中央70%以内。カード名、コスト、効果文、枠、UIは描かない。"],
  ["カード共通枠", "Attack / Skill / Power / Memory / Curseを形状と材質で区別する共通UI枠。", "384×512（3:4）", "透過PNG / RGBA", "中央のイラスト窓、カード名、コスト、種別、効果文の領域を透明または空ける。文字・数字は描かない。"],
  ["背景・イベント・ED", "主人公の一人称視点で画面全体へ敷く16:9の情景画。視界に入る物、光、空間の異常で状況を表現する。", "1920×1080（16:9）", "PNG / RGB", "主人公の顔・全身・後ろ姿、三人称カメラ、UI、文字、ロゴ、カード枠、過度に細かい群衆を避ける。中央40%は情報量を抑える。"],
  ["UI・キー画像", "ゲームの世界観を支える紙、診療記録、鍵、黒い影の抽象素材。", "用途別", "PNG / RGBまたはRGBA", "文字生成が必要なロゴは仮シンボルまで。正式ロゴ・可読文字は後工程でデザインする。"],
  ["対象外", "レリックと状態異常アイコンはドット絵として別管理する。敵画像63枚は制作・実装済み。", "レリック32×32 / 状態異常32×32", "透過PNG / RGBA", "今回の通常イラスト生成依頼には混ぜない。"],
];

function cardMotif(card) {
  const effect = short(card.text, 70);
  if (card.type === "attack") return `「${card.name}」の攻撃動作を、病院の道具・紙・影のいずれか一つを核に表現。効果は「${effect}」。`;
  if (card.type === "skill") return `「${card.name}」を、手、呼吸、布、記録、光などの具体物で表現。効果は「${effect}」。`;
  if (card.type === "power") return `「${card.name}」が継続状態として定着する瞬間。人物の周囲に反復する記号や環境変化を置く。効果は「${effect}」。`;
  if (card.type === "memory") return `「${card.name}」に結び付く記憶の断片。白い病室、鍵、鏡、紙、逆光のうち名称に合う象徴を一点だけ描く。効果は「${effect}」。`;
  return `「${card.name}」という呪いが手札へ入り込む不快な瞬間。欠損した紙、黒い染み、締め付ける影で「${effect}」を象徴する。`;
}

function cardComposition(card) {
  const target = String(card.target_label ?? card.target ?? "");
  if (card.type === "power") return "カード窓中央に象徴物または上半身を置く正面構図。周囲へ持続効果が循環するが、枠外へ主要部を出さない。";
  if (card.type === "memory") return "静止した記憶の一場面をやや俯瞰または正面で切り取る。中央に象徴物、奥にぼやけた病院空間を置く。";
  if (card.type === "curse") return "中央の対象へ黒い欠損やノイズが侵食する閉塞構図。余白を残しつつ視線を中心へ吸い込ませる。";
  if (/全体|列|複数/.test(target)) return "左から右へ広がる横方向の動き。複数対象は具体的な人物ではなく、影の輪郭や衝撃の反復で示す。";
  if (/後列/.test(target)) return "前景の遮蔽物越しに、奥の一点へ届く強い対角線構図。";
  if (/前列/.test(target)) return "画面手前へ踏み込む近距離構図。衝撃点を中央やや左に置く。";
  if (/自分|actor/.test(target)) return "一人称に近い手元または上半身中心。防御・回復・準備の動作が一目で分かる静かな構図。";
  return "画面左下から右上へ抜ける単体攻撃の対角線構図。攻撃側の手や道具と衝撃点を一つずつ見せる。";
}

function cardColors(card) {
  if (card.type === "attack") return "炭色、暗い臙脂、錆びた銀。衝撃点だけ白または赤く発光。";
  if (card.type === "skill") return "汚れた白、青灰色、薄い青緑。回復・防御部分だけ柔らかな白い光。";
  if (card.type === "power") return "黒、象牙色、鈍い金。カード固有の差し色を一色だけ使い、持続する光の輪を置く。";
  if (card.type === "memory") return "白、淡い水色、古い写真の琥珀色。輪郭は柔らかいが重要物は明瞭。";
  return "黒、紫を含む灰、乾いた暗赤。正常なカードにはない不均衡な配色。";
}

function cardFeatures(card) {
  return `${label(card.type)}・${label(card.rarity)}・コスト${card.cost < 0 ? "プレイ不可" : card.cost}・対象${card.target_label ?? card.target ?? "なし"}。縮小表示で名称を読まなくても、攻撃・防御・継続・記憶・呪いの別が構図から分かる。`;
}

const cardRows = [];
for (const [index, card] of cards.entries()) {
  const item = {
    name: card.name, use: `${label(card.type)}カード「${card.name}」の固有イラスト`, motif: cardMotif(card),
    composition: cardComposition(card), colors: cardColors(card), features: cardFeatures(card),
    avoid: "文字・数字・ロゴ・UI・カード枠、既存キャラクター、画面外へ切れる主要物、写真調、3DCG、ドット絵、かわいいデフォルメ、過度な流血。",
  };
  const assetPath = `assets/images/cards/${card.id}.png`;
  cardRows.push([index + 1, card.id, card.name, label(card.type), label(card.rarity), card.cost, card.target_label ?? card.target ?? "", card.text ?? "", assetPath, await exists(assetPath) ? "既存仮画像あり" : "未制作", item.motif, item.composition, item.colors, item.features, item.avoid, promptBlock(index + 1, item), "未検討", ""]);
}

const frameDefinitions = [
  ["frame_attack", "Attack枠", "攻撃カード共通枠", "錆びた医療金属と斜めの切創。上部は鋭角、下部は安定した効果文領域。", "炭色、暗赤、鈍い銀。", "assets/images/ui/card_frame_attack.png"],
  ["frame_skill", "Skill枠", "スキルカード共通枠", "折り畳んだ白布、包帯、カルテの角を思わせる静かな枠。", "汚れた白、青灰、薄い青緑。", "assets/images/ui/card_frame_skill.png"],
  ["frame_power", "Power枠", "パワーカード共通枠", "黒い輪と鈍い金の固定具。継続状態を示す閉じた円環。", "黒、象牙、鈍い金。", "assets/images/ui/card_frame_power.png"],
  ["frame_memory", "Memory枠", "記憶カード共通枠", "古い写真、半透明のフィルム、柔らかな光でできた薄い枠。", "白、淡い水色、琥珀。", "assets/images/ui/card_frame_memory.png"],
  ["frame_curse", "Curse枠", "呪いカード共通枠", "破れた記録紙と黒い染みが正常な枠を侵食している。", "黒、紫灰、乾いた暗赤。", "assets/images/ui/card_frame_curse.png"],
  ["card_back", "Card Back", "カード裏面", "閉じた診療記録、鍵穴、細い黒い糸を左右対称にまとめた裏面意匠。", "濃紺、汚れた白、鈍い金。", "assets/images/ui/ui_card_back.png"],
];
const frameRows = [];
for (const [index, [id, name, use, motif, colors, assetPath]] of frameDefinitions.entries()) {
  const item = { name, use, motif, composition: "正面・左右対称。384×512全体を使用し、カード窓、カード名、左上コスト、種別、効果文の領域を明確に空ける。", colors, features: "2倍素材として192×256へ縮小表示。色だけでなく上辺・側面・下辺の形状でもカード種別を識別できる。", avoid: "文字・数字・ロゴ、人物、カード固有イラスト、窓や文字領域を塞ぐ装飾、写真調、ドット絵、極端に太い外枠。" };
  frameRows.push([index + 1, id, name, assetPath, await exists(assetPath) ? "既存仮画像あり" : "未制作", item.motif, item.composition, item.colors, item.features, item.avoid, promptBlock(index + 1, item), "未検討", ""]);
}

const backgroundNames = {
  battle_boss: "ボス戦背景", battle_common: "通常戦背景", battle_elite: "エリート戦背景",
  battle_final_fiction: "最終戦背景・fiction", battle_final_normal: "最終戦背景・normal", battle_final_true: "最終戦背景・true",
  day_corridor: "昼の廊下", day_courtyard: "昼の中庭", day_dayroom: "昼の談話室", day_linen_room: "リネン室",
  day_nurse_station: "ナースステーション", day_record_desk: "記録机", day_room: "昼の病室", day_window: "病室の窓", hiru1: "昼の基礎背景",
  night_classroom: "夜の教室", night_corridor: "夜の廊下", night_curtain: "夜のカーテン", night_final_gate: "最終夜の門",
  night_key_room: "鍵の部屋", night_mirror_room: "鏡の部屋", night_noise_space: "ノイズ空間", night_phone: "夜の電話", night_stairwell: "夜の階段", yoru: "夜の基礎背景",
};
const backgroundFiles = (await fs.readdir(path.join(ROOT, "assets/images/backgrounds"))).filter((name) => name.endsWith(".png")).sort();
const backgroundRows = [];
for (const [index, file] of backgroundFiles.entries()) {
  const id = path.basename(file, ".png");
  const name = backgroundNames[id] ?? id;
  const isBattle = id.startsWith("battle_");
  const isNight = id.startsWith("night_") || id === "yoru";
  const item = {
    name, use: `${isBattle ? "戦闘" : "探索・イベント"}画面の全面背景`,
    motif: isBattle ? `${name}。病院空間を舞台に、敵を置く中央から右側は輪郭が読める暗さにし、戦闘種別の格を照明と構造で示す。` : `${name}。人のいない病院に、日常の痕跡とわずかな記憶の異常を一つだけ置く。`,
    composition: "16:9の広角。中央40%はUIと人物のため情報量を抑え、床・壁・奥行き線で視線を中央へ導く。",
    colors: isNight ? "黒、青灰、病院灯の青白。異常箇所だけ暗赤または琥珀。" : "低彩度の白、青灰、薄い緑。昼光は柔らかく、影は冷たい色。",
    features: "1920×1080。不透明背景。縦長画面で中央トリミングされても主要構造が残る安全領域を確保。",
    avoid: "文字・数字・ロゴ・UI、中心を塞ぐ巨大物、人物の顔、群衆、写真調、3DCG、ドット絵、過度な流血、画面全体の強いぼかし。",
  };
  backgroundRows.push([index + 1, id, name, `assets/images/backgrounds/${file}`, "既存仮画像あり", item.motif, item.composition, item.colors, item.features, item.avoid, promptBlock(index + 1, item), "未検討", ""]);
}

function eventColors(event, kind) {
  const text = `${event.title} ${event.text}`;
  if (/鍵|金属|鏡/.test(text)) return "青灰、鈍い銀、黒。焦点だけ琥珀または冷たい白。";
  if (/血|赤|警報|アラーム/.test(text)) return "汚れた白と青灰を基調に、警告の暗赤を一点だけ使う。";
  return kind === "夜" ? "黒、青灰、青白い病院灯。記憶の焦点だけ淡い琥珀。" : "低彩度の白、薄い青緑、昼光の灰。異常箇所だけ一段暗くする。";
}
const eventRows = [];
for (const [index, entry] of [...dayEvents.map((event) => [event, "昼"]), ...nightEvents.map((event) => [event, "夜"])].entries()) {
  const [event, kind] = entry;
  const assetPath = `assets/images/events/${kind === "昼" ? "day" : "night"}/${event.id}.png`;
  const item = {
    name: event.title, use: `${kind}イベント「${event.title}」の情景イラスト`,
    motif: `「${short(event.text, 140)}」という瞬間を、説明的な人物芝居ではなく、病院の物、光、空間の異常で表現する。`,
    composition: "16:9。視点人物の目線に近い高さ。中央に一つの焦点を置き、選択肢UIが重なる下部25%は情報量を抑える。",
    colors: eventColors(event, kind), features: "1920×1080。不透明背景。タイトルを読まなくても不安・休息・発見・記憶のどれかが伝わる。",
    avoid: "文字・字幕・数字・ロゴ・UI、複数人物の会話場面、正面を向く説明的な人物、写真調、3DCG、ドット絵、過度な流血。",
  };
  eventRows.push([index + 1, event.id, kind, event.title, event.text, assetPath, await exists(assetPath) ? "既存仮画像あり" : "未制作", item.motif, item.composition, item.colors, item.features, item.avoid, promptBlock(index + 1, item), "未検討", ""]);
}

const endingHints = {
  ed_hospital: "白い天井を見上げる静かな帰結。現実か反復か断定しない。", ed_true_clear: "記憶の本体を受け止め、病院の白い光の先へ進む解放。",
  ed_true_fail: "真実へ触れかけた手が届かず、記憶が再び閉じる。", ed_normal_clear: "すべてを理解せずとも、自分の足で病院から離れる朝。",
  ed_bad1: "暗い水面または黒い影へ沈む直前、かすかな光だけが残る。", ed_bad2: "出口が閉じ、遠くの光へ届かなかった空虚な結末。",
  ed_fiction_clear: "作り上げた美しい虚構が完璧な舞台として閉じる、不穏な完成。", ed_fiction_fail: "整えた虚構の舞台が裂け、裏側の黒い構造が露出する。",
  ed_midrun_break: "途中で記録を閉じる。誰もいない病室に未完の痕跡だけが残る。",
};
const endingRows = [];
for (const [index, [id, ending]] of Object.entries(endingTexts).entries()) {
  const assetPath = `assets/images/endings/${id}.png`;
  const item = {
    name: ending.title, use: `エンディング「${ending.title}」の最終イラスト`, motif: endingHints[id] ?? `「${ending.title}」を病院と記憶の象徴で表現する。`,
    composition: "主人公の一人称による16:9の静止画。視線の先に象徴を一つ置き、エンディング文字が重なる上部と下部へ余白を残す。",
    colors: id.includes("fiction") ? "象牙、鈍い金、深紅。影だけ不自然な黒。" : id.includes("true") ? "白、淡い水色、琥珀。暗部は青灰。" : id.includes("bad") || id.includes("fail") ? "黒、鉛色、暗赤。光源は遠く小さくする。" : "白、青灰、朝の淡い金色。",
    features: "1920×1080。不透明背景。結末の感情を一人称の景色として伝え、説明文に依存しない。", avoid: "主人公の顔・全身・後ろ姿、三人称カメラ、画像内のタイトル・文章・ロゴ・UI、群衆、説明的な会話、写真調、3DCG、ドット絵、過度な流血、安易な幸福表現。",
  };
  endingRows.push([index + 1, id, ending.title, assetPath, await exists(assetPath) ? "既存仮画像あり" : "未制作", item.motif, item.composition, item.colors, item.features, item.avoid, promptBlock(index + 1, item), "未検討", ""]);
}

const uiDefinitions = [
  ["ui_map_texture", "夜マップ地紋", "夜ルート画面の背面テクスチャ", "古い病院案内図、薄い折り目、読めない記号を抽象化する。", "1024×1024 / 不透明または半透明", "assets/images/ui/ui_map_texture.png"],
  ["ui_noise_overlay", "ノイズオーバーレイ", "画面全体へ重ねる微細な記憶ノイズ", "紙粉、フィルム粒子、細い傷を均一に配置する。", "1024×1024 / 透過", "assets/images/ui/ui_noise_overlay.png"],
  ["ui_reward_backdrop", "報酬背景", "カード・レリック報酬画面の背景", "開いた記録台と柔らかな病院灯。中央を空ける。", "1920×1080 / 不透明", "assets/images/ui/ui_reward_backdrop.png"],
  ["ui_shop_backdrop", "ショップ背景", "記録机ショップの背景", "古い記録机、引き出し、薬瓶、鍵。商品領域を空ける。", "1920×1080 / 不透明", "assets/images/ui/ui_shop_backdrop.png"],
  ["key_opening", "オープニングキー画像", "ゲーム開始直後の導入画像", "白い病室へ意識が戻る直前の曖昧な視界。", "1920×1080 / 不透明", "assets/images/key/key_opening.png"],
  ["key_title", "タイトルキー画像", "タイトル画面背景", "病院の白い廊下と、その奥にある閉じた扉または鍵穴。", "1920×1080 / 不透明", "assets/images/key/key_title.png"],
  ["title1", "タイトル代替背景", "タイトル画面の代替・検証用背景", "タイトルキー画像と同じ世界観で、より抽象的な白い病院空間。", "1920×1080 / 不透明", "assets/images/key/title1.png"],
  ["logo", "ロゴ用シンボル", "正式ロゴ制作前の象徴マーク", "鍵穴、診療記録、黒い糸を一つの単純な記号へ統合する。", "1024×1024 / 透過", "assets/images/key/logo.png"],
];
const uiRows = [];
for (const [index, [id, name, use, motif, size, assetPath]] of uiDefinitions.entries()) {
  const item = { name, use, motif, composition: size.includes("1920") ? "16:9。中央のUI配置領域を空け、周辺の材質と照明で画面を支える。" : "正面・中央配置。継ぎ目または縮小表示で破綻しない単純な構造。", colors: "汚れた白、青灰、炭色、鈍い金。用途ごとに差し色を一色だけ使う。", features: `${size}。既存の敵・カードと同じ紙、布、金属の質感を使う。`, avoid: "読める文章・数字、既存ブランドのロゴ、人物、過度な装飾、写真調、3DCG、ドット絵。正式ロゴ文字は画像生成しない。" };
  uiRows.push([index + 1, id, name, size, assetPath, await exists(assetPath) ? "既存仮画像あり" : "未制作", item.motif, item.composition, item.colors, item.features, item.avoid, promptBlock(index + 1, item), "未検討", ""]);
}

const summaries = [
  ["カード固有イラスト", cardRows.length, cardRows.filter((row) => row[9] === "既存仮画像あり").length, 1, "ゲーム中に最も反復表示される。未制作38枚を先行し、その後全90枚の画風を統一。"],
  ["カード共通枠", frameRows.length, frameRows.filter((row) => row[4] === "既存仮画像あり").length, 1, "カード固有絵より先に1セット作り、窓・文字領域を実機確認。"],
  ["背景", backgroundRows.length, backgroundRows.length, 2, "戦闘背景6枚を先行。既存仮画像を置換する場合は中央安全領域を優先。"],
  ["イベント", eventRows.length, eventRows.filter((row) => row[6] === "既存仮画像あり").length, 3, "固定Dayイベントと夜イベントから優先。"],
  ["エンディング", endingRows.length, endingRows.filter((row) => row[4] === "既存仮画像あり").length, 2, "true・normal・fictionのclear3枚を先行。"],
  ["UI・キー画像", uiRows.length, uiRows.filter((row) => row[5] === "既存仮画像あり").length, 3, "タイトルと報酬背景を優先。正式ロゴ文字は別工程。"],
];

const specs = [
  { name: "制作サマリー", color: "#34495E", table: "GenerationSummary", title: "画像生成依頼 制作サマリー", subtitle: `生成日: ${GENERATED} / 敵63枚、レリック、状態異常は対象外 / 依頼対象合計${summaries.reduce((sum, row) => sum + row[1], 0)}件`, headers: ["カテゴリ","依頼件数","既存仮画像数","優先度","進め方"], rows: summaries, widths: [26,14,16,12,72] },
  { name: "共通仕様", color: "#34495E", table: "GenerationCommonSpecs", title: "画像生成 共通仕様", subtitle: "各カテゴリの個別プロンプトを渡す前に、このシートの該当行を共通指示として渡してください。", headers: ["カテゴリ","画風・用途","制作解像度","形式","余白・制作上の注意"], rows: commonSpecs, widths: [26,72,30,28,78] },
  { name: "カード共通枠", color: "#6D4C41", table: "CardFramePrompts", headers: ["画像番号","ID","名前","予定パス","現状","モチーフ","構図・視点","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: frameRows, widths: [11,22,18,38,15,42,46,32,46,48,70,13,38] },
  { name: "カードイラスト", color: "#176B87", table: "CardArtPrompts", headers: ["画像番号","ID","名前","種別","レアリティ","コスト","対象","効果文","予定パス","現状","モチーフ","構図・視点","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: cardRows, widths: [11,28,18,12,12,10,14,38,40,15,46,46,34,44,48,72,13,38] },
  { name: "背景", color: "#3D5A40", table: "BackgroundPrompts", headers: ["画像番号","ID","名前","予定パス","現状","モチーフ","構図・視点","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: backgroundRows, widths: [11,30,22,44,15,52,46,34,46,48,72,13,38] },
  { name: "イベント", color: "#5B4B8A", table: "EventPrompts", headers: ["画像番号","ID","時間帯","名前","原文","予定パス","現状","モチーフ","構図・視点","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: eventRows, widths: [11,32,11,22,52,46,15,52,46,34,44,48,72,13,38] },
  { name: "エンディング", color: "#7A3E48", table: "EndingPrompts", headers: ["画像番号","ID","名前","予定パス","現状","モチーフ","構図・視点","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: endingRows, widths: [11,28,22,42,15,52,46,34,44,48,72,13,38] },
  { name: "UI・キー画像", color: "#455A64", table: "UiKeyPrompts", headers: ["画像番号","ID","名前","制作サイズ・形式","予定パス","現状","モチーフ","構図・視点","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: uiRows, widths: [11,28,24,28,46,15,50,46,34,46,52,72,13,38] },
];

function styleSheet(sheet, spec) {
  const lastCol = colName(spec.headers.length);
  const lastRow = 4 + spec.rows.length;
  sheet.showGridLines = false;
  sheet.getRange(`A1:${lastCol}1`).merge();
  sheet.getRange("A1").values = [[spec.title ?? `${spec.name} 画像生成依頼案`]];
  sheet.getRange(`A1:${lastCol}1`).format = { fill: spec.color, font: { bold: true, color: "#FFFFFF", size: 18 }, verticalAlignment: "center" };
  sheet.getRange(`A1:${lastCol}1`).format.rowHeight = 32;
  sheet.getRange(`A2:${lastCol}2`).merge();
  sheet.getRange("A2").values = [[spec.subtitle ?? `生成日: ${GENERATED} / ${spec.rows.length}件 / 「コピペ用テキスト」は一セルをそのまま個別プロンプトとして渡せます`]];
  sheet.getRange(`A2:${lastCol}2`).format = { fill: "#E9EEF4", font: { color: "#39464A", italic: true }, wrapText: true, verticalAlignment: "center" };
  sheet.getRange(`A4:${lastCol}${lastRow}`).values = [spec.headers, ...spec.rows];
  const table = sheet.tables.add(`A4:${lastCol}${lastRow}`, true, spec.table);
  table.style = "TableStyleMedium2";
  table.showFilterButton = true;
  table.showBandedColumns = false;
  sheet.getRange(`A4:${lastCol}4`).format = { fill: spec.color, font: { bold: true, color: "#FFFFFF" }, wrapText: true, verticalAlignment: "center", horizontalAlignment: "center" };
  sheet.getRange(`A5:${lastCol}${lastRow}`).format = { wrapText: true, verticalAlignment: "top", font: { size: 10 }, borders: { preset: "all", style: "thin", color: "#D8DEE0" } };
  sheet.getRange(`A4:${lastCol}4`).format.rowHeight = 36;
  sheet.getRange(`A5:${lastCol}${lastRow}`).format.rowHeight = ["制作サマリー", "共通仕様"].includes(spec.name) ? 68 : 132;
  spec.widths.forEach((width, index) => { sheet.getRange(`${colName(index + 1)}:${colName(index + 1)}`).format.columnWidth = width; });
  const statusIndex = spec.headers.indexOf("検討ステータス");
  if (statusIndex >= 0) {
    const statusCol = colName(statusIndex + 1);
    sheet.getRange(`${statusCol}5:${statusCol}${lastRow}`).values = spec.rows.map(() => ["未検討"]);
    sheet.getRange(`${statusCol}5:${statusCol}${lastRow}`).dataValidation = { rule: { type: "list", values: ["未検討", "要修正", "依頼可", "生成済み", "採用"] } };
    sheet.getRange(`${statusCol}5:${statusCol}${lastRow}`).conditionalFormats.add("containsText", { text: "要修正", format: { fill: "#F4CCCC", font: { color: "#9C0006", bold: true } } });
  }
  sheet.freezePanes.freezeRows(4);
  sheet.freezePanes.freezeColumns(spec.name === "カードイラスト" ? 3 : 2);
}

const workbook = Workbook.create();
for (const spec of specs) styleSheet(workbook.worksheets.add(spec.name), spec);

await fs.mkdir(OUT, { recursive: true });
const file = await SpreadsheetFile.exportXlsx(workbook);
await file.save(OUTPUT_FILE);
for (const spec of specs) {
  const preview = await workbook.render({ sheetName: spec.name, range: `A1:${colName(spec.headers.length)}${Math.min(12, 4 + spec.rows.length)}`, scale: 0.8, format: "png" });
  await fs.writeFile(path.join(OUT, `preview_${spec.name}.png`), new Uint8Array(await preview.arrayBuffer()));
}
const inspection = await workbook.inspect({ kind: "workbook,sheet,table", maxChars: 16000, tableMaxRows: 5, tableMaxCols: 8, tableMaxCellChars: 100 });
await fs.writeFile(path.join(OUT, "inspection.json"), typeof inspection === "string" ? inspection : JSON.stringify(inspection, null, 2));
const errors = await workbook.inspect({ kind: "match", searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A", options: { useRegex: true, maxResults: 200 }, summary: "formula error scan" });
await fs.writeFile(path.join(OUT, "formula_errors.json"), typeof errors === "string" ? errors : JSON.stringify(errors, null, 2));
console.log(JSON.stringify({ output: OUTPUT_FILE, sheets: specs.map((spec) => `${spec.name}:${spec.rows.length}`), totalRequests: summaries.reduce((sum, row) => sum + row[1], 0) }, null, 2));
