extends RefCounted

# A quote belongs to one shelf slot. Resolve the same slot again on confirmation.
var pending: Dictionary = {}
var shelf_button: Button

func _quote(host, argument: String) -> Dictionary:
	if host.state == null or host.director == null or host.state.phase != "shop":
		return {}
	var is_card = argument.begins_with("buy_card_")
	var prefix = "buy_card_" if is_card else "buy_relic_"
	var index = argument.trim_prefix(prefix)
	if not index.is_valid_int():
		return {}
	var offer = host._shop_card_offer(int(index)) if is_card else host._shop_relic_offer(int(index))
	if offer.is_empty():
		return {}
	if not is_card and host.state.relics.has(offer.id):
		return {}
	var price = host.director.shop_card_cost(offer) if is_card else host.director.shop_relic_cost(offer)
	if price > host.state.mp:
		return {}
	return {"arg": argument, "is_card": is_card, "offer": offer.duplicate(true), "price": price, "remaining": host.state.mp - price}

func open(host, argument: String) -> void:
	if not pending.is_empty():
		return
	pending = _quote(host, argument)
	if pending.is_empty():
		return
	shelf_button = host.get_viewport().gui_get_focus_owner() as Button
	var button = host.deck_preview_reward_button if pending.is_card else host.relic_purchase_button
	if pending.is_card:
		host.deck_controller.show_card_comparison(pending.offer)
	button.text = "%d MPで購入　残り %d MP" % [pending.price, pending.remaining]
	button.show()
	if not pending.is_card:
		# Include the buy action when the reopened panel measures its contents.
		host._show_relic_detail_popup(pending.offer.id)
		if not host.relic_detail_overlay.visible:
			button.hide()
			close(host)
			return
		host._play_se("se_ui_panel_open", -3.0, 0.02)
	if host.input_mode_manager.uses_focus_navigation():
		button.grab_focus()

func close(host) -> void:
	pending.clear()
	if is_instance_valid(shelf_button) and shelf_button.is_visible_in_tree() and host.input_mode_manager.uses_focus_navigation():
		shelf_button.grab_focus()
	shelf_button = null

func confirm(host) -> void:
	if pending.is_empty():
		return
	var argument = pending.arg
	var valid = pending == _quote(host, argument)
	if pending.is_card:
		host._hide_deck_card_preview()
	else:
		host._hide_relic_detail_popup()
	if not valid:
		host._refresh_ui()
		return
	host._perform_action({"cmd": "shop", "arg": argument})
