extends RefCounted

func build(phase: String, host) -> Array:
	match phase:
		"card_reward":
			var reward_actions = []
			for i in range(host.state.pending_card_choices.size()):
				var card = host.state.pending_card_choices[i]
				var card_action = host._action(host._reward_card_label(card), "pick_card", str(i), false, host._tone_for_rarity(str(card.get("rarity", "common"))), host._card_tooltip(card), "札", host._card_image_path(card))
				card_action["card"] = card
				reward_actions.append(card_action)
			reward_actions.append(host._action("見送る", "skip_card", "", false, "neutral"))
			return reward_actions
		"relic_reward":
			var relic_actions = []
			for i in range(host.state.pending_relic_choices.size()):
				var choice = host._ensure_dict(host.state.pending_relic_choices[i])
				var relic = host.director.data.get_relic(str(choice.get("id", "")))
				var rarity = str(relic.get("rarity", "common"))
				relic_actions.append(host._option_list_action(str(relic.get("name", "Unknown")), str(relic.get("desc", "")), "pick_relic", str(i), host._tone_for_rarity(rarity), host._relic_image_path(relic), rarity.to_upper()))
			return relic_actions
		"card_delete":
			var delete_actions = []
			for i in range(host.state.pending_delete_choices.size()):
				var deck_index = int(host.state.pending_delete_choices[i])
				var card_to_delete = host.state.deck[deck_index]
				delete_actions.append(host._action("削除\n%s" % str(card_to_delete.get("name", "Unknown")), "delete_card", str(i), false, "danger", "", "削"))
			delete_actions.append(host._action("やめる", "cancel_delete", "", false, "neutral", "", "×"))
			return delete_actions
		"card_upgrade":
			var upgrade_actions = []
			for i in range(host.state.pending_upgrade_choices.size()):
				var deck_index = int(host.state.pending_upgrade_choices[i])
				var card_to_upgrade = host.state.deck[deck_index]
				upgrade_actions.append(host._action("強化\n%s" % str(card_to_upgrade.get("name", "Unknown")), "upgrade_card", str(i), false, "shop", "", "強"))
			return upgrade_actions
	return []
