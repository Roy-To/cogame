extends RefCounted

func build(phase: String, host) -> Array:
	match phase:
		"day":
			var actions = []
			for action_id in ["walk", "nap", "chores", "shop", "book"]:
				actions.append(host._day_action_button(action_id, host._day_action_copy(action_id), host._tutorial_day_action_locked_reason(action_id)))
			return actions
		"shop":
			var shop_actions = [
				host._action(host._shop_remove_label(), "shop", "remove", host._shop_remove_disabled(), "danger", host._shop_remove_tooltip(), "削", "res://assets/icons/shop/shop_remove_v2.png", 72),
				host._action(host._shop_upgrade_label(), "shop", "upgrade", host._shop_upgrade_disabled(), "shop", host._shop_upgrade_tooltip(), "強", "res://assets/icons/shop/shop_upgrade.png", 72)
			]
			for i in range(6):
				var card = host._shop_card_offer(i)
				var card_disabled = card.is_empty() or host._shop_card_unavailable_reason(card) != ""
				var card_label = "売り切れ" if card.is_empty() else host._shop_card_label(card)
				var card_tone = "neutral" if card_disabled else host._tone_for_rarity(str(card.get("rarity", "common")))
				var card_action = host._action(card_label, "shop", "buy_card_%d" % i, card_disabled, card_tone, host._shop_card_tooltip(card), "札", host._card_image_path(card))
				card_action["card"] = card
				shop_actions.append(card_action)
			for i in range(3):
				var relic = host._shop_relic_offer(i)
				var disabled = relic.is_empty() or host._shop_relic_unavailable_reason(relic) != ""
				var label = "売り切れ" if relic.is_empty() else host._shop_relic_label(relic)
				var tone = "neutral" if disabled else host._tone_for_rarity(str(relic.get("rarity", "common")))
				shop_actions.append(host._action(label, "shop", "buy_relic_%d" % i, disabled, tone, host._shop_relic_tooltip(relic), "宝", host._relic_image_path(relic), 32))
			shop_actions.append(host._action("夢日記を閉じる\n買い物を終了", "shop", "leave", false, "neutral", "夢日記を閉じて買い物を終えます。", "×", "res://assets/icons/shop/action_close.png", 28))
			return shop_actions
	return []
