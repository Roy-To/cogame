extends RefCounted

func build(phase: String, host) -> Array:
	if phase != "battle":
		return []
	var battle_actions = []
	for i in range(host.state.battle.get("hand", []).size()):
		var card = host.state.battle.get("hand", [])[i]
		var cost = int(card.get("cost", -1))
		var locked = bool(card.get("locked", false))
		var unavailable = host._battle_card_unavailable_reason(card)
		var disabled = unavailable != ""
		var prefix = "LOCK " if locked else "X " if cost < 0 else "%dE " % cost
		var label_suffix = "\n%s" % unavailable if unavailable != "" else ""
		# The desktop detail panel and forecast already follow the hand cursor.
		var card_action = host._action(host._battle_card_label(card, prefix, label_suffix), "battle_card", str(i), disabled, host._battle_card_tone(card), "", host._battle_card_icon(card), host._card_image_path(card))
		card_action["card"] = card
		battle_actions.append(card_action)
	battle_actions.append(host._action("ターン終了\n敵の行動へ進む", "battle_end_turn", "", false, "neutral", "", "終"))
	return battle_actions
