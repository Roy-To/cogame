extends RefCounted

const CardText = preload("res://scripts/core/card_text.gd")


func type_label(card_type: String) -> String:
	return {"attack": "アタック", "skill": "スキル", "power": "パワー", "memory": "記憶", "curse": "呪い"}.get(card_type, card_type)

func cost_label(card: Dictionary) -> String:
	var cost = int(card.get("cost", -1))
	return "X" if cost < 0 else "%dE" % cost

func target_badge(card: Dictionary) -> String:
	# Upgrades can replace a row attack with a selectable enemy.
	var target = CardText.enemy_target(card)
	var original = str(card.get("target", "actor"))
	if target == "target" and card.get("can_target_back_row", false):
		return "対象:後列可"
	var label = str(card.get("target_label", ""))
	if not label.is_empty() and target == original and target != "back_enemy" and not card.has("after_combat_effects"):
		return "対象:" + label
	var name = CardText.target_label(target)
	if original == "actor" and target != "actor":
		name += "＋自分"
	return "対象:" + name

func card_tooltip(card: Dictionary, host = null) -> String:
	var kind = str(card.get("type", "カード"))
	var info = [type_label(kind)]
	var rarity = {"common": "コモン", "uncommon": "アンコモン", "rare": "レア"}.get(card.get("rarity", ""), "")
	if rarity != "":
		info.append(rarity)
	if int(card.get("cost", -1)) >= 0:
		info.append("%d EN" % card.cost)
	if card.get("target") != "none":
		info.append(target_badge(card))
	var lines = [str(card.get("name", "カード")), " / ".join(info)]
	var text = card_text(card, host)
	if text != "":
		lines.append(text)
	# Curses already describe their triggers in the authored copy.
	if kind != "curse" and (card.has("battle_start_effects") or card.has("on_draw_effects") or card.has("end_turn_effects")):
		for timing in [["effects", "使用時"], ["battle_start_effects", "戦闘開始時"], ["on_draw_effects", "引いたとき"], ["end_turn_effects", "ターン終了時"]]:
			var summary = CardText.effects_text(card.get(timing[0], []))
			if not summary.is_empty() and not text.contains(summary):
				lines.append("%s　%s" % [timing[1], summary])
	return "\n".join(lines)

func effects_summary(effects_value, include_empty: bool = false, host = null) -> String:
	if typeof(effects_value) != TYPE_ARRAY:
		return ""
	var parts = []
	var backflow_st_delta = 0
	for effect_variant in effects_value:
		if typeof(effect_variant) == TYPE_DICTIONARY:
			backflow_st_delta += _effect_backflow_st_delta(effect_variant, host)
	var backflow_summary_added = false
	for effect_variant in effects_value:
		if typeof(effect_variant) == TYPE_DICTIONARY and str(effect_variant.get("op", "")) in ["pressure_add", "st_add", "st_sub"]:
			if not backflow_summary_added and backflow_st_delta != 0:
				parts.append("逆流値 %s%d" % ["+" if backflow_st_delta > 0 else "", backflow_st_delta])
				backflow_summary_added = true
			continue
		var text = effect_summary(effect_variant, host)
		if text != "":
			parts.append(text)
	if parts.is_empty() and include_empty:
		return "効果なし"
	return " / ".join(parts)

func effect_summary(effect_value, host = null) -> String:
	if typeof(effect_value) != TYPE_DICTIONARY:
		return ""
	var effect = effect_value
	var amount = int(effect.get("amount", 0))
	match str(effect.get("op", "")):
		"hp_damage": return "HP -%d" % amount
		"hp_heal": return "HP +%d" % amount
		"block_add": return "防御 +%d" % amount
		"draw": return "ドロー +%d" % amount
		"energy_add": return "Energy +%d" % amount
		"mp_add": return "MP %s%d" % ["+" if amount >= 0 else "", amount]
		"st_add": return "逆流値 +%d" % amount
		"pressure_add":
			var delta = _effect_backflow_st_delta(effect, host)
			return "逆流値 %s%d" % ["+" if delta > 0 else "", delta]
		"st_sub": return "逆流値 -%d" % amount
		"distortion_add": return distortion_effect_label(amount)
		"distortion_sub": return distortion_effect_label(-amount)
		"card_add":
			var card = _card_by_id(str(effect.get("card_id", "")), host)
			return "カード +%s" % str(card.get("name", effect.get("card_id", "")))
		"card_upgrade": return "カード強化 +%d" % int(effect.get("count", 1))
		"status_add": return "%s +%d" % [status_label(str(effect.get("status", effect.get("status_id", "状態")))), amount]
		"status_remove":
			var status_id = str(effect.get("status", effect.get("status_id", "状態")))
			return "%s -%d" % ["全デバフ" if status_id == "debuff" else status_label(status_id), amount]
		"hand_discard_random": return "手札破棄 +%d" % amount
		"queue_backflow_roll": return "逆流判定"
		"buff_add": return _buff_effect_summary(effect)
		"flag_add": return _flag_effect_summary(str(effect.get("flag_id", "")), host)
	return ""

func distortion_effect_label(amount: int) -> String:
	if amount >= 3: return "歪みが大きく増加"
	if amount == 2: return "歪みが増加"
	if amount == 1: return "歪みがやや増加"
	if amount == -1: return "歪みがやや減少"
	if amount <= -2: return "歪みが減少"
	return ""

func status_label(status_id: String) -> String:
	return {
		"weak": "弱体", "vulnerable": "脆弱", "sedate": "鎮静", "reflect": "反射", "fury": "怒気",
		"pursuit": "追撃", "offense": "攻勢", "defense": "守勢", "next_turn_energy_add": "次ターンEnergy",
		"next_turn_draw_add": "次ターンドロー", "hand_limit_add": "手札上限", "enemy_damage_mul": "敵ダメージ倍率"
	}.get(status_id, status_id)

func card_face(card: Dictionary, host) -> Dictionary:
	return {
		"effect": CardText.immediate_text(card),
		"aftermath": CardText.after_combat_label(card.get("after_combat_effects", []), _backflow_events(host))
	}

func card_text(card: Dictionary, host = null, limit: int = 0) -> String:
	var text = CardText.description(card, _backflow_events(host))
	return _truncate(text, limit) if limit > 0 and not card.has("after_combat_effects") else text

func battle_label(card: Dictionary, prefix: String, suffix: String, host = null) -> String:
	var text = card_text(card, host, 34)
	return "%s%s\n%s  %s%s" % [prefix, str(card.get("name", "Card")), target_badge(card), text, suffix]

func reward_label(card: Dictionary, host = null) -> String:
	return "%s\n[%s / %s / %s]\n%s" % [str(card.get("name", "Unknown")), str(card.get("rarity", "common")), cost_label(card), target_badge(card), card_text(card, host, 42)]

func shop_label(card: Dictionary, host) -> String:
	var reason = _shop_unavailable_reason(card, host)
	var suffix = "\n%s" % reason if reason != "" else ""
	return "%s\n[%s / %s / MP %d]\n%s%s" % [str(card.get("name", "Unknown")), str(card.get("rarity", "common")), cost_label(card), _shop_cost(card, host), card_text(card, host, 38), suffix]

func shop_tooltip(card: Dictionary, host) -> String:
	if card.is_empty():
		return "この枠は売り切れ。"
	var reason = _shop_unavailable_reason(card, host)
	var tooltip = card_tooltip(card, host)
	return "%s\n\n%s" % [reason, tooltip] if reason != "" else tooltip

func _backflow_events(host) -> Dictionary:
	var data = _data(host)
	return data.backflow_events if data != null else {}

func _effect_backflow_st_delta(effect: Dictionary, host) -> int:
	return CardText.backflow_delta(effect, _backflow_events(host))

func _buff_effect_summary(effect: Dictionary) -> String:
	var meta = effect.get("meta", {})
	if typeof(meta) != TYPE_DICTIONARY:
		meta = {}
	var amount = int(meta.get("amount", 1))
	match str(effect.get("buff_id", "")):
		"next_night_block_start": return "次戦開始時 Block＋%d" % amount
		"next_night_heal_start": return "夜開始 HP +%d" % amount
		"night_reward_extra_choice": return "次カード報酬候補 +%d" % amount
		"night_elite_reward_boost": return "次エリート報酬候補 +%d" % amount
		"next_battles_enemy_warp": return "次戦が歪む"
	return ""

func _flag_effect_summary(flag_id: String, host) -> String:
	return "読む: %s" % _book_title(flag_id, host) if ["book_sleep", "book_key", "book_mirror"].has(flag_id) else ""

func _book_title(book_id: String, host) -> String:
	var data = _data(host)
	if data != null:
		var title = data.book_title(book_id)
		if title != book_id:
			return title
	return {"book_sleep": "睡眠と夢", "book_key": "鍵と境界", "book_mirror": "鏡の章"}.get(book_id, book_id)

func _card_by_id(card_id: String, host) -> Dictionary:
	var data = _data(host)
	return data.get_card(card_id) if data != null else {}

func _data(host):
	return host.director.data if host != null and host.director != null else null

func _shop_cost(card: Dictionary, host) -> int:
	return host.director.shop_card_cost(card) if host != null and host.director != null else 0

func _shop_unavailable_reason(card: Dictionary, host) -> String:
	return str(host._shop_card_unavailable_reason(card)) if host != null and host.has_method("_shop_card_unavailable_reason") else ""

func _truncate(text: String, max_chars: int) -> String:
	return text if text.length() <= max_chars else text.substr(0, max_chars - 1) + "..."
