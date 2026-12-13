extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")

var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, 96, false)
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.phase = "shop"
	var card = data.get_card("skl_breath")
	var relic = data.get_relic("shop_old_photo")
	var price = scene.director.shop_card_cost(card)
	var relic_price = scene.director.shop_relic_cost(relic)
	state.shop_card_offers = [card, {}, {}, {}, {}, {}]
	state.shop_relic_offers = [relic, {}, {}]
	state.deck = [data.upgrade_card(card)]
	state.mp = price + relic_price
	scene.settings["text_scale"] = 1.3
	scene._refresh_ui()
	var before = state.to_dict()
	var rng = scene.director.rng.state
	scene.action_buttons[2].pressed.emit()
	if not scene.deck_preview_overlay.is_visible_in_tree():
		push_error("Shop card must show a preview before spending MP")
		quit(1)
		return
	var buy = scene.deck_preview_reward_button
	var fit = scene.deck_controller.reward_fit
	_expect(fit.visible and fit.copies.text == "1 → 2 枚", "Shop comparison must count upgraded copies")
	await _inspect(scene, buy, price, "card")
	scene.deck_preview_close_button.pressed.emit()
	scene.input_mode_manager.mode = "keyboard"
	scene.action_buttons[2].grab_focus()
	scene._on_action_pressed(2)
	_expect(root.gui_get_focus_owner() == buy, "Shop confirmation did not receive focus")
	var cancel = InputEventAction.new()
	cancel.action = "game_cancel"
	cancel.pressed = true
	scene._input(cancel)
	_expect(root.gui_get_focus_owner() == scene.action_buttons[2], "Cancel did not return focus to the shelf")
	scene.input_mode_manager.mode = "pointer"
	_expect(before == state.to_dict() and rng == scene.director.rng.state, "Closing a preview changed state")
	scene._on_action_pressed(2)
	state.shop_card_offers[0] = data.get_card("atk_strike")
	buy.pressed.emit()
	_expect(state.mp == price + relic_price and state.deck.size() == 1, "Bought a substituted offer")
	state.shop_card_offers[0] = card
	scene._refresh_ui()
	scene._on_action_pressed(2)
	buy.pressed.emit()
	buy.pressed.emit()
	_expect(state.mp == relic_price and state.deck.size() == 2 and state.deck.back() == card, "Card purchase failed or charged twice")
	_expect(scene.action_buttons[2].disabled and not scene.deck_preview_overlay.visible, "Card slot still active")
	scene.action_buttons[8].pressed.emit()
	var relic_buy = scene.relic_purchase_button
	_expect(scene.relic_detail_description_label.text == relic.desc, "Relic effect missing")
	await _inspect(scene, relic_buy, relic_price, "relic")
	scene._hide_relic_detail_popup()
	_expect(state.mp == relic_price and not state.relics.has(relic.id), "Relic cancellation charged MP")
	scene._on_action_pressed(8)
	state.mp -= 1
	relic_buy.pressed.emit()
	_expect(state.mp == relic_price - 1 and not state.relics.has(relic.id) and scene.action_buttons[8].disabled, "Stale MP allowed a purchase")
	state.mp = relic_price
	scene._refresh_ui()
	scene._on_action_pressed(8)
	relic_buy.pressed.emit()
	_expect(state.mp == 0 and state.relics.has(relic.id) and scene.action_buttons[8].disabled, "Exact balance purchase failed")
	scene._show_relic_detail_popup(relic.id)
	_expect(not relic_buy.visible, "Purchase action leaked into owned relics")
	scene._hide_relic_detail_popup()
	state.phase = "card_reward"
	state.pending_card_choices = [card]
	scene._show_card_reward_preview(0)
	_expect(buy.text == "このカードを取得", "Shop price leaked into rewards")
	scene._hide_deck_card_preview()
	scene.director.delete_saved_run(96)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("SHOP_PREVIEW_OK")
	quit(0 if failures.is_empty() else 1)

func _inspect(scene, button, price: int, kind: String) -> void:
	_expect(button.is_visible_in_tree() and button.text.contains("%d MPで購入" % price) and button.text.contains("残り %d MP" % (scene.state.mp - price)), "Incorrect price or remaining MP")
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		await process_frame
		_expect(scene.get_viewport_rect().encloses(button.get_global_rect()), "Purchase button outside screen")
		var output = OS.get_environment("COGAME_SHOP_PREVIEW_DIR")
		if not output.is_empty():
			var path = "shop-%s-%s-%d.png" % [kind, OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x]
			_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Screenshot failed")

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
