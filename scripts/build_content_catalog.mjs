import fs from "node:fs/promises";
import path from "node:path";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const ROOT = "/Users/tozawa/Documents/cogame";
const GENERATED = "2026-07-15";
const OUT = path.join(ROOT, "outputs", "content_catalog_20260715");
const OUTPUT_FILE = path.join(OUT, "現行コンテンツ検討表_20260715.xlsx");

const readJson = async (name) => JSON.parse(await fs.readFile(path.join(ROOT, "data", name), "utf8"));
const [baseCards, expansionCards, curses, relics, baseEnemies, expansionEnemies, bosses, baseTemplates, expansionTemplates, bossTemplates, gates] = await Promise.all([
  readJson("cards.json"), readJson("cards_expansion.json"), readJson("curses.json"), readJson("relics.json"),
  readJson("enemies.json"), readJson("enemies_expansion.json"), readJson("bosses.json"),
  readJson("encounter_templates.json"), readJson("encounter_templates_expansion.json"),
  readJson("boss_encounter_templates.json"), readJson("encounter_template_gates.json"),
]);
const cards = [...baseCards, ...expansionCards];
const enemies = [...baseEnemies, ...expansionEnemies, ...bosses];
const templates = [...baseTemplates, ...expansionTemplates, ...bossTemplates];
const enemyById = new Map(enemies.map((enemy) => [enemy.id, enemy]));

const ja = {
  attack: "アタック", skill: "スキル", power: "パワー", memory: "記憶", curse: "呪い",
  common: "通常", uncommon: "アンコモン", rare: "レア", elite: "エリート",
  boss: "ボス", final: "最終ボス", target: "単体", all_enemies: "敵全体",
  front_row: "前列", back_row: "後列", front: "前列", back: "後列",
  actor: "自身", none: "対象なし", left: "左", right: "右",
};
const label = (value) => ja[value] ?? value ?? "";
const clean = (value) => String(value ?? "").replaceAll("\n", " / ");
const join = (value) => Array.isArray(value) ? value.join(" / ") : (value ?? "");
const json = (value) => value == null ? "" : JSON.stringify(value);

function colName(n) {
  let result = "";
  while (n) {
    n--;
    result = String.fromCharCode(65 + (n % 26)) + result;
    n = Math.floor(n / 26);
  }
  return result;
}

function effectText(effect) {
  const target = effect.target ? `→${label(effect.target)}` : "";
  const times = effect.times ? `×${effect.times}` : "";
  const amount = effect.amount ?? effect.stacks ?? effect.value ?? "";
  const text = {
    hp_damage: `ダメージ${amount}${times}`, hp_heal: `HP回復${amount}`,
    block_add: `ブロック${Number(amount) >= 0 ? "+" : ""}${amount}`, draw: `ドロー${amount}`,
    energy_add: `EN${Number(amount) >= 0 ? "+" : ""}${amount}`,
    status_add: `${label(effect.status)}+${effect.stacks ?? amount}`,
    status_remove: `${label(effect.status)}解除`, mp_add: `MP${Number(amount) >= 0 ? "+" : ""}${amount}`,
    pressure_add: `Pressure+${amount}`, card_add: `カード追加:${effect.card_id ?? effect.card ?? ""}`,
    card_upgrade: "カード強化", hand_discard_random: `ランダム捨て${amount}`,
    distortion: `歪み${Number(amount) >= 0 ? "+" : ""}${amount}`,
    base_energy_add: `基礎EN${Number(amount) >= 0 ? "+" : ""}${amount}`,
    max_hp_add: `最大HP${Number(amount) >= 0 ? "+" : ""}${amount}`,
  }[effect.op] ?? `${effect.op}${amount !== "" ? `:${amount}` : ""}`;
  return `${text}${target}`;
}
const effectsText = (effects) => (effects ?? []).map(effectText).join("、");

function upgradeText(card) {
  if (!card.upgrade) return "なし";
  const text = effectsText(card.upgrade.effects);
  return `${card.upgrade.cost != null ? `コスト${card.upgrade.cost} / ` : ""}${text || clean(card.upgrade.text) || "効果変更"}`;
}

function cardMotif(card) {
  if (card.type === "curse") return `「${card.name}」をノイズ・欠損・不穏な手触りで表現。通常カードと輪郭で区別`;
  if (card.type === "memory") return `「${card.name}」に関係する記憶の断片。白い病室、紙、鍵、光など一点に絞る`;
  if (card.type === "attack") return `「${card.name}」の動作または凶器を、強い斜線と高コントラストで表現`;
  if (card.type === "power") return `「${card.name}」の継続状態を、人物の姿勢・環境変化・反復モチーフで表現`;
  return `「${card.name}」を象徴する手・道具・空間。防御・操作系と小サイズで分かる構図`;
}

function cardCaution(card) {
  const notes = [];
  const all = [...(card.effects ?? []), ...(card.end_turn_effects ?? []), ...(card.after_combat_effects ?? [])];
  if (card.target === "all_enemies" || card.target?.includes("row")) notes.push("最大6体戦で対象数に比例して総価値が伸びるため、単体カードとの格差を再計測");
  if (card.target === "target") notes.push("前衛ガード・後列指定・対象死亡時の再選択がUIと実処理で一致するか確認");
  if (card.cost === 0 && all.some((effect) => ["draw", "energy_add"].includes(effect.op))) notes.push("0コストのドロー・ENが無限循環の入口にならないか確認");
  if (all.some((effect) => effect.op === "energy_add")) notes.push("Day2・4・6のボスレリックによる基礎EN増加後の手数と重なる");
  if (all.some((effect) => effect.op === "hp_damage" && (effect.amount ?? 0) * (effect.times ?? 1) >= 18)) notes.push("高打点。脆弱・レリック・強化後の瞬間火力を確認");
  if (all.some((effect) => ["card_add", "distortion", "mp_add"].includes(effect.op)) || (card.after_combat_effects ?? []).length) notes.push("戦闘外資源・デッキへの恒久影響がルート条件を歪めないか確認");
  if (card.type === "power") notes.push("長期戦で重ね掛けした場合の上限と、短期戦での初動損失を確認");
  if (card.type === "curse") notes.push("プレイ不可密度とドロー阻害・終了時効果の複合負荷を確認");
  return notes.length ? `${notes.join("。")}。` : "現状は標準枠。取得率と強化選択率を見て、同コスト帯との差を確認。";
}

const cardRows = [...cards, ...curses].map((card) => [
  card.type === "curse" ? "呪い" : "カード", card.id, card.name, label(card.type), label(card.rarity),
  card.cost < 0 ? "プレイ不可" : card.cost, label(card.target_label || card.target), card.role ?? "", clean(card.text),
  effectsText(card.effects), upgradeText(card), join(card.tags), cardMotif(card),
  card.name.length <= 3 ? "短く覚えやすいが、類似語との識別性を確認。" : "効果・情景との一致と、カード一覧での読みやすさを確認。",
  cardCaution(card), "未検討", "", "", "",
]);

function relicPassive(relic) {
  return Object.entries(relic.passive ?? {}).map(([key, value]) => `${key}: ${typeof value === "object" ? JSON.stringify(value) : value}`).join(" / ");
}

function relicCaution(relic) {
  const passive = relic.passive ?? {};
  const keys = Object.keys(passive);
  const notes = [];
  if (passive.base_energy_add) notes.push("Day2・4・6ボス撃破ごとにEN+1が累積する前提で、終盤の手数・ドロー供給を再計測");
  if (keys.some((key) => key.includes("draw") || key.includes("cost") || key.includes("choice"))) notes.push("ドロー・コスト・選択肢拡張はデッキ安定性を乗算的に高めるため複合を確認");
  if (keys.some((key) => key.includes("heal") || key.includes("block") || key.includes("damage_reduction"))) notes.push("連戦の被ダメを消し過ぎないかDay5-7の通し値で確認");
  if (keys.some((key) => key.includes("mp") || key.includes("pressure") || key.includes("distortion"))) notes.push("true・normal・fictionのルート条件へ直接影響するため取得有無別に到達率を比較");
  if (relic.pool?.startsWith("boss")) notes.push("取得直後の基礎EN増加と固有効果を同時にシミュレータへ反映すること");
  return notes.length ? `${notes.join("。")}。` : "取得タイミングと他レリックとの重複時に価値が突出しないか確認。";
}

const relicRows = relics.map((relic) => [
  relic.id, relic.name, label(relic.pool), label(relic.rarity), clean(relic.desc), relicPassive(relic),
  effectsText(relic.on_gain_effects), (relic.on_gain_effects ?? []).filter((effect) => effect.op === "base_energy_add").reduce((sum, effect) => sum + Number(effect.amount ?? effect.value ?? 0), Number(relic.passive?.base_energy_add ?? 0)),
  `「${relic.name}」そのものを単一オブジェクトとして描き、材質とシルエットを優先`,
  relic.name.length > 8 ? "表示幅が長いため、報酬画面・所持一覧で改行位置を確認。" : "物品名として識別しやすい。類似モチーフとの重複を確認。",
  relicCaution(relic), "未検討", "", "", "",
]);

const usage = new Map();
for (const template of templates) {
  for (const slot of template.slots ?? []) {
    const text = `${template.id}（${label(slot.row)}${label(slot.column)}/枠${slot.slot_index}${slot.leader ? "/中心" : ""}）`;
    usage.set(slot.enemy_id, [...(usage.get(slot.enemy_id) ?? []), text]);
  }
}

function actionText(enemy) {
  return Object.entries(enemy.actions ?? {}).map(([id, action]) => `${id}[${label(action.intent)}]: ${effectsText(action.effects) || json(action)}`).join(" / ");
}

function enemyCaution(enemy) {
  const actions = Object.values(enemy.actions ?? {});
  const effects = actions.flatMap((action) => action.effects ?? []);
  const notes = [];
  if (!effects.some((effect) => effect.op === "hp_damage")) notes.push("直接被ダメが少ない支援・妨害型。放置時の強化・回復・制限で十分な圧が出るか確認");
  if ((usage.get(enemy.id) ?? []).length) notes.push("同時出現数と行配置で脅威度が変わるため編成別に評価");
  if (effects.some((effect) => effect.op === "hp_heal" || effect.op === "block_add")) notes.push("回復・防御の重なりで勝敗より所要ターンだけが伸びないか確認");
  if (effects.some((effect) => effect.op === "hp_damage" && (effect.amount ?? 0) * (effect.times ?? 1) >= 15)) notes.push("脆弱や複数敵の同時攻撃時のバースト被ダメを確認");
  if ((enemy.specials ?? []).length || (enemy.phases ?? []).length) notes.push("特殊ルール・フェーズの保存復帰、対象死亡後、複数敵併存時を重点テスト");
  if (["boss", "final"].includes(enemy.tier)) notes.push("撃破報酬・ルート分岐・敗北・retire処理まで通しで確認");
  return notes.length ? `${notes.join("。")}。` : "標準的な攻撃役。編成倍率適用後の平均被ダメと撃破優先度を確認。";
}

const enemyRows = enemies.map((enemy) => [
  label(enemy.tier), enemy.id, enemy.name, enemy.max_hp, enemy.combat_role ?? "", label(enemy.preferred_row), enemy.guarding ? "あり" : "",
  enemy.boss_day_pool ?? "", enemy.final_route ?? "", join(enemy.pattern), actionText(enemy), clean(json(enemy.specials ?? enemy.phases ?? [])),
  usage.get(enemy.id)?.join(" / ") ?? "未採用", enemy.distortion_on_win_chance ?? "", enemy.distortion_on_win_amount ?? "",
  `「${enemy.name}」の異形を、${enemy.combat_role ?? "特殊役"}・${enemy.preferred_row ? `${label(enemy.preferred_row)}配置` : "配置可変"}が小さな立ち絵でも伝わる輪郭で表現`,
  enemy.name.length > 8 ? "戦闘画面で長くなるため短縮名も検討。" : "役割や記憶テーマが名称から推測できるか確認。",
  enemyCaution(enemy), "未検討", "", "", "", "",
]);

function slotText(slot) {
  const enemy = enemyById.get(slot.enemy_id);
  const modifiers = [slot.leader ? "中心" : "", slot.hp_multiplier ? `HP×${slot.hp_multiplier}` : "", slot.attack_multiplier ? `攻撃×${slot.attack_multiplier}` : ""].filter(Boolean).join("・");
  return `枠${slot.slot_index} ${label(slot.row)}${label(slot.column)}: ${enemy?.name ?? slot.enemy_id}${modifiers ? `（${modifiers}）` : ""}`;
}

function templateCaution(template) {
  const members = (template.slots ?? []).map((slot) => enemyById.get(slot.enemy_id)).filter(Boolean);
  const notes = [];
  if (members.length >= 5) notes.push("5-6体編成。全体・列攻撃の価値と単体デッキの処理速度差を重点確認");
  if (members.length === 1) notes.push("単体編成。複数体編成より明確に容易にならないようHP・攻撃・特殊圧を比較");
  if (template.kind === "common") notes.push("同帯域の前日最難関より、翌帯域初日の期待圧が下がらないことを確認");
  if (["elite", "boss", "final"].includes(template.kind) && members.some((enemy) => enemy.tier !== template.kind)) notes.push("専用敵ティア不一致。通常敵混入を解消する必要あり");
  if (["boss", "final"].includes(template.kind) && !template.slots.some((slot) => slot.leader)) notes.push("中心敵フラグ未設定");
  if (template.kind === "final") notes.push("後列の大物1体・前列のお供2体という最終ボス共通配置を確認");
  return `${notes.join("。") || "同Day内の編成間で平均ターン・被ダメ・敗北率を比較"}。`;
}

const encounterRows = templates.map((template) => {
  const gate = gates[template.id] ?? {};
  const members = (template.slots ?? []).map((slot) => enemyById.get(slot.enemy_id)).filter(Boolean);
  const tiers = [...new Set(members.map((enemy) => enemy.tier))];
  const leaderSlot = (template.slots ?? []).find((slot) => slot.leader);
  const leader = leaderSlot ? enemyById.get(leaderSlot.enemy_id) : null;
  const tierOk = ["elite", "boss", "final"].includes(template.kind) ? members.every((enemy) => enemy.tier === template.kind) : members.every((enemy) => enemy.tier === "common");
  return [
    label(template.kind), template.id, join(gate.days), gate.route ?? gate.routes?.join(" / ") ?? "", template.weight,
    members.length, template.hp_multiplier ?? 1, template.attack_multiplier ?? 1, leader?.name ?? "",
    (template.slots ?? []).map(slotText).join(" / "), tiers.map(label).join(" / "), tierOk ? "OK" : "要修正",
    templateCaution(template), "未検討", "", "", "",
  ];
});

const spaceEnemyPattern = /教室|廊下|病室|記録庫|世界|部屋/;
const humanoidPattern = /看護師|介助者|番|執行役|自分|点呼係|呼び手/;
const objectEnemyPattern = /柵|糸|カルテ|ボタン|目|染み|針|鎖|蛍光灯|雫|欠片|コール|人形|バンド|足音|印|仮面|時計|車輪|輸液架|隔壁|鍵束|規則|防火扉|拘束具|錠前|筋書き|原記憶/;

function imageMotif(enemy) {
  const role = enemy.combat_role ?? "特殊な戦闘役";
  const motifs = [];
  if (spaceEnemyPattern.test(enemy.name)) motifs.push("病院や記憶内の空間そのものが折れ曲がり、生物のように迫る空間怪異");
  else if (humanoidPattern.test(enemy.name)) motifs.push("病院の人影を核にした、顔や輪郭が曖昧な人型怪異");
  else if (objectEnemyPattern.test(enemy.name)) motifs.push(`「${enemy.name}」の物体を核に、医療器具と影が融合した器物怪異`);
  else motifs.push(`「${enemy.name}」を文字どおりの形ではなく、病院と失われた記憶が混ざった怪異として表現`);
  if (/shadow|attacker|charger/.test(role)) motifs.push("素早い襲撃役と分かる鋭い前傾シルエット");
  if (/guard|barrier/.test(role)) motifs.push("攻撃を遮る壁状・盾状の大きな前面");
  if (/support|debuffer|disruptor|reactor|watcher|punisher/.test(role)) motifs.push("直接攻撃より監視・拘束・妨害を連想させる器具や視線");
  return motifs.join("。") + "。";
}

function imagePose(enemy) {
  if (spaceEnemyPattern.test(enemy.name)) return "正面寄りの一点透視。奥行きが画面左へ収束し、空間の入口または中心部がこちらを向く。全体形状を画面内に収める。";
  if (humanoidPattern.test(enemy.name)) {
    if (/guard|barrier/.test(enemy.combat_role ?? "")) return "全身、画面左向きの3/4ビュー。重心を低くして前を塞ぎ、両腕または装備を防御姿勢にする。";
    return "全身、画面左向きの3/4ビュー。プレイヤーへ踏み込む直前の緊張した姿勢で、顔と両手を見せる。";
  }
  if (objectEnemyPattern.test(enemy.name)) return "画面左向きにわずかに傾けた3/4ビュー。浮遊または自立させ、主要部位と接地位置が切れないよう中央配置。";
  return "全身、画面左向きの3/4ビュー。前列役は前傾、後列役は直立または浮遊し、シルエット全体を見せる。";
}

function imageColors(enemy) {
  const name = enemy.name;
  if (/赤|血|縫合|糸|拘束/.test(name)) return "黒、暗い臙脂、乾いた赤。金属部は鈍い銀。発光はごく弱い白。";
  if (/白|看護|蛍光|点滴|病棟|カルテ|輸液|規則/.test(name)) return "汚れた白、青白い灰、病院灯の薄い青緑。警告部分だけくすんだ赤。";
  if (/砂|教室|点呼|紙|筋書き/.test(name)) return "灰白、古い紙の黄土色、黒板の暗緑。文字部分は読めない黒い擦れ。";
  if (/鏡|鍵|錠|針|時計|車輪|柵|隔壁|扉/.test(name)) return "冷たい銀、鉛色、青灰色。錆は控えめな暗赤。反射光は淡い水色。";
  if (/影|夜|廊下|足音|ささやき|残響/.test(name)) return "黒、炭色、青紫を含む灰。輪郭にだけ冷たい青白い光。";
  if (/fiction|完成|理想|微笑/.test(enemy.id + name)) return "人工的に整った象牙色、金、舞台幕の深紅。影だけ不自然な黒。";
  if (/true|記憶|原記憶/.test(enemy.id + name)) return "白、淡い水色、記憶を示す琥珀色。中心部に柔らかな発光。";
  return enemy.tier === "final" ? "黒と白を基調に、ルート固有の赤・青・金を一点だけ使う。" : "低彩度の青灰色と汚れた白。識別用の差し色を一色だけ使う。";
}

function imageFeatures(enemy) {
  const features = [];
  const role = enemy.combat_role ?? "";
  if (enemy.tier === "common") features.push("小さく表示しても判別できる単純で強い輪郭");
  if (enemy.tier === "elite") features.push("通常敵より一段大きく、専用装備や複数の発光点を持つ重い輪郭");
  if (enemy.tier === "boss") features.push("中心敵またはボス専用のお供として、通常敵にはない象徴的な輪郭と装飾");
  if (enemy.tier === "final") features.push("最終戦専用。後列の本体または前列のお供として役割差が明確な神話的シルエット");
  if (/guard|barrier/.test(role)) features.push("前面の防御部位を大きくし、背後を守っていることが一目で分かる");
  if (/watcher/.test(role) || /目|見張/.test(enemy.name)) features.push("視線、瞳、監視灯など対象を見続ける焦点を一つ置く");
  if (/support|debuffer|disruptor|reactor|punisher/.test(role)) features.push("妨害源となるコード、針、呼出器、記録片などを手元または中心に集約");
  if (/attacker|charger|enrager/.test(role)) features.push("攻撃方向が左へ流れる斜線と、次の動作が予測できる構え");
  if ((enemy.specials ?? []).length || (enemy.phases ?? []).length) features.push("フェーズ変化に使える割れ目、可動部、発光部位を残す");
  return `${features.join("。") || "名称の象徴物を一つに絞り、縮小時にも読める輪郭"}。透過背景、足元または下端基準を統一。`;
}

function imageAvoid(enemy) {
  const common = ["文字・数字・ロゴ・UI・カード枠", "独立した背景や床面", "複数キャラクター", "ドット絵", "写真調", "かわいいデフォルメ", "過度な流血", "主要部位の見切れ"];
  if (/カルテ|名前|点呼|記録|筋書き|規則/.test(enemy.name)) common.push("判読できる文章や固有名詞");
  if (spaceEnemyPattern.test(enemy.name)) common.splice(common.indexOf("独立した背景や床面"), 1, "主体と無関係な背景景色や床面");
  return common.join("、") + "。";
}

const enemyTierOrder = { common: 0, elite: 1, boss: 2, final: 3 };
const promptEnemies = [...enemies].sort((a, b) => (enemyTierOrder[a.tier] ?? 9) - (enemyTierOrder[b.tier] ?? 9) || a.id.localeCompare(b.id));
const enemyImageRows = promptEnemies.map((enemy, index) => {
  const motif = imageMotif(enemy);
  const pose = imagePose(enemy);
  const colors = imageColors(enemy);
  const features = imageFeatures(enemy);
  const avoid = imageAvoid(enemy);
  const number = index + 1;
  const prompt = `画像${number}\n名前：${enemy.name}\nモチーフ：${motif}\nポーズ・向き：${pose}\n色：${colors}\n特徴：${features}\n避けたい要素：${avoid}`;
  return [number, enemy.id, label(enemy.tier), enemy.name, motif, pose, colors, features, avoid, prompt, "未検討", ""];
});

const layoutRows = [
  [1, "カード共通枠", 0, 0, 192, 256, "する", "タイプ別に384×512の透過PNGで納品し、192×256表示。イラスト窓と文字領域を塞がない。"],
  [2, "カードイラスト", 16, 44, 160, 104, "する", "元絵は640×416（高精細版1280×832）。160×104表示時に窓形状で端が隠れてもよい。"],
  [3, "カード名", 24, 12, 152, 28, "しない", "Godotのフォントで中央配置。長い名称は縮小または省略名を検討。"],
  [4, "コスト", 4, 4, 32, 32, "しない", "左上アイコン。数値はランタイム描画し、状態変化に対応。"],
  [5, "カード種別", 48, 144, 96, 18, "しない", "Attack / Skill / Power等。枠色だけに依存せずラベルも表示。"],
  [6, "効果テキスト", 16, 166, 160, 74, "しない", "最大4-5行を目安。数値強調はBBCode等で行い画像には焼き込まない。"],
  [7, "状態マーク", 156, 4, 32, 32, "しない", "強化済み、使用不可、生成物など必要時のみ表示。"],
];
const assetRows = [
  ["レリック", "アイコン", "ドット絵", "32×32", "32×32", "32 px", "透過PNG / RGBA", "絵柄本体は最大28×28、中央配置", "Nearest、mipmapなし。アンチエイリアス・ぼかし禁止。小サイズで識別できる単純な輪郭を優先。"],
  ["状態異常", "バフ・デバフ", "ドット絵", "32×32（必要なら16×16専用版）", "32×32", "24-32 px", "透過PNG / RGBA", "主要シルエットは24×24以内、中央配置", "Nearest、mipmapなし。色だけでなく輪郭でも区別。スタック数・残りターンはGodot側で表示。"],
  ["敵", "通常敵", "通常イラスト", "512×512", "512×512", "64-128 px程度", "透過PNG / RGBA", "足元と中心を統一。外周に5-10%の透明余白", "Linear、mipmapあり。画面内占有率は約70%。最大6体戦で横幅を使い過ぎない。"],
  ["敵", "エリート", "通常イラスト", "640×640", "640×640", "96-160 px程度", "透過PNG / RGBA", "足元基準を通常敵と揃える。外周に5-10%の透明余白", "Linear、mipmapあり。占有率は約75%。通常敵より輪郭・装飾量で格を出す。"],
  ["敵", "ボス", "通常イラスト", "1024×1024", "1024×1024", "160-256 px程度", "透過PNG / RGBA", "足元基準。外周に5-8%の透明余白", "Linear、mipmapあり。占有率は約85%。お供と並べても重要部位が読める構図にする。"],
  ["敵", "最終ボス", "通常イラスト", "1280×1280", "1280×1280", "192-320 px程度", "透過PNG / RGBA", "後列中央の足元基準。外周に5-8%の透明余白", "Linear、mipmapあり。後列の大物1体と前列のお供2体が重ならない横幅にする。"],
  ["カード", "カード全体・UI基準", "通常UI", "192×256表示基準", "ランタイム合成", "192×256 px", "Godot UI", "3:4固定。枠・イラスト・文字をレイヤー合成", "名称・コスト・種別・効果文は画像へ焼き込まずGodot側で描画。"],
  ["カード", "固有イラスト", "通常イラスト", "640×416（高精細版1280×832）", "640×416", "カード内160×104 px", "PNG / RGBA", "20:13固定。重要物は中央70%以内", "Linear、mipmapあり。カード枠で端が隠れる前提で、顔・武器・効果点を中央寄りに置く。"],
  ["カード", "共通枠・背景", "通常UI", "384×512", "384×512", "192×256 px", "透過PNG / RGBA", "外周16 px以内を枠領域に使用", "Linear、mipmapあり。Attack / Skill / Power / Memory / Curse / Card Backを形状でも区別。"],
];

const specs = [
  { name: "カード", color: "#176B87", table: "CardsCatalog", headers: ["区分","ID","現名称","種別","レアリティ","コスト","対象","役割","表示文","内部効果","強化後","タグ","仮画像の方向性","名称の注意点","性能の注意点","検討ステータス","仮画像メモ","名称変更案","性能変更案"], rows: cardRows, widths: [10,24,16,11,11,10,12,20,34,30,28,16,32,28,46,13,30,24,34] },
  { name: "レリック", color: "#7A5C12", table: "RelicsCatalog", headers: ["ID","現名称","入手プール","レアリティ","表示文","内部常時効果","取得時効果","EN増加","仮画像の方向性","名称の注意点","性能の注意点","検討ステータス","仮画像メモ","名称変更案","性能変更案"], rows: relicRows, widths: [28,18,13,11,34,38,26,10,32,28,48,13,30,24,34] },
  { name: "敵", color: "#8F3B3B", table: "EnemiesCatalog", headers: ["区分","ID","現名称","HP","戦闘役割","優先列","ガード","ボス日","最終ルート","行動順","行動詳細","特殊/フェーズ","採用テンプレート・配置","勝利時歪み率","勝利時歪み量","仮画像の方向性","名称の注意点","性能の注意点","検討ステータス","仮画像メモ","名称変更案","性能変更案","備考"], rows: enemyRows, widths: [10,28,18,9,20,10,9,9,12,30,48,36,42,12,12,34,28,50,13,30,24,34,24] },
  { name: "編成", color: "#4F5E34", table: "EncountersCatalog", headers: ["種別","テンプレートID","出現Day","ルート","抽選重み","敵数","全体HP倍率","全体攻撃倍率","中心敵","6枠配置","構成ティア","専用敵整合","調整上の注意点","検討ステータス","編成変更案","倍率変更案","備考"], rows: encounterRows, widths: [11,32,12,14,11,9,13,13,18,54,16,13,48,13,38,24,30] },
  { name: "敵画像生成依頼", color: "#5F466E", table: "EnemyImagePrompts", title: "敵画像生成依頼・仮案", subtitle: "通常イラスト・透過背景を前提にした仮案です。J列は「画像番号」から「避けたい要素」まで一括でコピーできます。", headers: ["画像番号","ID","区分","名前","モチーフ","ポーズ・向き","色","特徴","避けたい要素","コピペ用テキスト","検討ステータス","修正メモ"], rows: enemyImageRows, widths: [11,30,11,19,44,42,34,48,44,66,13,36] },
  { name: "カードレイアウト", color: "#243753", table: "CardLayoutSpec", title: "カード画像・UIレイアウト仕様（192×256 px）", subtitle: "カード本体は共通枠、カードイラスト、Godot上の文字・アイコンを合成する。座標は納品サイズ192×256基準。", headers: ["レイヤー","要素","X","Y","幅","高さ","画像化","仕様・注意"], rows: layoutRows, widths: [12,26,11,11,11,11,14,62] },
  { name: "画像仕様", color: "#243753", table: "AssetSpec", title: "画像アセット制作仕様（ドット絵・通常イラスト併用）", subtitle: "レリック・状態異常はドット絵をNearest表示し、敵・カードは高解像度の通常イラストをLinear表示する。補間設定をアセット種別ごとに分離する。", headers: ["対象","区分","制作方式","制作解像度","納品サイズ","想定表示サイズ","形式","余白・基準","制作・インポート上の注意"], rows: assetRows, widths: [14,18,18,28,20,22,20,38,66] },
];

function styleSheet(sheet, spec) {
  const lastCol = colName(spec.headers.length);
  const lastRow = 4 + spec.rows.length;
  sheet.showGridLines = false;
  sheet.getRange(`A1:${lastCol}1`).merge();
  sheet.getRange("A1").values = [[spec.title ?? `${spec.name} 現行仕様・検討表`]];
  sheet.getRange(`A1:${lastCol}1`).format = { fill: spec.color, font: { bold: true, color: "#FFFFFF", size: 18 }, verticalAlignment: "center" };
  sheet.getRange(`A1:${lastCol}1`).format.rowHeight = 32;
  sheet.getRange(`A2:${lastCol}2`).merge();
  sheet.getRange("A2").values = [[spec.subtitle ?? `生成日: ${GENERATED} / 現行JSONから生成 / ${spec.rows.length}件 / 右端の検討欄は自由に編集できます`]];
  sheet.getRange(`A2:${lastCol}2`).format = { fill: "#E9EEF4", font: { color: "#39464A", italic: true }, verticalAlignment: "center", wrapText: true };
  sheet.getRange(`A4:${lastCol}${lastRow}`).values = [spec.headers, ...spec.rows];
  const table = sheet.tables.add(`A4:${lastCol}${lastRow}`, true, spec.table);
  table.style = "TableStyleMedium2";
  table.showFilterButton = true;
  table.showBandedColumns = false;
  sheet.getRange(`A4:${lastCol}4`).format = { fill: spec.color, font: { bold: true, color: "#FFFFFF" }, wrapText: true, verticalAlignment: "center", horizontalAlignment: "center" };
  sheet.getRange(`A5:${lastCol}${lastRow}`).format = { wrapText: true, verticalAlignment: "top", font: { size: 10 }, borders: { preset: "all", style: "thin", color: "#D8DEE0" } };
  sheet.getRange(`A5:${lastCol}${lastRow}`).format.rowHeight = spec.name === "敵画像生成依頼" ? 126 : (spec.name === "カードレイアウト" || spec.name === "画像仕様" ? 58 : 54);
  sheet.getRange(`A4:${lastCol}4`).format.rowHeight = 36;
  spec.widths.forEach((width, index) => { sheet.getRange(`${colName(index + 1)}:${colName(index + 1)}`).format.columnWidth = width; });
  const statusIndex = spec.headers.indexOf("検討ステータス");
  if (statusIndex >= 0) {
    const statusCol = colName(statusIndex + 1);
    sheet.getRange(`${statusCol}5:${statusCol}${lastRow}`).dataValidation = { rule: { type: "list", values: ["未検討", "要確認", "仮決定", "確定"] } };
    sheet.getRange(`${statusCol}5:${statusCol}${lastRow}`).conditionalFormats.add("containsText", { text: "要確認", format: { fill: "#FDE9D9", font: { color: "#9C0006", bold: true } } });
  }
  if (spec.name === "編成") {
    sheet.getRange(`L5:L${lastRow}`).conditionalFormats.add("containsText", { text: "要修正", format: { fill: "#F4CCCC", font: { color: "#9C0006", bold: true } } });
  }
  sheet.freezePanes.freezeRows(4);
  sheet.freezePanes.freezeColumns(spec.name === "編成" ? 2 : (spec.name === "敵画像生成依頼" ? 4 : 3));
}

const workbook = Workbook.create();
for (const spec of specs) styleSheet(workbook.worksheets.add(spec.name), spec);

await fs.mkdir(OUT, { recursive: true });
const file = await SpreadsheetFile.exportXlsx(workbook);
await file.save(OUTPUT_FILE);

for (const spec of specs) {
  const lastCol = colName(spec.headers.length);
  const previewRows = Math.min(16, 4 + spec.rows.length);
  const preview = await workbook.render({ sheetName: spec.name, range: `A1:${lastCol}${previewRows}`, scale: 0.8, format: "png" });
  await fs.writeFile(path.join(OUT, `preview_${spec.name}.png`), new Uint8Array(await preview.arrayBuffer()));
}

const summary = await workbook.inspect({ kind: "workbook,sheet,table", maxChars: 16000, tableMaxRows: 5, tableMaxCols: 8, tableMaxCellChars: 120 });
await fs.writeFile(path.join(OUT, "inspection.json"), typeof summary === "string" ? summary : JSON.stringify(summary, null, 2));
const errors = await workbook.inspect({ kind: "match", searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A", options: { useRegex: true, maxResults: 200 }, summary: "formula error scan" });
await fs.writeFile(path.join(OUT, "formula_errors.json"), typeof errors === "string" ? errors : JSON.stringify(errors, null, 2));

console.log(JSON.stringify({ output: OUTPUT_FILE, sheets: specs.map((spec) => `${spec.name}:${spec.rows.length}`) }, null, 2));
