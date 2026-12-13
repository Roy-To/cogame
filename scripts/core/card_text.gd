extends RefCounted

# Read the saved card's live effects. Its authored text may still contain an
# obsolete battle-end cost, even after upgrading the card.
static func description(card: Dictionary, backflow_events: Dictionary = {}) -> String:
	var text = immediate_text(card)
	var after = after_combat_label(card.get("after_combat_effects", []), backflow_events)
	return text if after.is_empty() else "%s\n%s" % [text, after]

static func immediate_text(card: Dictionary) -> String:
	var text = str(card.get("text", ""))
	if not card.has("after_combat_effects"):
		return text
	var fallback = text.get_slice("戦闘後", 0).strip_edges()
	var parts = []
	for effect in card.get("effects", []):
		var part = _memory_effect(effect)
		if part.is_empty():
			return fallback
		parts.append(part)
	return " ".join(parts) if not parts.is_empty() else fallback

static func damage_target(effect: Dictionary) -> String:
	return {"target": "単体", "back_enemy": "後列", "same_row": "同列", "all_enemies": "全体"}.get(effect.get("target", "target"), "")

static func _memory_effect(effect: Dictionary) -> String:
	var amount = int(effect.get("amount", 0))
	match str(effect.get("op", "")):
		"block_add": return "防御%d" % amount
		"draw": return "%d枚引く" % amount
		"energy_add": return "EN%+d" % amount
		"hp_damage":
			var target = damage_target(effect)
			return "%sに%dダメージ" % [target, amount] if target != "" else ""
		"status_add", "status_remove":
			var status = {"weak": "弱体", "vulnerable": "脆弱"}.get(effect.get("status", ""), "")
			var stacks = int(effect.get("stacks", 1))
			return "%s%d%s" % [status, stacks, "解除" if effect.op == "status_remove" else ""] if status != "" else ""
		"buff_add":
			if effect.get("buff_id") == "next_turn_energy_add":
				return "次ターンEN%+d" % int(effect.get("meta", {}).get("amount", 1))
		"card_upgrade": return "デッキ%d枚を無作為強化" % int(effect.get("count", 1))
	return ""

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
