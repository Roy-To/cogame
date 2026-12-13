extends RefCounted

# Build descriptions from the saved effects when an upgrade has no authored
# copy. Old saves may still contain the previous target or battle-end cost.
static func description(card: Dictionary, backflow_events: Dictionary = {}) -> String:
	var text = immediate_text(card)
	var after = after_combat_label(card.get("after_combat_effects", []), backflow_events)
	return text if after.is_empty() else "%s\n%s" % [text, after]

static func immediate_text(card: Dictionary) -> String:
	var text = str(card.get("text", ""))
	var memory = card.has("after_combat_effects")
	var upgrade = card.get("upgrade")
	var authored = upgrade is Dictionary and upgrade.has("text")
	if not memory and (authored or not card.get("upgraded", false)) and not text.is_empty():
		return text
	var result = effects_text(card.get("effects", []), memory)
	if result.is_empty():
		return text.get_slice("戦闘後", 0).strip_edges() if memory else text
	if card.get("exhaust", false) and not memory:
		result += "廃棄。"
	return result

static func effects_text(effects: Array, compact: bool = false) -> String:
	var parts = []
	var previous_target = ""
	for effect in effects:
		if not effect is Dictionary:
			return ""
		var part = _effect_text(effect, compact)
		if part.is_empty():
			return ""
		var target = str(effect.get("target", "actor"))
		if effect.get("op") in ["hp_damage", "status_add"] and target != "actor" and target != previous_target:
			var subject = target_label(target) if compact else _target_text(target)
			if subject.is_empty():
				return ""
			part = subject + "に" + part
		parts.append(part)
		previous_target = target
	if parts.is_empty():
		return ""
	return " ".join(parts) if compact else "。".join(parts) + "。"

static func enemy_target(card: Dictionary) -> String:
	for effect in card.get("effects", []):
		if effect is Dictionary and effect.get("op") in ["hp_damage", "status_add"] and effect.get("target", "actor") != "actor":
			return str(effect.target)
	return str(card.get("target", "actor"))

static func target_label(target: String) -> String:
	return {
		"target": "単体", "actor": "自分", "none": "なし", "all_enemies": "全体", "random_enemy": "ランダム",
		"front_enemy": "前列全体", "back_enemy": "後列全体", "same_row": "同列", "lowest_hp_enemy": "低HP", "highest_attack_enemy": "高攻撃"
	}.get(target, "")

static func _target_text(target: String) -> String:
	return {
		"target": "敵単体", "front_enemy": "前列全体", "back_enemy": "後列全体",
		"all_enemies": "敵全体", "same_row": "対象と同じ列の敵", "random_enemy": "ランダムな敵",
		"lowest_hp_enemy": "HPが最も低い敵", "highest_attack_enemy": "攻撃力が最も高い敵"
	}.get(target, "")

static func _effect_text(effect: Dictionary, compact: bool) -> String:
	var amount = int(effect.get("amount", 0))
	match str(effect.get("op", "")):
		"block_add": return ("防御%d" if compact else "ブロック%d") % amount
		"draw": return "カードを%d枚引く" % amount
		"energy_add": return "EN%+d" % amount
		"hp_heal": return "HPを%d回復" % amount
		"hand_discard_random": return "手札をランダムに%d枚捨てる" % int(effect.get("count", 1))
		"hp_damage":
			var hits = int(effect.get("times", 1))
			return "%dダメージ" % amount + ("×%d" % hits if hits > 1 else "")
		"status_add", "status_remove":
			var status = {"weak": "弱体", "vulnerable": "脆弱", "debuff": "全デバフ"}.get(effect.get("status", ""), "")
			if status == "":
				return ""
			if effect.op == "status_add":
				return "%s%d" % [status, int(effect.get("stacks", 1))]
			var stacks = int(effect.get("stacks", -1))
			if stacks < 0:
				return "%sを解除" % status
			return "%sを最大%d解除" % [status, stacks] if stacks >= 99 else "%sを%d解除" % [status, stacks]
		"buff_add":
			var meta = effect.get("meta", {})
			if not meta is Dictionary:
				return ""
			var value = int(meta.get("amount", 1))
			match effect.get("buff_id"):
				"offense": return "攻勢%d" % value
				"defense": return "守勢%d" % value
				"next_turn_energy_add": return "次ターンEN%+d" % value
				"next_turn_draw_add": return "次ターンのドロー%+d" % value
				"damage_taken_mul": return "このターン、被ダメージ" + damage_modifier(meta)
		"card_upgrade": return "デッキ%d枚を無作為強化" % int(effect.get("count", 1))
	return ""

static func damage_modifier(meta: Dictionary) -> String:
	return "%+d%%" % roundi((float(meta.get("mul", 1)) - 1.0) * 100.0)

static func after_combat_label(effects: Array, backflow_events: Dictionary = {}) -> String:
	var st = 0
	var mp = 0
	for effect in effects:
		st += backflow_delta(effect, backflow_events)
		if effect.get("op") == "mp_add":
			mp += int(effect.get("amount", 0))
	var parts = []
	if st != 0:
		parts.append("逆流値%+d" % st)
	if mp != 0:
		parts.append("MP%+d" % mp)
	return "戦闘後 " + " ".join(parts) if not parts.is_empty() else ""

static func backflow_delta(effect: Dictionary, backflow_events: Dictionary = {}) -> int:
	var amount = int(effect.get("amount", 0))
	match str(effect.get("op", "")):
		"pressure_add": return amount * maxi(1, int(backflow_events.get("pressure_to_st_multiplier", 6)))
		"st_add": return amount
		"st_sub": return -amount
	return 0
